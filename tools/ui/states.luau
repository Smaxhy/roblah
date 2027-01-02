--[[
	THE STATES THE UI RIG DRIVES THE GAME TO (tools/ui/screens.luau takes a picture of each;
	tests/ui_check.luau checks each one built). In the order a player gets there: the title, the
	life creator, being born, the HUD a few years in, the cards (an everyday one, Gate incidents of
	every kind), a check, a fight, a boss battle, the sheets and side panels, Hunter News, the
	Auction House (browse, a bid, sell, my listings, my bids, history), settings, the guide, a
	prompt, and the end of the life.

		local States = require("./states")
		for _, s in States.list do ... s.run(h) ... end      (s.pack: only for that pack; "other":
		                                                      only for packs that aren't BitLeveling)
]]

local roblox = require("@lune/roblox")
local Vector2, Vector3, UDim2, Enum = roblox.Vector2, roblox.Vector3, roblox.UDim2, roblox.Enum

local States = {}
States.pack = "BitLeveling" -- set by the driver before it runs them
local auctionSeed, auctionOutbid, auctionReady, marketScroll, saleTime, taleNow, taleRow

-- nothing named here (a letter, a card) shows a raw {token} in any of its words (and, with
-- `noNil`, no stray "nil" either)
local function noRawTokens(h, names: { string }, noNil: boolean?)
	local seen = 0
	for _, d in h.realPlayerGui:GetDescendants() do
		if table.find(names, d.Name) then
			for _, t in d:GetDescendants() do
				if t:IsA("TextLabel") or t:IsA("TextButton") or t:IsA("TextBox") then
					seen += 1
					local tok = string.match(t.Text, "{%a%w*}")
					h.assert(tok == nil, string.format("%s's %s shows %s: %s", d.Name, t.Name, tostring(tok), string.sub(t.Text, 1, 80)))
					if noNil then
						h.assert(string.find(t.Text, "%f[%w]nil%f[%W]") == nil, string.format("%s's %s shows nil: %s", d.Name, t.Name, string.sub(t.Text, 1, 80)))
					end
				end
			end
		end
	end
	h.assert(seen > 0, "no words to check in " .. table.concat(names, ", "))
end

-- (BitLeveling) PLAYERS HERE as the city opens it, under the tabs it shares with Party and Invite
function States.newLife(h: any, action: string, tab: string?)
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	if h.has("SkipTutorial") then
		h.press("SkipTutorial")
		h.wait(0.4)
	end
	h.clearPending()
	local L = h.ui("Layers")
	for _ = 1, 4 do
		if L.top() and not L.back() then
			break
		end
		h.wait(0.3)
	end
	h.closeSheets()
	h.actions[action]()
	h.wait(1.2)
	if tab then
		h.press(tab)
		h.wait(0.8)
	end
end
-- WHAT YOUR CHOICES DID (UI/ChoicesPage) with this view of a life
function States.choices(h: any, choices: any)
	h.ui("ChoicesPage").open({ state = { life = { loops = { choices = choices } } } }, States.overlay(h))
	h.wait(0.8)
	h.quiet()
end
function States.howTo(h: any, n: number)
	if not h.has("HowToNext") then
		h.waitFor(function()
			return h.state.life ~= nil and h.state.life.alive
		end, 30, "no life after the birth")
		h.clearPending()
		h.closeSheets()
		h.actions.openHowTo()
		h.wait(0.6)
	end
	h.press("Card" .. n)
	h.wait(0.8)
	h.assert(h.has("Presses"), "the card has no picture")
end
function States.together(h, trading: boolean)
	local function call(name: string)
		if name == "spotState" then
			return { ok = true, solo = true, asked = not trading, rival = { name = "Kang Seo-jin", class = "assassin", wins = 1, losses = 2 } }
		elseif name == "tradeState" then
			return {
				ok = true, money = 42, asks = {}, partyAsks = if trading then {} else { { userId = 9002, name = "Seo Ye-rin" } },
				people = { { userId = 9001, name = "Han Jae-won" }, { userId = 9002, name = "Seo Ye-rin" }, { userId = 9003, name = "Bae Tae-oh" } },
				mine = { { gear = "w_warlord_blade_3_s", name = "Warlord Blade" }, { gear = "w_iron_mace_3", name = "Iron Mace" } },
				trade = if trading then { id = 1, version = 3, me = { name = "You", money = 5, items = { { name = "Warlord Blade", item = { k = "w", g = "w_warlord_blade_3_s" } } }, confirmed = true }, them = { name = "Han Jae-won", money = 12, items = {}, confirmed = false } } else nil,
			}
		elseif name == "partyList" then
			return { ok = true, mine = if trading then nil else "gate", goals = { gate = "a Gate", war = "a guild war", boss = "the world boss", walk = "walking the city" }, posts = { { userId = 9001, name = "Han Jae-won", goal = "gate", goalText = "a Gate", rank = 4, crew = 2 } }, friends = { { userId = 9003, name = "Bae Tae-oh" } } }
		end
		return { ok = true }
	end
	local gui = States.overlay(h)
	local function noop() end
	h.ui("PageTabs").new(gui, { name = "FriendPages", tabs = { { id = "party", title = "Party", name = "PartySheet", open = noop, close = noop }, { id = "here", title = "Players here", name = "Together", open = noop, close = noop }, { id = "invite", title = "Invite", name = "TravelDesk", open = noop, close = noop } } })
	h.ui("Together").open(gui, call, function() end)
	h.wait(0.5)
end

-- A CARD THAT MATTERS (UI/SpecialCard), one of each kind, in the column the app's own cards stand in.
-- The words are real cards' words; the answers go nowhere.
local function plain(index: number, label: string, gains: any?): any
	return { index = index, label = label, enabled = true, gains = gains }
end
local function risk(index: number, label: string, stat: string, name: string, odds: number, win: any, lose: any): any
	return { index = index, label = label, enabled = true, stakes = { win = win, lose = lose }, clash = { stat = stat, statName = name, odds = odds, foe = { name = "", coins = 2, base = 4, coinPower = 3 }, player = { coins = 2, base = 4, coinPower = 3 } } }
end
local function up(key: string, n: number): any
	return { key = key, value = n, min = n, max = n }
end
States.SPECIAL = {
	story = {
		id = "shot_story", special = "story", art = "rooftop", thread = "life",
		title = "The Light Over the River", text = "Every Gate in the city hums the same note tonight. You are the only one on the bridge who looks up, and something behind the light looks back.",
		choices = { plain(1, "Keep looking", { up("willpower", 2) }), plain(2, "Get the people off the bridge", { up("charisma", 2) }), plain(3, "Write down the note") },
	},
	turn = {
		id = "shot_turn", special = "turn", art = "street", thread = "work",
		title = "Two Letters", text = "The guild wants you by Monday. The school your brother goes to wants somebody to teach the Gate drill, for a quarter of the pay. You can only answer one.",
		choices = { plain(1, "Join the guild", { up("strength", 2) }), plain(2, "Teach the drill", { up("charisma", 2) }), risk(3, "Ask both to wait", "charisma", "Charisma", 0.46, { up("charisma", 1) }, { up("willpower", -1) }) },
	},
	family = {
		id = "shot_family", special = "family", art = "home", thread = "people",
		title = "The Long Table", text = "For the first time in nine years everybody is home at once. Your grandmother counts the plates twice, because she can't believe it.",
		choices = { plain(1, "Tell the old story", { up("charisma", 1) }), plain(2, "Wash up with your father", { up("willpower", 1) }) },
	},
	loss = {
		id = "shot_loss", special = "loss", art = "apartment", thread = "people",
		title = "The Empty Chair", text = "The kettle still stands where he left it. The street comes by all afternoon with food nobody eats, and every one of them has a story about him that you never heard.",
		choices = { plain(1, "Listen to every story", { up("willpower", 2) }), plain(2, "Go for a long walk") },
	},
	wonder = {
		id = "shot_wonder", special = "wonder", rare = true, art = "gate", thread = "life",
		title = "The Door That Opened Outward", text = "This Gate has no monsters in it. There is a garden, a table laid for two, and an old Hunter who has been waiting forty years for somebody to win at chess.",
		choices = { plain(1, "Sit down and play", { up("intelligence", 3) }), plain(2, "Ask how to get out", { up("agility", 1) }), plain(3, "Bow, and leave the garden alone") },
	},
	rank = {
		id = "aw_wake_B", special = "rank", art = "assoc_plaza", thread = "self",
		title = "The Orb Turns Violet", text = "The hall goes quiet. The woman at the desk puts down her pen and looks at you for the first time. B-rank.",
		choices = { plain(1, "Hold your head up", { up("charisma", 1) }), plain(2, "Look for your family in the crowd", { up("willpower", 2) }) },
	},
	crown = {
		id = "sg_mon_rakan_04", special = "crown", art = "assoc_plaza", thread = "self",
		title = "It Knows Your Name", text = "The crown is the size of a dinner plate and it has been waiting on a chair. When you come in, it turns to face you.",
		choices = { plain(1, "Put it on", { up("strength", 3) }), plain(2, "Ask it what it wants", { up("willpower", 2) }) },
	},
	gate = {
		id = "hw_break_C_h", special = "turn", tone = "danger", art = "gate_street",
		title = "The school is on the other side", text = "The break has cut the street in two. The school bell is ringing, and it isn't time for the bell.",
		choices = { { index = 1, label = "Go through the break", enabled = true, go = true, stages = { "halls", "boss" }, stakes = { win = { up("strength", 3) }, lose = { up("vitality", -20) } }, clash = { fight = true, stat = "strength", statName = "Strength", odds = 0.5, threat = { level = 4, word = "Deadly" }, foe = { name = "Hollow Wolves", coins = 2, base = 4, coinPower = 3 }, player = { coins = 2, base = 4, coinPower = 3 } } }, plain(2, "Go round, over the roofs", { up("agility", 1) }), plain(3, "Wait for the guild") },
	},
}
function States.special(h, kind: string)
	if not h.ctx then
		h.startApp()
	end
	h.clearPending()
	local column = h.realPlayerGui:FindFirstChild("LifeSimModal"):FindFirstChildWhichIsA("Frame")
	States.specialClose = h.ui("EventCard").show(h.ctx, h.wrap(column), States.SPECIAL[kind], function() end)
	h.waitFor(function()
		return not h.has("SpecialLight")
	end, 4, "the card's light never ended")
	h.wait(0.6)
	h.assert(h.has("EventCard") and h.has("Roof") and h.has("Crest") and h.has("Kind"), "the card isn't a card that matters")
	h.assert(h.find("EventCard").Position.X.Offset == 0, "the card never came to the middle of the screen")
end
function States.specialOff(h)
	if States.specialClose then
		States.specialClose()
		States.specialClose = nil
		h.wait(0.4)
	end
end

-- A CARD YOU PLAY (UI/PlayedCard, Engine/Scenes), on the real server: this life stands in front of
-- it, at this age. `presses`: the labels pressed on it before the picture is taken.
function States.play(h, id: string, age: number, presses: { string }?, before: ((any) -> ())?)
	if not h.ctx then
		h.startApp()
	end
	local life = h.serverLife()
	if not (life and life.alive) then
		-- (asked for alone, with none of the screens before it: a life straight from the server)
		local res = h.call("newLife", { confirm = true })
		h.assert(res and res.ok ~= false, "no life: " .. tostring(res and res.error))
		h.pushLife()
		h.waitFor(function()
			return h.state.life ~= nil and h.state.life.alive
		end, 10, "the life never got to the screen")
		h.wait(1)
		if h.has("SkipTutorial") then
			h.press("SkipTutorial")
			h.wait(0.4)
		end
	end
	h.clearPending()
	h.closeSheets()
	life = h.serverLife()
	life.queue, life.age, life.playedAt = {}, age, nil -- (nothing was played for years)
	if before then
		before(life)
	end
	life.pending, life.play = id, nil
	h.pushLife()
	h.tapMoment()
	h.waitFor(function()
		return h.has("EventCard") and not h.has("SpecialLight")
	end, 10, "the card never came")
	h.wait(0.9)
	for _, words in presses or {} do
		h.assert(h.choice(words), "'" .. words .. "' can't be pressed")
		h.settle()
		h.wait(0.6)
	end
end
-- THE ONE THAT GOT AWAY (Games/BitLeveling/GotAway): its card at C, or the one at its den's door
function States.gotAway(h, which: string, id: string, age: number)
	States.play(h, "ga_" .. which .. "_" .. id, age, nil, function(life)
		local GA = h.S.sim.pack.gotAway
		life.flags.licensed, life.flags.awakened, life.flags.class_fighter, life.form = true, true, true, if which == "c" then "hunter_c" else "hunter_b"
		life.ga = { id = id, met = if which == "c" then 2 else 3, next = 0, how = "dodge", took = { k = "ribbon" }, c = if which == "c" then nil else "run" }
		GA.person(h.S.sim, life)
	end)
end
-- A STORY THAT STARTS IN THE STREET (Games/BitLeveling/StreetTales): the walk with its HUD, and the
-- card of somebody you walked up to over it. (Here nobody runs client/HunterLive's start, so its two
-- hooks are stood in for: tests/abilities_check has the real ones.) h.street = what they were told.
function States.street(h, id: string, age: number)
	States.play(h, "tl_ring_1", age) -- (a life, a year of it, and nothing on the screen after this)
	States.playOff(h)
	h.closeSheets()
	States.inCity(h)
	local HL = h.require(h.clientRoot.HunterLive)
	h.street = { layer = {}, was = { HL.walking, HL.cardLayer, HL.told } }
	local modal = h.realPlayerGui:FindFirstChild("LifeSimModal")
	local order = modal.DisplayOrder
	HL.walking = true
	HL.cardLayer = function(on: boolean)
		table.insert(h.street.layer, on)
		modal.Enabled, modal.DisplayOrder = on, if on then 43 else order
	end
	HL.told = function(title: string, text: string)
		h.street.told = { title = title, text = text }
		h.ui("TalkBox").tell(States.overlay(h), title, text)
	end
	local life = h.serverLife()
	life.queue, life.age, life.pending, life.play = {}, age, id, nil
	h.pushLife()
	h.waitFor(function()
		return h.has("EventCard") and not h.has("SpecialLight")
	end, 6, "their card never came up in the street")
	h.wait(0.9)
end
function States.streetOff(h)
	local was = h.street and h.street.was
	if was then
		local HL = h.require(h.clientRoot.HunterLive)
		HL.walking, HL.cardLayer, HL.told = was[1], was[2], was[3]
		h.ui("TalkBox").close()
		h.street = nil
	end
	States.combatOff(h)
	States.playOff(h)
end
-- a ring in the picture (UI/PlayedLook), by its name
function States.spot(h, name: string)
	for _, b in h.findAll("Spot") do
		if string.find(string.upper(tostring(b:GetAttribute("Label"))), string.upper(name), 1, true) then
			h.assert(h.press(b), "'" .. name .. "' can't be pressed")
			h.settle()
			h.wait(0.6)
			return
		end
	end
	h.assert(false, "nothing called '" .. name .. "' to look at")
end
-- a finger or the mouse on a thing: down, on the way, up. x, y: where on it, 0..1
function States.touch(h, b: any, kind: string, x: number?, y: number?)
	local pos, size = b.AbsolutePosition, b.AbsoluteSize
	local input = {
		UserInputType = if h.device.touch then Enum.UserInputType.Touch elseif kind == "InputChanged" then Enum.UserInputType.MouseMovement else Enum.UserInputType.MouseButton1,
		UserInputState = Enum.UserInputState.Begin, KeyCode = Enum.KeyCode.Unknown,
		Position = Vector3.new(pos.X + size.X * (x or 0.5), pos.Y + size.Y * (y or 0.5), 0),
	}
	if kind == "InputBegan" then
		h.fire(b, kind, input)
	else
		h.service("UserInputService")[kind]:Fire(input)
	end
end
-- the people at home are as old as they'd be (a picture sets your age, not theirs)
function States.kinAges(life: any)
	for i, r in life.relations do
		local from = ({ mother = 23, father = 25, parent = 24, guardian = 28, grandparent = 49 })[r.kind]
		if from and ((r.age or 0) < life.age + from - 4 or (r.age or 0) > life.age + from + 14) then
			r.age = life.age + from + i % 5
		end
	end
end
-- (Games/BitLeveling/Family) one of the family's own cards, about somebody of this kind who is close
-- (whatever a picture does to them is undone after it: States.kinOff)
function States.kinKeep(life)
	local function copy(v: any): any
		if type(v) ~= "table" then
			return v
		end
		local out = {}
		for k, x in v do
			out[k] = copy(x)
		end
		return out
	end
	States.kin = { relations = copy(life.relations), fam = copy(life.fam or {}), conditions = copy(life.conditions), sanity = life.sanity, loops = copy(life.loops) }
end
function States.kinCard(h, id: string, kind: string, age: number, presses: { string }?, more: ((any, any) -> ())?)
	States.play(h, id, age, presses, function(life)
		States.kinKeep(life)
		States.kinAges(life)
		local sim = h.S.sim
		local fam = sim.pack.family
		local who = nil
		for _, r in life.relations do
			who = if r.kind == kind and r.alive then r else who
		end
		who = who or sim:addRelation(life, { kind = kind, bond = 88, age = { age + 30, age + 30 } })
		who.bond = 88
		fam.join(life)
		life.fam.cards[id], life.fam.now = who.id, id
		if more then
			more(life, who)
		end
	end)
end
function States.kinOff(h)
	States.playOff(h)
	local life = h.serverLife()
	if life and States.kin then
		for k, v in States.kin do
			life[k] = v
		end
		States.kin = nil
		h.pushLife()
		h.wait(0.3)
	end
end
-- (it's answered, and nothing it would have led to comes)
function States.playOff(h)
	h.clearPending()
	local life = h.serverLife()
	if life then
		life.queue, life.scheduled, life.pending, life.play = {}, {}, nil, nil
		for flag in life.flags do
			if string.sub(flag, 1, 3) == "tl_" then
				life.flags[flag] = nil
			end
		end
		h.pushLife()
	end
	h.wait(0.4)
end
-- a card whose first choice walks you into a Gate: it is taken away on the server, never answered (whoever went
-- in would be out in the city for every picture after this one, where a life's cards wait)
function States.cardOff(h)
	local life = h.serverLife()
	if life then
		life.queue, life.scheduled, life.pending, life.play, life.ga = {}, {}, nil, nil, nil
		h.pushLife()
	end
	for _ = 1, 4 do
		h.wait(0.4)
		if not h.has("EventCard") then
			break
		end
		-- (a press on it now is answered "nothing to decide", and it goes)
		h.pickChoice()
		h.settle()
	end
end

-- the fight goes on: both sides whole again, so no picture of it ends it
-- (why there is no fight any more: said in the assert)
function States.why(h): string
	local life = h.serverLife()
	local d = life and life.battleDone
	local list = h.has("FightView") and "the screen still shows it" or "no fight on the screen"
	return string.format("%s, %s, %d of %d HP, turns %s, %s", tostring(d and d.outcome), if life and life.alive then "alive" else "dead", life and life.stats.vitality or -1, life and life.maxHealth or 0, tostring(d and d.turns), list)
end
function States.fresh(h)
	local life = h.serverLife()
	local b = life and life.battle
	if b then
		b.hp = b.maxHp
		life.stats.vitality = math.max(life.stats.vitality or 0, life.maxHealth or 100)
	end
end
-- the fight as the server has it now, sent to the screen
function States.sendFight(h, life)
	local S = h.S
	local key = tostring(life.id)
	local res = S.lifeResponse(h.session(), S.sim.newReport())
	res.battle = S.Engine.Battle.view(S.sim, life, { [key] = life }, key)
	for p in S.sessions do
		S.pushTo(p, res)
	end
end
-- (BitLeveling) a boss moment on the open fight: the server's fight is given a game (the spec
-- Engine/FightTurns makes for that family and phase) and the screen is sent the fight as it is
-- now, so each kind of moment gets its picture whichever boss is up
function States.bossMoment(h, family: string, phase: number, tip: string?)
	-- (the moment before plays itself out first)
	h.waitFor(function()
		return not h.has("BossGame") and not h.has("Timing") and not h.has("Brace") and h.has("Act_attack")
	end, 20, "a moment didn't end")
	h.wait(0.4)
	local S = h.S
	local sim = S.sim
	local life = h.serverLife()
	h.assert(life and life.battle, "the fight is over: " .. States.why(h))
	local FightTurns = h.require(h.sharedRoot.Engine.FightTurns)
	local spec = FightTurns.gameFor(family, phase, { rng = 4242 })
	if tip then
		spec.tip = tip
	end
	-- (its kicker names the phase the fight is in)
	spec.phase = life.battle.phase or spec.phase
	life.battle.game = spec
	States.lastSpec = spec
	States.sendFight(h, life)
	h.waitFor(function()
		return h.has("BossGame")
	end, 6, "no boss moment")
	h.wait(0.3)
end

local function hunterLife(h, rankForm: string?, class: string?)
	-- a grown-up awakened Hunter: the form is the licence (E to S), the flag the class
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "stat", stat = "vitality", value = 400 })
	-- a working Hunter's numbers (a fresh life's are a child's)
	for stat, value in { strength = 120, agility = 96, intelligence = 74, willpower = 88, charisma = 60 } do
		pcall(h.admin, { op = "stat", stat = stat, value = value })
	end
	-- (a life already in that form answers "They already are": that is fine here)
	pcall(h.admin, { op = "form", id = rankForm or "hunter_c" })
	h.admin({ op = "flag", id = "class_" .. (class or "fighter") })
	h.admin({ op = "flag", id = "aw_done" })
	local life = h.serverLife()
	if life and life.gw then
		life.gw.class = class or "fighter"
	end
	h.pushLife()
	h.clearPending()
	h.tapMoment()
end

-- THE GUILDS (Games/BitLeveling/Guilds.luau, server/HunterLive/GateAccess): a B-rank Skyforge
-- Hunter in Gangnam with a year of Gates behind them, the Hunter app holding an alert of every
-- kind (their guild's Gate, the roster's, another guild's, a Red Gate warning, a contract, a
-- live Gate), and two licences at auction, one they hold and one they were outbid on
local function guildLife(h)
	local S = h.S
	local sim = S.sim
	local HW = S.Engine.HunterWorld
	local G = S.Content.hunterWorld.guilds
	h.closeSheets()
	h.closeEvent()
	h.clearPending()
	-- (a boss fight left open by an earlier state is put away: battle = false closes its view)
	do
		local l0 = h.serverLife()
		if l0 then
			l0.battle, l0.battleWith, l0.battleDone = nil, nil, nil
		end
		local res = S.lifeResponse(h.session(), sim.newReport())
		res.battle = false
		res.applyAll = true
		for p in S.sessions do
			S.pushTo(p, res)
		end
		h.wait(0.3)
	end
	hunterLife(h, "hunter_b", "fighter")
	h.admin({ op = "flag", id = "licensed" })
	local life = h.serverLife()
	life.district = "seoul_gangnam"
	life.money = 1400
	life.queue = {}
	-- (a world with Gates in it for these pictures: the rig's life may have lived past the
	-- rewrite; guild-closed puts it back)
	h.guildRewritten = life.flags.world_rewritten
	life.flags.world_rewritten = nil
	local extra = {}
	G.join(sim, life, "skyforge", extra)
	if life.career then
		life.career.rank = 2
	end
	local gd = G.state(life)
	gd.favour, gd.loyalty = 46, 58
	gd.set.other = true
	G.meet(sim, life, G.byId.skyforge, G.byId.skyforge.master, extra, 41)
	-- a year of Gates: the incident board fills with their owners
	HW.year(sim, life, sim.newReport())
	-- (the cards it queued are dropped, and so is each one's "waiting" flag, or a raid of the
	-- same kind would be refused later as already waiting)
	local function dropQueue()
		for _, id in life.queue or {} do
			life.flags["hw_on_" .. id] = nil
		end
		if life.pending then
			life.flags["hw_on_" .. life.pending] = nil
		end
		life.queue = {}
		life.pending = nil
	end
	dropQueue()
	gd.alerts = {}
	gd.lots = {}
	local cfg = HW.config(S.Content)
	local _, mode = HW.modeOf(sim, life)
	local d = sim:districtDef(life)
	local function gate(rank: number, set: any)
		local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = d, districtId = life.district, rank = rank, kind = set.kind or "gate", place = "street" })
		HW.lifecycle(life, inc, { mode = mode, breakDays = cfg.breakDays, capacity = 1 })
		local gw = HW.state(life)
		gw.serial += 1
		inc.n = gw.serial
		inc.readRank = rank
		inc.unseen = nil
		inc.theme = nil
		for k, v in set do
			inc[k] = v
		end
		return inc
	end
	local mine = gate(4, { outcome = "cleared" })
	G.setOwner(mine, G.byId.skyforge)
	local roster = gate(3, { outcome = "cleared" })
	local theirs = gate(4, { outcome = "cleared" })
	G.setOwner(theirs, G.byId.ironvale)
	local red = gate(3, { kind = "red", outcome = "red_lost" })
	G.year(sim, life, sim.newReport(), { mine, roster, theirs, red })
	local a5 = gate(5, { auction = true, outcome = "cleared", monster = "wyverns" })
	local odd = gate(2, { kind = "double", auction = true, odd = true, outcome = "double_lost", monster = "something nobody had a name for" })
	G.year(sim, life, sim.newReport(), { a5, odd })
	-- a contract from a guild that isn't yours, and a live Gate's alert
	local c = gate(4, { outcome = "cleared" })
	G.setOwner(c, G.byId.azure_tide)
	gd.contracts[G.keyOf(c)] = { guild = "azure_tide", guildName = "the Azure Tide Guild", short = "Azure Tide", fee = 22, year = life.year }
	local cacc = G.access(sim, life, c)
	G.addAlert(life, { kind = "contract", title = "CONTRACT · Azure Tide · B-rank", text = "The Azure Tide Guild needs a B-rank Hunter for the Gate at " .. tostring(c.placeName) .. ", Seoul: 22 million won to go in, and a share of the crystals.", tone = "good", action = "raid", access = cacc, inc = G.compact(c), rank = 4, owner = "the Azure Tide Guild" })
	G.addAlert(life, { kind = "guild", live = true, title = "GATE ALERT · C-rank · LIVE", text = "C-rank Gate at Market Street: licensed to Skyforge. Your guild holds the license, and you're on the strike list.", tone = "good", action = "go", access = { ok = true, route = "guild", label = "Your guild's Gate", how = "Your guild holds the license, and you're on the strike list." }, rank = 3 })
	G.addAlert(life, { kind = "challenge", live = true, war = "shot", guild = "ironvale", action = "war", tone = "danger", title = "IRONVALE WANTS A REMATCH", text = "War at their tower. Win: 40 million won and their Gates this season. No answer in 10 minutes, and the win is theirs." })
	dropQueue()
	-- the auction: a generous bid on the odd one (held), a fair one on the A-rank (the guilds answer)
	for _, lot in gd.lots do
		local amount = if lot.odd then G.minBid(lot) * 3 else G.minBid(lot)
		pcall(h.call, "gdBid", { lot = lot.id, amount = amount })
	end
	-- (the alerts read once: two left new)
	for i, a in gd.alerts do
		a.read = i > 2
	end
	h.pushLife()
	return life
end

-- (Roblox says nothing when a viewport draws blank: a picture's option keeps its name, in words, clear
-- of the picture, so an empty box never hides which one it is: UI/LookPics)
local function namedPictures(h)
	local n, drawn = 0, 0
	for _, box in h.realPlayerGui:GetDescendants() do
		if box.Name == "PictureBox" then
			local pic = box:FindFirstChild("Picture")
			drawn += if pic and pic.ImageTransparency == 0 then 1 else 0
			local b = box.Parent
			local name = b:FindFirstChild("OptionName")
			n += 1
			h.assert(b:IsA("TextButton") and b.Active, "an option with a picture can't be pressed")
			h.assert(name ~= nil and name.Visible and #name.Text > 0 and name.TextTransparency < 0.1, "an option with a picture has no name: " .. tostring(b:GetAttribute("Option")))
			-- (two lines of 12 px letters, about 6.9 px each: a name longer than that is cut)
			-- (tests/flows_check presses through without laying a page out: no width to measure there)
			local okW, wide = pcall(function()
				return name.AbsoluteSize.X
			end)
			h.assert(name.TextWrapped and name.TextTruncate == Enum.TextTruncate.None and (not okW or #name.Text * 6.9 <= 2 * wide * 0.92), "an option's name doesn't fit under its picture: " .. name.Text)
			-- (the picture ends NAME_H over the foot of the tile; the name stands on the foot)
			h.assert(box.Size.Y.Scale == 1 and box.Size.Y.Offset + box.Position.Y.Offset <= -30 and name.AnchorPoint.Y == 1 and name.Size.Y.Offset - name.Position.Y.Offset <= 31, "the picture is over the name")
		end
	end
	h.assert(n > 5, "no option has a picture")
	h.assert(drawn > 5, "the options' pictures aren't drawn: " .. drawn .. " of " .. n)
end
-- a full-screen layer of its own (the live city opens the news board and the market on one)
local function clearCards(h)
	-- (a gain or a find that a picture before left up: in the game those wait for a scene's end)
	pcall(function()
		h.ui("ChestPop").close()
		h.require(h.clientRoot.Notices).clear()
	end)
end
local function overlay(h)
	clearCards(h)
	local real = h.realPlayerGui:FindFirstChild("UiShotOverlay")
	if real then
		real:Destroy()
	end
	local gui = h.wrap(h.roblox.Instance.new("ScreenGui"))
	gui.Name = "UiShotOverlay"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 25
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = h.gui
	return gui
end
-- what a Gate gave (as server/HunterLive/ClearHaul counts it), with a very long name and a big number
States.HAUL = {
	money = 12450, crystals = 1284, xpFrom = 4100, xpTo = 9300, want = { level = 40, text = "a harder first hit" }, items = { "w_frostwall_3" },
	list = {
		{ kind = "weapon", id = "w_frostwall_3", name = "Frostwall Pavise of the Last Winter Watch", rank = 4, n = 1 },
		{ kind = "core", name = "C-rank core", rank = 3, n = 2 },
		{ kind = "part", name = "Enchant lens", rank = 2, n = 3 },
	},
}
-- a page of HUNTER WORK (client/WorkBoards) with what the server would have said
-- a big moment (UI/Moments: "YOUR CLASS") has the screen: what comes next waits for its end, as in play
function States.still(h)
	for _ = 1, 40 do
		if not h.has("MomentStage") then
			return
		end
		h.wait(0.3)
	end
end
function States.work(h, tab: string, answer: any)
	States.still(h)
	local WB = h.require(h.clientRoot.WorkBoards)
	overlay(h)
	answer.ok = true
	WB.open(function()
		return answer
	end, tab)
	h.wait(0.8)
end
-- CITY STORIES, answered from here
function States.stories(h, start: number?)
	States.still(h)
	local CS = h.require(h.clientRoot.CityStories)
	CS.open(overlay(h), function(_, data)
		if data and data.id then
			return { ok = true, name = "The last table", who = "Mrs. Gil", n = 3, total = 6, here = true, place = "Market", text = "She sets two bowls down. One of them is for somebody who hasn't come in for nine years. 'Sit,' she says. 'It gets cold.'", choices = { "Sit down and eat with her", "Ask who the second bowl is for", "Say you can't stay, and leave the money for both" } }
		end
		return { ok = true, list = { { name = "The last table", place = "Market", n = 3, total = 6 }, { name = "Side B", place = "Plaza", n = 1, total = 6 } } }
	end, function() end, function() end, start)
	h.wait(0.8)
end
function States.storiesOff(h)
	h.require(h.clientRoot.CityStories).close()
	h.wait(0.3)
end
function States.workOff(h)
	h.press("Close")
	h.wait(0.3)
end
States.overlay = overlay

-- (the Guild Quarter's six guilds, as the war screen gets them)
local function warRivals(h): { any }
	local rivals = {}
	local GW = h.require(h.sharedRoot.Games.BitLeveling.GuildWars)
	local past = { ironvale = { w = 1, l = 0, d = 0, last = "w" }, morning_star = { w = 2, l = 1, d = 0, last = "w" }, crimson_kite = { w = 0, l = 1, d = 0, last = "l" } }
	for _, g in GW.rivalsFor() do
		table.insert(rivals, { id = g.id, short = g.short, name = g.name, tier = g.tier, master = g.master.name, rank = GW.waveRank(g.tier, 4), masterRank = GW.masterRank(g.tier, 4), money = GW.prize(g.tier), home = g.home, past = past[g.id], busy = g.id == "ironvale" })
	end
	return rivals
end
-- a guild's view without a life behind it: your guild (Strike Team in it) and every other one
local function guildView(h, id: string): (any, any)
	local G = h.require(h.sharedRoot.Games.BitLeveling.Guilds)
	local life = { id = "shot", age = 27, year = 31, relations = {}, flags = {}, stats = {}, gd = { guild = id, favour = 52, loyalty = 48, joined = 24, met = {}, rec = { [id] = { c = 3, l = 0, h = 1, p = 60, y = 31, yp = 40, log = { { w = "cleared", r = 4, at = "Harbor Yards", y = 31 }, { w = "helped", r = 3, at = "Riverside", y = 30 } } } } } }
	local def = G.byId[id]
	local mine = G.card(def)
	mine.grade, mine.trend, mine.rivals = G.gradeOf(def), G.repTrend(def, life.year), def.rivals
	mine.rank, mine.rankName, mine.ranks = 3, G.rankName(3), G.RANK_NAMES
	mine.favour, mine.loyalty, mine.joined, mine.salary, mine.title, mine.strike, mine.gates = 52, 48, 24, 180, "Strike Team", true, { { rank = 4, place = "Harbor Yards", city = "Seoul", outcome = "cleared" } }
	mine.people = { { id = 5, name = def.officers[1].name, rank = def.officers[1].rank, bond = 46 } }
	mine.page = G.page and G.page(nil, life, id) or nil
	mine.next = { title = "Squad Leader", place = 3, favour = 52, need = 60, ok = false, why = "8 more favor. Clear Gates with the guild, and stay with it." }
	local dir = {}
	for _, g in G.LIST or h.require(h.sharedRoot.Games.BitLeveling.GuildList) do
		local c = G.brief(g)
		c.place, c.tie = G.record.place(life, g), G.people.tie(def, g)
		c.canApply, c.why, c.local_, c.here, c.mine, c.trend = false, "You're in a guild already.", g.country == def.country, g.home == def.home, g.id == id, G.repTrend(g, life.year, 6)
		table.insert(dir, c)
	end
	return { guild = mine, directory = dir, rank = "B", alerts = {}, lots = {}, settings = {} }, function(name: string, payload: any)
		if name == "gdPage" then
			return { ok = true, page = G.page(nil, life, payload.id) }
		end
		return { ok = true }
	end
end
-- (the sheet's list, moved so a part of it is at the top)
local function guildScroll(h, name: string)
	local part = h.gui:FindFirstChild(name, true)
	h.assert(part ~= nil, name .. " isn't on the sheet")
	local list = part.Parent
	list.CanvasPosition = h.roblox.Vector2.new(0, math.max(0, part.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y - 34))
	h.wait(0.3)
end

-- THE AUCTION HOUSE (server/AuctionHouse, in the rig's per-server store): listings from other
-- Hunters, written into the store and its index the way a listing on another server would be
local AUCTION_SELLERS = { { 9101, "Hunter Baek" }, { 9102, "Hunter Yoon" }, { 9103, "Hunter Seo" } }
local function auctionCut(p: number): (number, number)
	local f = math.floor(p * 0.1 + 0.5)
	return f, p - f
end
-- (the market is a calm screen: what earlier states left open is put away; then something to sell,
-- and money for the deposits and the bids)
auctionReady = function(h)
	if h.auctionIsReady then
		return
	end
	h.auctionIsReady = true
	h.ui("HunterBoard").close()
	h.wait(0.2)
	pcall(function()
		for _, name in { "BattleView", "FightView" } do
			local bv = h.find(name)
			if bv then
				bv.Visible = false
			end
		end
	end)
	for _, id in { "w_frostbite_saber_2", "w_warlord_blade_3_s", "w_crystal_longsword_1", "w_thousand_cut_2+infuse_lightning2+keen3" } do
		pcall(h.admin, { op = "gear", id = id })
	end
	pcall(h.admin, { op = "stat", stat = "money", value = 60000 })
	local life = h.serverLife()
	if life then
		life.mats = { crystals = 340, cores = { 6, 4, 3, 2, 1, 0 } }
		-- (builds) wearables: two rings and a belt worn, two more in the wardrobe
		life.gear = life.gear or {}
		life.gear.ring, life.gear.ring2, life.gear.waist = "wr_recruit_s_steel_band", "wr_nightveil_ring", "wr_recruit_s_utility_belt"
		life.wardrobe = { "wr_wildwind_feathered_band", "wr_lucky_cat_pendant" }
	end
end
-- the market's page, scrolled down
marketScroll = function(h, y: number)
	local market = h.find("Market")
	local scroll = market and market:FindFirstChild("Body", true)
	h.assert(scroll ~= nil, "the market isn't open")
	scroll.CanvasPosition = Vector2.new(0, y)
	h.wait(0.8)
end
-- (some seconds go by for what you have up with the city: its people bid meanwhile)
saleTime = function(h, id: string, seconds: number)
	local book = h.session().profile.Data.auction.city
	for _ = 1, math.ceil(seconds / 5) do
		local S = book.sales[id]
		if not S then
			break
		end
		S.c, S.e, S.nb = S.c - 5, S.e - 5, S.nb - 5
		h.S.AuctionHouse.step()
	end
	h.wait(0.3)
end
-- (a story at the Auction House, now, this one: server/AuctionHouse/Tales)
taleNow = function(h, id: string)
	local data = h.session().profile.Data
	local AH = h.S.AuctionHouse
	local uid = 0
	for p in h.S.sessions do
		uid = p.UserId
	end
	local L = AH.city.bringTale(data, data.auction, uid, id, AH.now())
	h.assert(L, "nobody comes with " .. id)
	return L
end
-- (the listing that comes with a story: { [id] = it })
taleRow = function(h)
	local out = {}
	for id, L in h.session().profile.Data.auction.city.shelf do
		if L.tl then
			out[id] = L
		end
	end
	return out
end
auctionSeed = function(h)
	local AH = h.require(h.serverRoot.AuctionHouse)
	local Weapons = h.require(h.sharedRoot.Hunter.Weapons)
	local ah = h.S.AuctionHouse
	local Ledger = AH.Ledger
	local t = ah.now()
	local healer = "w_frostbite_saber_3"
	for _, w in Weapons.list do
		if w.class == "healer" and w.grade == 6 then
			healer = Weapons.gearId(w.id, 3, false, { { id = "vigor", lv = 3 }, { id = "manaflow", lv = 2 } })
			break
		end
	end
	local specs = {
		{ seller = 1, item = { k = "w", g = "w_starfall_edge_3_s+infuse_void5+keen5+leech4+precision5" }, mode = "auction", start = 400000, buyout = 900000, hours = 48, age = 3600 * 7, bids = { { 2, 420000 }, { 3, 441000 } } },
		{ seller = 2, item = { k = "w", g = "w_frostbite_saber_2+keen3" }, mode = "fixed", start = 260, hours = 24, age = 3600 },
		{ seller = 3, item = { k = "c", q = 250 }, mode = "fixed", start = 480, hours = 12, age = 600 },
		{ seller = 1, item = { k = "o", r = 5, q = 3 }, mode = "auction", start = 900, hours = 12, age = 3600 * 11.5, bids = { { 2, 950 } } },
		{ seller = 2, item = { k = "w", g = "w_ogre_greatsword_3" }, mode = "auction", start = 120, hours = 24, age = 1200 },
		{ seller = 3, item = { k = "w", g = healer }, mode = "fixed", start = 5400, hours = 48, age = 200 },
		-- (builds) wearables: a B-grade ring of a set with bids, an S-grade mantle, a torc, a mask
		{ seller = 2, item = { k = "a", g = "wr_starlit_signet" }, mode = "auction", start = 260, buyout = 720, hours = 24, age = 3600 * 3, bids = { { 1, 280 }, { 3, 300 } } },
		{ seller = 3, item = { k = "a", g = "wr_lich_s_tattered_mantle" }, mode = "fixed", start = 24000, hours = 48, age = 1800 },
		{ seller = 1, item = { k = "a", g = "wr_bastion_oath_gorget" }, mode = "fixed", start = 340, hours = 24, age = 900 },
		{ seller = 2, item = { k = "a", g = "wr_nightveil_mask" }, mode = "auction", start = 60, hours = 12, age = 3600 * 5, bids = { { 3, 70 } } },
	}
	for i, sp in specs do
		local id = string.format("Lrig%04d", i)
		local seller = AUCTION_SELLERS[sp.seller]
		local L = Ledger.newListing({ id = id, seller = seller[1], sname = seller[2], item = sp.item, mode = sp.mode, start = sp.start, buyout = sp.buyout, dep = 1, now = t - sp.age, hours = sp.hours })
		for j, b in sp.bids or {} do
			L = Ledger.bid(L, { id = id .. "b" .. j, u = AUCTION_SELLERS[b[1]][1], n = AUCTION_SELLERS[b[1]][2], a = b[2] }, t - sp.age + 60 * j, auctionCut) or L
		end
		-- (the made-up bidders' refunds go nowhere)
		L.dl, L.done = {}, {}
		ah.store:update("L_" .. id, function(old)
			return Ledger.create(old, L)
		end)
		ah.store:indexPut(id, Ledger.summary(L, ah.items.code(L.item)), L.ends)
		ah.store:schedulePut(id, L.ends)
	end
	ah.refreshCache()
end
-- another Hunter outbids you: the listing takes their bid, and your money comes back
auctionOutbid = function(h, id: string, amount: number)
	local AH = h.require(h.serverRoot.AuctionHouse)
	local ah = h.S.AuctionHouse
	ah.store:update("L_" .. id, function(old)
		return AH.Ledger.bid(old, { id = id .. "x", u = AUCTION_SELLERS[3][1], n = AUCTION_SELLERS[3][2], a = amount }, ah.now(), auctionCut)
	end)
	ah.touch(id)
end

-- THE COMBAT HUD (client/UI/CombatHud.luau), the way the live client shows it while you walk the
-- city or a Gate: the life's own screens are put away, the HUD is drawn from one of
-- client/CombatDemo.luau's scenes (the server's message shapes, with made-up numbers), and
-- behind it a room of parts with the marks on its floor (client/CombatWorld.luau). `input`:
-- "keys" | "pad" | "touch" (default: what the device has).
local function combat(h, sceneName: string, input: string?, room: string?)
	local Abilities = h.require(h.sharedRoot.Hunter.Abilities)
	local CombatHud = h.ui("CombatHud")
	local CombatDemo = h.require(h.clientRoot.CombatDemo)
	local CombatWorld = h.require(h.clientRoot.CombatWorld)
	States.combatOff(h)
	h.combatHidden = {}
	for _, g in h.realPlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			g.Enabled = false
			table.insert(h.combatHidden, g)
		end
	end
	local gui = h.wrap(h.roblox.Instance.new("ScreenGui"))
	gui.Name = "HunterCombatHud"
	gui.DisplayOrder = 39
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = h.gui
	local dev = h.device
	local kind = input or (if dev.touch then "touch" else "keys")
	local hud = CombatHud.new(gui, {
		screen = Vector2.new(dev.width, dev.height - dev.inset),
		input = kind,
		moveOf = function(id)
			return Abilities.byId[id]
		end,
		elementColor = function(element)
			local c = Abilities.colorOf(element, "core")
			return h.roblox.Color3.fromRGB(c[1], c[2], c[3])
		end,
	})
	CombatDemo.show(hud, CombatDemo.scene(sceneName, Abilities), CombatHud.COLORS.danger)
	local make = { new = function(className)
		return h.wrap(h.roblox.Instance.new(className))
	end }
	h.world = CombatWorld.demoRoom(make, function(proxy)
		return h.realOf[proxy]
	end, room or sceneName, dev)
	h.combatHud = hud
	return hud
end
-- the events' own line over a Hunter walking the open world (client/LiveEvents); `open`: its whole card
function States.crowd(h, events: { any }, open: boolean?): any
	combat(h, "city")
	h.combatHud:setNearby(nil) -- (no Gate of the city's out here)
	local LiveEvents = h.require(h.clientRoot.LiveEvents)
	local walker = {
		GetAttribute = function(_, key)
			return key == "HunterLive" or nil
		end,
		FindFirstChild = function(_, name)
			return if name == "HumanoidRootPart" then { Position = Vector3.new(0, 3, 0) } else nil
		end,
	}
	local st = LiveEvents.init({ gui = h.gui, me = 1, screen = Vector2.new(h.device.width, h.device.height - h.device.inset), character = function()
		return walker
	end })
	h.liveEventsGui = st and st.screen
	LiveEvents.on({ liveEvents = events })
	if open then
		st.open = true
	end
	h.wait(0.6)
	return st
end
function States.crowdOff(h)
	pcall(function()
		h.require(h.clientRoot.LavaGauge).stop()
	end)
	h.require(h.clientRoot.LiveEvents).reset()
	h.liveEventsGui = nil
	States.combatOff(h)
end
-- Old Bellows' crater: `say` a line of his story's hud, `part` of his breath with `left` seconds of it to go
function States.crater(h, say: string, part: string, left: number, progress: any?)
	local story = h.require(h.sharedRoot.Games.BitLeveling.KettlehornStory)
	local T = story.bellows or story.STORY.bellows
	States.crowd(h, { { id = 99001, kind = "isleday", title = "Kettlehorn", sub = "3 in the crater", at = { 40, 0, -120 }, mine = {}, line = "Old Bellows 2/3", lineAt = { 6, 0, -30 },
		objective = T.hud[say], progress = progress, boss = { name = "Old Bellows", hp = 412300, maxHp = 1180000, phase = 2, phases = 3 } } }, true)
	h.combatHud:setTarget({ name = "Old Bellows", rank = 6, hp = 412300, maxHp = 1180000, locked = true, boss = true })
	local rules = h.require(h.sharedRoot.Games.BitLeveling.LavaRules)
	local Gauge = h.require(h.clientRoot.LavaGauge)
	local root = { Parent = true, GetAttribute = function(_, key)
		return ({ Breath = part, BreathFor = 5, BreathT0 = -(5 - left) } :: any)[key]
	end }
	Gauge.nextTry = 0
	Gauge.step(root, rules, 0, false)
	h.assert(Gauge.state() ~= nil, "his breath has no line")
	h.wait(0.3)
end
-- a hint in the middle of that fight, the way the queue says it (client/Notices "how": split, then the HUD's own line)
function States.island(h, text: string)
	States.crater(h, "hot", "hold", 1.6)
	local head, rest = h.require(h.clientRoot.Notices).split(text)
	h.combatHud:moment({ title = head, sub = rest, hold = 3.4, rank = 1 })
	h.wait(0.3)
	h.assert(h.findText(head) ~= nil, "the hint isn't on the screen")
end
-- (for a card over it: States.street)
function States.inCity(h)
	local hud = combat(h, "city")
	hud:setQuiet(true)
	return hud
end
-- the corner's buttons and the menu over a scene, with every entry it has (they do nothing here)
function States.cityMenu(h, sceneName: string, open: string?)
	local hud = combat(h, sceneName, nil, if sceneName == "city" then nil else "boss")
	hud.s.moment = nil
	if hud.live then
		hud.live.frame:Destroy()
		hud.live = nil
	end
	if sceneName == "city" then
		hud:setNearby({ far = true, title = "Nearest Gate", kind = "C-rank, 640 m NE", rank = 3, canRespond = true, text = "" })
		hud:setQuiet(true)
		for _, id in { "attack", "heavy", "dodge", "block", "potion", "lock" } do
			for _ = 1, 3 do
				hud:used(id)
			end
		end
		hud:step(0.02)
	end
	local gui = h.wrap(h.roblox.Instance.new("ScreenGui"))
	gui.Name = "UiShotOverlay"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 40
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = h.gui
	local CityMenu = h.ui("CityMenu")
	local Controls = h.require(h.sharedRoot.Hunter.Controls)
	local scene = hud.s
	local menu = CityMenu.new(gui, {
		who = function()
			return { name = "Seo-yun Han", class = "fighter", rank = 3, level = 24, into = 144, need = 362, money = "12 million won", crystals = 40 }
		end,
		fight = function()
			local d = scene.dungeon or {}
			return { inGate = true, rank = d.rank, kind = d.kind, title = d.title, objective = d.objective, left = "1 left", party = scene.party or d.party }
		end,
		keyOf = function(a)
			local def = Controls.byId[a]
			return if def and def.key ~= "" then Controls.label(def.key) else nil -- (like the client: no key, no hint)
		end,
		life = function()
			return { age = 24, key = "24", weapon = (function()
				for _, g in h.state.life.gear or {} do
					if g.slot == "weapon" then
						return g.id
					end
				end
				return "w_warlord_blade_3_s"
			end)(), face = function(parent)
				local v = h.ui("AvatarView").new(h.ctx, { size = UDim2.fromScale(1, 1), framing = "portrait", background = false, zIndex = 8 })
				v.frame.Parent = parent
				v:set(h.state.life.appearance)
			end }
		end,
	})
	for id, item in CityMenu.PLACES do
		local it = table.clone(item)
		it.id = id
		it.onClick = function() end
		if id == "skills" then
			it.say = function()
				return "15 points to spend"
			end
		end
		-- (the barrow is a Gravecaller's alone, as client/HunterLive wires it: this one is a Fighter)
		if id == "barrow" then
			it.showInMenu = function()
				return false
			end
		end
		if id == "more" then
			it.fightShow = function(v)
				return v.inGate ~= true
			end
		end
		menu.add(it)
	end
	menu.setCorner(true, sceneName ~= "city")
	if open then
		menu[open]()
	end
	h.wait(0.3)
	return menu
end
-- (and back to the life's own screens)
-- a notice over the walked city, on the layer and in the place it has there
function States.notice(h, n)
	local Alerts, Notices, HudSlots = h.ui("Alerts"), h.require(h.clientRoot.Notices), h.require(h.clientRoot.HudSlots)
	local gui = h.wrap(h.roblox.Instance.new("ScreenGui"))
	gui.Name = "UiShotNotice"
	gui.DisplayOrder = 46
	gui.Parent = h.gui
	Notices.clear()
	Alerts.mount(gui)
	local L = HudSlots.layout(h.device.width, h.device.height, { has = {}, touch = h.device.touch })
	Alerts.setTop(L.alertsTop)
	Notices.send(n)
	h.wait(0.6)
	-- (with the city's own line up: everything in the place it has in the game)
	if h.liveEventsGui then
		local old = HudSlots.characterHook
		HudSlots.characterHook = old or function()
			return {
				GetAttribute = function(_, key)
					return key == "HunterLive" or nil
				end,
			}
		end
		HudSlots.step()
		h.wait(0.3)
		HudSlots.step()
		h.wait(0.2)
		HudSlots.characterHook = old
	end
end
function States.noticeOff(h)
	h.require(h.clientRoot.Notices).clear()
	local gui = h.realPlayerGui:FindFirstChild("UiShotNotice")
	if gui then
		gui:Destroy()
	end
	local toasts = h.realPlayerGui:FindFirstChild("LifeSimToast")
	if toasts then
		h.ui("Alerts").mount(h.wrap(toasts:FindFirstChild("Column")))
	end
	States.combatOff(h)
end
-- a Gate's powers over a fight's screen (UI/PowerPick)
function States.powers(h, hud, view: any, fight: boolean, counts: any?)
	local PowerPick = h.ui("PowerPick")
	local dev = h.device
	local pick = PowerPick.new(hud.root.Parent, { screen = Vector2.new(dev.width, dev.height - dev.inset), input = if dev.touch then "touch" else "keys" })
	pick:set(view)
	pick:step(0.2, { fight = fight, show = true, count = function(id)
		return counts and counts[id]
	end })
	h.powerPick = pick
	return pick
end
-- (the Monarch Invasion on the walking HUD; more: what its state carries)
function States.monarch(h, name, more)
	combat(h, "city")
	local Invasion = h.require(h.clientRoot.Invasion)
	Invasion.clear()
	local folder = h.wrap(h.roblox.Instance.new("Folder"))
	folder.Name = "MonarchFx"
	-- (in the game the screens stand beside the walking HUD's, in the player's own folder)
	local beside = h.wrap(h.roblox.Instance.new("ScreenGui"))
	beside.Name, beside.Parent = "MonarchBeside", h.gui
	h.monarchGui = beside
	h.fxFolder = folder
	local t = h.now()
	local d = { id = 1, name = name, lord = "corrow", rank = 4, at = { 0, 0, -60 }, floor = 0, began = t - 19, ends = t + 60, opened = t - 19, label = "Harbor Street" }
	for k, v in more do
		d[k] = v
	end
	if more.ends then
		d.ends = t + more.ends
	end
	Invasion.on(beside, folder, h.call, function() end, function() end, { state = d })
	return Invasion
end
function States.monarchOff(h)
	pcall(function()
		h.require(h.clientRoot.Invasion).clear()
	end)
	for _, key in { "fxFolder", "monarchGui" } do
		if h[key] then
			h[key]:Destroy()
			h[key] = nil
		end
	end
	States.combatOff(h)
end
function States.combatOff(h)
	local over = h.realPlayerGui:FindFirstChild("UiShotOverlay")
	if over then
		over:Destroy()
	end
	for _, name in { "HunterCombatHud", "HunterCornerGui" } do
		local old = h.realPlayerGui:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	for _, g in h.combatHidden or {} do
		g.Enabled = true
	end
	h.combatHidden = nil
	h.world = nil
	h.combatHud = nil
end

-- GOING IN TOGETHER: the group view server/HunterLive/Dungeon puts on a Gate four Hunters walk
-- (G.view: carried, team, fork, down; G.results at the end), with made-up names and numbers. The
-- screen's C-rank Fighter is carried through a B-rank Gate by the two B-ranks; an E-rank is too.
local GROUP_TEAM = {
	{ name = "Han Jae-won", userId = 9001, rank = 4, class = "tanker", hp = 610, maxHp = 820, state = "in" },
	{ name = "Seo Ye-rin", userId = 9002, rank = 4, class = "healer", hp = 352, maxHp = 380, state = "in" },
	{ name = "Seo-yun Han", userId = 9003, rank = 3, class = "fighter", hp = 300, maxHp = 420, state = "in", carried = 1, me = true },
	{ name = "Bae Tae-oh", userId = 9004, rank = 1, class = "mage", hp = 140, maxHp = 210, state = "in", carried = 3 },
}
local GROUP_RESULTS = {
	{ name = "Han Jae-won", userId = 9001, rank = 4, kills = 17, dealt = 21840, taken = 2610, money = 24, chests = 3, crystals = 2, weapons = 1, potions = 1, xp = 374, downs = 0, revives = 1, state = "in", best = { name = "Enchanted Storm Cleaver", rank = 5 }, bonus = { money = 8, carried = 1, xp = 34 } },
	{ name = "Seo Ye-rin", userId = 9002, rank = 4, kills = 8, dealt = 9120, taken = 840, money = 19, chests = 3, crystals = 1, weapons = 0, potions = 2, xp = 374, downs = 0, revives = 2, state = "in", thanks = true, bonus = { money = 8, carried = 1, xp = 34 } },
	{ name = "Seo-yun Han", userId = 9003, rank = 3, kills = 14, dealt = 18760, taken = 1420, money = 9, chests = 3, crystals = 2, weapons = 0, potions = 1, xp = 170, downs = 1, revives = 0, state = "in", best = { name = "Crystal Longsword", rank = 3 }, carried = 50, me = true },
	{ name = "Bae Tae-oh", userId = 9004, rank = 1, kills = 4, dealt = 2310, taken = 340, money = 1, chests = 2, crystals = 0, weapons = 0, potions = 0, xp = 85, downs = 0, revives = 0, state = "fled", carried = 25 },
}
-- the HUD a few frames on (the live client steps it; the rig doesn't)
local function stepHud(hud: any, frames: number)
	for _ = 1, frames do
		hud:step(1 / 60)
	end
end
-- the group view on the HUD: the tracker (carried, the fork), the team, the party list
-- (what a party's clear pays you, over the list of its Hunters: the tallest the results plate gets)
local GROUP_CLEAR = {
	grade = "A", parts = { time = 1, hits = 0.7, falls = 1 }, par = 700, seconds = 611, streak = 3, record = true, bonus = { grade = 5, streak = 2, together = 27 },
	evening = { n = 3, of = 3, pay = true },
	haul = { money = 9, crystals = 2, items = { "w_crystal_longsword_1" }, xpFrom = 5200, xpTo = 5370, want = { level = 30, text = "one more potion" }, list = { { id = "w_crystal_longsword_1", kind = "weapon", name = "Crystal Longsword", rank = 3, n = 1 }, { id = "w_antler_axe_1", kind = "weapon", name = "Autumn's Shed Crown", rank = 3, n = 1 } } },
}
-- (the powers a Gate gave, for its results plate: five is the most an A-rank Gate gives)
local GATE_POWERS = { have = { { id = "orbs", level = 2 }, { id = "charge", level = 1 }, { id = "notyet", level = 1 }, { id = "pyre", level = 1 }, { id = "freeze", level = 1 } } }
local function groupDungeon(hud: any, over: any)
	local team = {}
	for _, t in GROUP_TEAM do
		local c = table.clone(t)
		if c.me and over.down then
			c.state, c.hp = "down", 0
		end
		table.insert(team, c)
	end
	local d: any = {
		id = 41,
		state = "fight",
		title = "The Guro Station Gate",
		rank = 4,
		kind = "raid",
		theme = "cave",
		room = { index = 2, count = 4, kind = "halls", name = "The second hall", left = 5, total = 9 },
		objective = "Clear the room",
		potions = 2,
		carried = { gap = 1, share = 50, own = 3, by = "Han Jae-won" },
		team = team,
		fork = { split = true, mine = true, otherLeft = 4 },
	}
	for k, v in over do
		d[k] = v
	end
	local party = {}
	for _, t in team do
		if not t.me then
			table.insert(party, { name = t.name, class = t.class, rank = t.rank, hp = t.hp, maxHp = t.maxHp, down = t.state == "down" or nil, carried = t.carried })
		end
	end
	hud:setParty(party)
	hud:setDungeon(d)
end

-- THE LONG GAME (client/UI/ProgressionPanel.luau): a Fighter some way in (the panel's own demo
-- record, put on the server's profile so the real handlers answer: server/HunterLive/
-- Progress.luau), on its own layer, at a tab. With no live server, the panel's own stand-in.
-- THE FIGHT CINEMA (client/UI/FightCine.luau): a film played on the 3D stage, stopped at a
-- moment; the stage's parts and its camera go behind the GUI (h.world). The rig keeps the 3D
-- stage flat for the other states, so the film gets a ctx with the default settings.
local CINE_PARTY = {
	{ name = "Han Jae-won", class = "tanker", appearance = { person = { person = "cine:han", class = "tanker", rank = 4 }, age = 31, form = "human" } },
	{ name = "Seo Ye-rin", class = "healer", appearance = { person = { person = "cine:seo", class = "healer", rank = 3 }, age = 26, form = "human" } },
	{ name = "Bae Tae-oh", class = "mage", appearance = { person = { person = "cine:bae", class = "mage", rank = 3 }, age = 23, form = "human" } },
}
local CINE_BOSS = { id = "orc_warlord", name = "Orc Warlord", title = "Boss of a C-rank Gate", phases = 2, enemy = { id = "gate_c", name = "Orc Warlord", kind = "creature" } }
local CINE_FOE = { id = "gate_c", name = "Orc Raider", kind = "creature", eye = { 255, 120, 90 } }
function States.cineOff(h)
	local FightCine = h.ui("FightCine")
	if FightCine.current then
		FightCine.current.skipped = true
		pcall(h.waitFor, function()
			return FightCine.current == nil
		end, 5, "the film never ended")
	end
	h.world = nil
end
local function cine(h, kind: string, at: number, start: (any, any, any) -> ())
	States.cineOff(h)
	h.closeSheets()
	h.clearPending()
	local FightCine = h.ui("FightCine")
	FightCine.offline = true
	local settings = {}
	local meta = setmetatable({ settings = settings }, { __index = h.state.meta or {} })
	local st = setmetatable({ meta = meta }, { __index = h.state })
	local ctx = setmetatable({ state = st }, { __index = h.ctx })
	h.vtask.spawn(function()
		start(FightCine, ctx, h.ctx.cinemaLayer)
	end)
	h.waitFor(function()
		local f = FightCine.current
		return f ~= nil and f.kind == kind and f.t >= at
	end, 40, "the " .. kind .. " film never got to " .. at .. " s")
	local f = FightCine.current
	h.world = { root = h.realOf[f.folder] or f.folder, camera = f.cam, fov = f.fov or 40, clock = 0.4, ambient = { 104, 108, 132 } }
end

local function progress(h, tab: string, input: string?, keepHint: boolean?, level: number?, class: string?, sub: any?)
	States.progressOff(h)
	-- (the sky's first-look hint shows once a player: progress-hint keeps it, the rest close it)
	if keepHint then
		pcall(function()
			game:GetService("Players").LocalPlayer:SetAttribute("SkyHintDone", false)
		end)
	end
	h.closeSheets()
	local Panel = h.ui("ProgressionPanel")
	local call = nil
	local ok = pcall(function()
		local session = h.session()
		local record = Panel.demoRecord(level or 24, class or "fighter", sub)
		session.profile.Data.hlProg = record
		local res = h.call("hwProg")
		assert(res and res.ok and res.prog and res.prog.level >= 20, "the server didn't read the record")
		-- (a life with no class yet, or another one, has other trees: the sky asked for then comes from the demo)
		assert(res.prog.classKey == (class or "fighter"), "this life's class is another one")
		call = function(action, payload)
			return h.call(action, payload)
		end
	end)
	if not ok then
		-- (the sky from the demo; what else the panel asks, the stats, still comes from the server)
		local demo = Panel.demoCall(level or 24, class or "fighter", sub)
		call = function(action, payload)
			return if string.sub(action, 1, 6) == "hwProg" then demo(action, payload) else h.call(action, payload)
		end
	end
	local dev = h.device
	local layer = overlay(h)
	-- (as the city has it: under the tabs it shares with Class and Moves)
	local function noop() end
	h.ui("PageTabs").new(layer, { name = "ClassPages", tabs = { { id = "class", title = "Class", name = "LadderPanel", open = noop, close = noop }, { id = "tree", title = "Skill tree", name = "ProgressionPanel", open = noop, close = noop }, { id = "moves", title = "Moves", name = "Loadout", open = noop, close = noop } } })
	Panel.open(layer, { call = call, input = input or (if dev.touch then "touch" else "keys"), tab = tab })
	h.wait(0.4)
	h.assert(h.has("ProgressionPanel"), "the panel didn't open")
	if not keepHint and h.find("HintOk") then
		h.press("HintOk")
		h.wait(0.2)
	end
end
-- MOUNTS (client/UI/StableUI), with a Level 34 Ranger who has its own wolf, a bought stag and some money
function States.stable(h, tab: string)
	States.progressOff(h)
	h.closeSheets()
	local layer = overlay(h)
	local Rides = h.require(h.sharedRoot.Hunter.Rides)
	local flags = { beast_stag = true }
	local view: any = { level = 34, class = "ranger", mage = false, walking = true, money = 420, purse = "420 million won", on = "wolf", beasts = {}, rides = {} }
	local mine = Rides.mine("ranger", 34, 0, flags)
	for _, b in Rides.STABLE do
		local g = Rides.going(b.id, 34, 0)
		table.insert(view.beasts, { id = b.id, kind = "beast", name = b.name, line = b.line, design = g.design, speed = g.speed, leap = g.leap, great = b.great == true, price = b.price, cost = h.require(h.sharedRoot.Engine.Money).say(b.price, "million won"), short = h.require(h.sharedRoot.Engine.Money).short(b.price),
			mine = mine[b.id] ~= nil, free = mine[b.id] == "class", why = if mine[b.id] then nil else Rides.whyNot(b.id, "ranger", 34, 0, flags), on = b.id == "wolf", afford = b.price <= 420, gift = if b.id == "moonwolf" then Rides.GREAT else nil })
	end
	local Gear = h.require(h.sharedRoot.Games.BitLeveling.Gear)
	for _, d in Gear.gear or Gear.list or Gear do
		if type(d) == "table" and d.slot == "ride" and Rides.MODELS[d.id] then
			table.insert(view.rides, { id = d.id, kind = "ride", name = d.name, design = Rides.MODELS[d.id], speed = d.citySpeed or 1, price = d.price, cost = h.require(h.sharedRoot.Engine.Money).say(d.price, "million won"), short = h.require(h.sharedRoot.Engine.Money).short(d.price), mine = d.id == "gw_ride_bike", afford = d.price <= 420 })
		end
	end
	table.sort(view.rides, function(a, b)
		return a.price < b.price
	end)
	local UI = h.ui("StableUI")
	h.vtask.spawn(function()
		UI.open({ gui = layer, tab = tab, toast = function() end, call = function()
			return { ok = true, stable = view }
		end })
	end)
	h.wait(1.2)
	h.assert(h.has("Mount_" .. (if tab == "rides" then "gw_ride_bike" else "wolf")), "the mounts aren't there")
end
-- THE BARROW (client/UI/Barrow): a Gravecaller's kept ones
function States.barrow(h, how: string)
	States.progressOff(h)
	h.closeSheets()
	local layer = overlay(h)
	local list = {
		{ id = 1, kind = "grave_knight", was = "Grave Knight", name = "Sir Orren of the Third Hall", rank = 4, great = 1, kills = 31, grade = 1, up = true, mp = 1.5 },
		{ id = 2, kind = "stone_giant", was = "Stone Giant", name = "Old Cairn", rank = 5, great = 2, kills = 92, grade = 2, mp = 2.1 },
		{ id = 3, kind = "ant_royal_guard", was = "Royal Guard Ant", name = "Royal Guard Ant", rank = 5, kills = 4, grade = 0, rests = 12, mp = 0.8 },
		{ id = 4, kind = "high_orc", was = "High Orc", name = "High Orc", rank = 4, elite = true, kills = 0, grade = 0, up = true, mp = 1 },
		{ id = 5, kind = "harpy", was = "Harpy", name = "Harpy", rank = 3, kills = 260, grade = 3, up = true, mp = 0.7 },
		{ id = 6, kind = "ashen_lycan", was = "Ashen Lycan", name = "Ashen Lycan", rank = 4, kills = 11, grade = 0, mp = 0.8 },
		{ id = 7, kind = "treant", was = "Treant", name = "Treant", rank = 5, kills = 2, grade = 0, mp = 0.9 },
	}
	local view: any = { list = list, line = { 1, 4, 5, 3 }, places = 4, mostPlaces = 6, greats = 2, rank = 4, slots = 16, most = 24, n = 4, cap = 6, out = true, mp = 4.1, now = {} }
	if how == "six" or how == "great" then
		-- (S-rank: six of them, three great ones; an eighth, a boss too, waits)
		list[6].great, list[6].name, list[6].up = 1, "The Gray Howl", true
		for _, i in { 2, 4, 5 } do
			list[i].up = true
		end
		table.insert(list, { id = 8, kind = "hollow_king", was = "Hollow King", name = "Old Marrow", rank = 6, great = 2, kills = 0, grade = 0, mp = 3.1 })
		view.line, view.places, view.greats, view.rank, view.mp = { 2, 1, 6, 4, 5, 3 }, 6, 3, 6, 6.9
	elseif how == "now" then
		view.line, view.out, view.mp = { 1, 4 }, false, 0
		view.now = { { raised = 91, kind = "lizardman", was = "Lizardman", name = "Lizardman", rank = 4, kills = 0, up = true, mp = 0.8 }, { raised = 92, kind = "gargoyle", was = "Gargoyle", name = "Gargoyle", rank = 5, kills = 0, up = true, elite = true, mp = 1.1 } }
	elseif how == "empty" then
		view.list, view.line, view.out, view.mp = {}, {}, false, 0
	end
	h.vtask.spawn(function()
		h.ui("Barrow").open({ gui = layer, toast = function() end, key = function(what)
			return if h.device.touch then nil elseif what == "call" then "1" else "Y"
		end, call = function()
			return { ok = true, graves = view }
		end })
	end)
	h.wait(1.2)
	if how == "empty" then
		h.assert(h.has("How"), "the empty page says nothing")
		return
	end
	h.assert(h.has("Raised_1") and h.has("Place6") and (h.has("CallThem") or h.has("SendBack")) and h.has("Fill"), "the lineup or the monsters aren't there")
	if how == "great" then
		h.press(h.find("Raised_8"):FindFirstChild("Go", true))
		h.wait(0.3)
		h.assert(h.findText("Only 3 guardians or bosses fit") ~= nil, "nobody says why a fourth boss doesn't fit")
	end
	if how == "swap" then
		h.press(h.find("Raised_6"):FindFirstChild("Go", true))
		h.wait(0.3)
		h.assert(h.has("Swap"), "nobody asks who makes way")
	end
end
function States.barrowOff(h)
	pcall(function()
		h.ui("Barrow").close()
	end)
	States.progressOff(h)
end
function States.stableOff(h)
	pcall(function()
		h.ui("StableUI").close()
	end)
	States.progressOff(h)
end
function States.progressOff(h)
	pcall(function()
		h.ui("ProgressionPanel").close()
	end)
	local real = h.realPlayerGui:FindFirstChild("UiShotOverlay")
	if real then
		real:Destroy()
	end
end

-- (builds) BUILDS AND WEARABLES (Hunter/Builds, Hunter/Wearables): a B-rank Berserker with a
-- build, three pieces of the Ironbound set on and a piece cut for the Berserker, more in the
-- wardrobe, and the money for the Jeweller
local function buildLife(h)
	local S = h.S
	local sim = S.sim
	h.closeSheets()
	h.closeEvent()
	h.clearPending()
	-- (a boss fight left open by an earlier state is put away: battle = false closes its view)
	do
		local l0 = h.serverLife()
		if l0 then
			l0.battle, l0.battleWith, l0.battleDone, l0.run = nil, nil, nil, nil
		end
		local res = S.lifeResponse(h.session(), sim.newReport())
		res.battle = false
		res.applyAll = true
		for p in S.sessions do
			S.pushTo(p, res)
		end
		h.wait(0.3)
		pcall(function()
			for _, name in { "BattleView", "FightView" } do
				local bv = h.find(name)
				if bv then
					bv.Visible = false
				end
			end
		end)
	end
	hunterLife(h, "hunter_b", "fighter")
	local W = S.Content.wearables
	local life = h.serverLife()
	local B = W.Builds
	if life.build and life.build.arch then
		pcall(function()
			sim:removeTrait(life, B.traitId(life.build.arch))
		end)
	end
	life.build = { v = 1, p = "strength", s = "vitality", w = "luck", arch = "berserker", aw = true, how = "class", born = { p = "vitality", s = "strength", w = "intelligence" } }
	sim:addTrait(life, B.traitId("berserker"))
	life.money = 6000
	life.gear = life.gear or {}
	for slot in life.gear do
		if slot ~= "weapon" and W.Wearables.SLOT_KIND[slot] then
			life.gear[slot] = nil
		end
	end
	local worn = {
		wrists = "wr_ironbound_vambraces",
		hands = "wr_ironbound_gauntlets",
		waist = "wr_ironbound_war_belt",
		neck = "wr_redfang_choker",
		ring = "wr_recruit_s_steel_band",
		ear = "wr_starlit_earring",
		back = "wr_frostbound_mantle",
	}
	life.gear.weapon = "w_ogre_greatsword_3+keen5+leech4"
	life.gear.armor = life.gear.armor or "gw_plate"
	life.stash = { "w_frostbite_saber_3", "w_starfall_edge_3_s+infuse_void5+keen5" }
	for slot, id in worn do
		if W.find(id) then
			life.gear[slot] = id
		end
	end
	life.wardrobe = {}
	for _, id in { "jr_guild_pin", "wr_copper_head", "wr_recruit_s_wristband", "wr_starlit_circlet", "wr_bastion_oath_gorget", "wr_orcbone_ring", "wr_ironbound_brow_guard", "wr_icebear_back" } do
		if W.find(id) then
			table.insert(life.wardrobe, id)
		end
	end
	h.pushLife()
	h.wait(0.3)
end

-- the title with a life of its own behind it (UI/TitleMenu, as App opens it): who, and the page open
local TITLE_WHO = {
	life = { first = "Han", last = "Seo-jin", age = 27, preset = "fighter_c", rank = 3, class = "fighter", weapon = "w_crystal_longsword_3", city = "Seoul", hard = "Medium", goal = "Clear a B-rank Gate" },
	monarch = { first = "Yun", last = "Ara", age = 34, preset = "vesper", rank = 6, class = "assassin", weapon = "w_shadowglass_5", city = "Tokyo", hard = "Hard", goal = "The Crown Gate, this week", up = "Monarch of Knives" },
}
local function titleOf(h, who: string?, page: string?, more: any?)
	States.titleOff(h)
	h.closeSheets()
	pcall(function()
		h.ui("FriendsPlay").trip(false) -- (the cover of a trip an earlier state began)
	end)
	local layer = overlay(h)
	local Looks = h.require(h.sharedRoot.Hunter.Looks)
	local OneLook = h.require(h.sharedRoot.Hunter.OneLook)
	local lives = {}
	for id, w in TITLE_WHO do
		lives[id] = { first = w.first, last = w.last, age = w.age, alive = true, difficulty = { id = "normal", name = w.hard }, district = { name = w.city }, nextGoal = { text = w.goal },
			appearance = { r6 = Looks.applyPreset(Looks.DEFAULT, w.preset), rank = w.rank, class = w.class, upName = w.up, monarch = w.up and true or nil, gear = { weapon = w.weapon } } }
	end
	local life = who and lives[who]
	local function noop() end
	local on: any = { slots = function()
		local rows, out = { "Han Seo-jin, 27", "Yun Ara, 34", "Empty" }, {}
		if life then
			for i, id in { "life", "monarch" } do
				local l = lives[id]
				out[tostring(i)] = { name = l.first .. " " .. l.last, age = l.age, alive = true, rank = if id == "life" then "C" else "S", ap = l.appearance }
			end
		else
			rows = { "Empty", "Empty", "Empty" }
		end
		return { ok = true, rows = rows, active = if who == "monarch" then 2 else 1, limit = 3, passId = 1, ids = {}, lives = out }
	end }
	for _, k in { "continue", "newLife", "together", "character", "walk", "settings", "endings", "legacy", "replay", "talentSpin", "surnameSpin", "friends" } do
		on[k] = noop
	end
	local ok, list = pcall(function()
		return h.state.info.difficulties.list
	end)
	local t = h.ui("TitleMenu").show(layer, { OneLook = OneLook, look = life and life.appearance.r6, ap = life and life.appearance, direct = page ~= nil, hasLife = life ~= nil, life = life,
		lifeLine = if life then string.format("%s %s, %d", life.first, life.last, life.age) else nil, difficulties = ok and list or {}, difficulty = "normal", modes = { { id = "life" } }, on = on, back = more and more.back, over = more and more.over })
	States.titleShown = t
	h.wait(0.8)
	if page then
		t.page(page)
		h.wait(0.6)
	end
	h.assert(h.has("Menu"), "no menu")
	return t
end
function States.titleOff(_h)
	local t = States.titleShown
	States.titleShown = nil
	if t then
		t.destroy()
	end
end

local STATES = {
	{
		name = "title",
		note = "The title: the Gate behind six Hunters, BITLEVELING, PLAY.",
		pack = "BitLeveling",
		run = function(h)
			h.startApp()
			h.wait(2.5)
			h.assert(h.has("BitLevelingTitle"), "no title screen")
		end,
	},
	{
		name = "loading",
		note = "The loading screen at the very start (client/UI/LoadingScreen; shown here over the title, which it covers whole): one Gate on a night street, BITLEVELING, the bar, a tip.",
		pack = "BitLeveling",
		settle = 0,
		run = function(h)
			local LS = h.ui("LoadingScreen")
			local ls = LS.show(h.gui, { narrow = h.device.name == "phone" })
			States.loadingScreen = ls
			ls.set(0.62, "Dressing the Hunters")
			ls.offerStart(function() end)
			h.wait(1.6)
			h.assert(h.has("BitLevelingLoading") and h.has("Fill") and h.has("StartNow"), "no loading screen")
		end,
		after = function(h)
			local ls = States.loadingScreen
			States.loadingScreen = nil
			if ls then
				ls.destroy()
			end
		end,
	},
	{
		name = "menu",
		note = "The title is the menu: one lit button, the rest quiet (UI/TitleMenu). The place behind it is drawn by tools/front/title.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.has("Menu"), "no menu")
		end,
	},
	{
		name = "intro",
		note = "(other packs) the kit's join cinematic and mode select.",
		pack = "other",
		run = function(h)
			h.startApp()
			h.wait(4)
		end,
	},
	{
		name = "creator",
		note = "The life creator: your look, the name, your talent, BE BORN.",
		run = function(h)
			if States.pack == "BitLeveling" then
				h.assert(h.press("Play") or h.press("Tile_NEWLIFE"), "no PLAY or NEW LIFE on the menu")
				h.wait(0.5)
				-- (the owner's menu: CREATE MY CHARACTER on the new life page; BEGIN before it)
				h.assert(h.pressText("CREATE MY CHARACTER") or h.pressText("BEGIN"), "no CREATE MY CHARACTER on the new life page")
			else
				local modes = h.state.info.modes or {}
				h.actions.showQuickStart(modes[1] and modes[1].id)
			end
			h.wait(1.2)
			h.assert(h.has("QuickStart"), "the creator didn't open")
			if h.has("FirstName") then
				local box = h.find("FirstName")
				box.Text = "Seo-yun"
				h.fire(box, "FocusLost", true)
			end
			h.quiet()
		end,
	},
	{
		name = "creator-where",
		note = "The creator's WHERE step (BitLeveling): a country (Japan picked), then a city, each with its Gates, its news and its guilds.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_where"), "no WHERE step")
			h.wait(0.4)
			h.assert(h.press("Country_japan"), "no Japan card")
			h.wait(0.4)
			h.assert(h.press("City_osaka"), "no Osaka card after picking Japan")
			h.wait(0.6)
			h.assert(h.has("City_tokyo") and not h.has("City_busan"), "the cities aren't Japan's after picking Japan")
			-- (a phone: the list slides down to the cities after a country tap; the rig can't
			-- place items in a list, so the picture scrolls there itself)
			if h.device.touch then
				local opts = h.find("Options")
				if opts then
					opts.CanvasPosition = Vector2.new(0, 290)
				end
				h.wait(0.3)
			end
			h.quiet()
		end,
	},
	{
		name = "creator-when",
		note = "The creator's WHEN tab: the era you're born into (born under the Gates is picked).",
		run = function(h)
			if not h.press("Tab_when") then
				return
			end
			h.wait(0.4)
			h.press("Era_under")
			h.wait(0.6)
			h.quiet()
		end,
	},
	{
		name = "creator-class",
		note = "The creator's class and talent tab: leanings toward the six classes, the talent card.",
		run = function(h)
			-- (BitLeveling's class and talent tab is the kit's Sins tab; a pack without one skips it)
			local pressed = h.press("Tab_sins")
			h.assert(pressed or States.pack ~= "BitLeveling", "no Sins / class tab")
			h.wait(0.6)
			h.quiet()
		end,
	},
	{
		name = "creator-class-picked",
		note = "A class picked: what it lives by, its first moves, the Monarchs it can become.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Sin_mage"), "no Mage card")
			h.wait(0.6)
			h.assert(h.has("ClassGlance") and h.has("Crowns"), "the picked class doesn't say what it is")
			h.quiet()
		end,
		after = function(h)
			h.press("Sin_mage")
			h.wait(0.3)
		end,
	},
	{
		name = "creator-clothes",
		note = "The creator's clothes step: a top, bottoms and shoes, each with its color row (BitLeveling).",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_clothes"), "no Clothes tab")
			h.wait(0.6)
			namedPictures(h)
			h.quiet()
		end,
	},
	{
		name = "creator-locked",
		note = "BE BORN before the spins (BitLeveling): back home to Seoul, BE BORN is locked and says what's left; pressing it opens FAMILY with a warning.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_where"), "no WHERE step")
			h.wait(0.3)
			h.press("Country_korea")
			h.wait(0.3)
			h.press("City_seoul_gangnam")
			h.wait(0.3)
			local born = h.find("BeBorn")
			-- (the owner's creator: BE BORN reads "1 / Family" with "Pick a surname" under it, and
			-- a press opens the FAMILY step; it used to be locked with "Spin your family name")
			h.assert(born ~= nil, "no BE BORN")
			h.assert(h.findText("Pick a surname") ~= nil or h.findText("Spin your family name") ~= nil, "BE BORN doesn't say to get the family name first")
			h.press("BeBorn")
			h.wait(0.6)
			-- (the owner's creator asks for the subclass before anything else is missing)
			h.assert(h.has("FamilySlot") or h.has("Subclass_Vanguard"), "BE BORN didn't open the step that's missing (FAMILY, or the subclass)")
			h.quiet()
		end,
	},
	{
		name = "creator-family",
		note = "The creator's FAMILY step (BitLeveling): the slot spins through Korea's names and lands on one, in its tier's color.",
		pack = "BitLeveling",
		run = function(h)
			if not h.has("FamilySpin") then
				h.press("Tab_family")
				h.wait(0.4)
			end
			h.assert(h.press("FamilySpin"), "no family SPIN")
			h.wait(3.2)
			h.assert(h.has("FamilyResult"), "the family spin didn't land")
			h.quiet()
		end,
	},
	{
		name = "creator-talent-ready",
		note = "The creator's TALENT step before its spin (BitLeveling): the slot waits on ?, and BE BORN says to spin the talent.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_talent"), "no TALENT step")
			h.wait(0.4)
			h.assert(h.has("TalentSlot") and h.has("TalentSpin"), "the TALENT step has no slot or SPIN button")
			h.assert(h.findText("Roll your talent") ~= nil or h.findText("Spin your talent") ~= nil, "BE BORN doesn't say to spin the talent")
			h.quiet()
		end,
	},
	{
		name = "creator-talent",
		note = "The creator's TALENT step (BitLeveling): the spin lands on the talent this life was dealt, then its card and rerolls; BE BORN opens.",
		pack = "BitLeveling",
		run = function(h)
			if not h.has("TalentSpin") then
				h.assert(h.press("Tab_talent"), "no TALENT step")
				h.wait(0.4)
			end
			h.assert(h.press("TalentSpin"), "no talent SPIN")
			h.wait(4.5)
			h.assert(h.state.talent and h.state.talent.spun == true, "the talent wasn't spun")
			local born = h.find("BeBorn")
			h.assert(born ~= nil and h.realOf[born]:GetAttribute("Locked") ~= true, "BE BORN is still locked after both spins")
			h.quiet()
		end,
	},
	{
		name = "birth",
		note = "Born: the reveal (family, city, talent, the name).",
		settle = 0,
		run = function(h)
			-- (BitLeveling: both spins come first; a run that skipped their states does them here)
			States.spins(h)
			h.assert(h.press("BeBorn"), "no BE BORN")
			-- (the owner's creator asks for a subclass first: BE BORN opens the class step with
			-- the three paths under the class; pick one and press it again)
			h.wait(0.5)
			if not h.has("BirthReveal") and not h.has("Cutscene") and h.has("Subclass_Vanguard") then
				h.press("Subclass_Vanguard")
				h.wait(0.3)
				h.assert(h.press("BeBorn"), "no BE BORN after the subclass")
			end
			for _ = 1, 12 do
				if not h.has("Cutscene") then
					break
				end
				h.press("Cutscene")
				h.wait(0.4)
			end
			h.waitFor(function()
				return h.has("BirthReveal")
			end, 12, "the birth reveal didn't start")
			h.wait(5.5)
		end,
	},
	{
		name = "opening",
		note = "Right after the birth: the opening card (the day the Gates opened, the family's tie to it, the life's mystery) over the NEXT GOAL strip.",
		run = function(h)
			h.waitFor(function()
				return h.state.life ~= nil and h.state.life.alive
			end, 30, "no life after the birth")
			if States.pack == "BitLeveling" then
				h.waitFor(function()
					return h.state.life.pending ~= nil and h.has("Choice")
				end, 30, "the opening card didn't open")
			end
			h.wait(0.8)
		end,
	},
	{
		name = "tutorial",
		note = "The first life's short tour: step 1, a callout sized to its words, pointing at what it names, SKIP and NEXT.",
		run = function(h)
			h.waitFor(function()
				return h.state.life ~= nil and h.state.life.alive
			end, 30, "no life after the birth")
			-- (the opening card comes first: the tour waits for a clear screen)
			h.clearPending()
			if h.ui("Theme").isHunter() then
				h.ctx.actions.startTutorial() -- (here it is asked for, in Settings)
			end
			h.waitFor(function()
				return h.has("TutorialCard")
			end, 30, "the tour didn't start")
			h.wait(0.8)
			h.assert(not h.has("Alert"), "a notice lies over the tour")
		end,
	},
	{
		name = "tutorial-step",
		note = "The tour, a step on: the callout moves to the next thing it names.",
		run = function(h)
			if h.has("NextStep") then
				h.press("NextStep")
			end
			h.wait(0.8)
		end,
	},
	{
		name = "daily",
		note = "The daily reward: the week's seven days, today's lit, one button.",
		run = function(h)
			h.waitFor(function()
				return h.state.life ~= nil and h.state.life.alive
			end, 30, "no life after the birth")
			h.clearPending()
			local gui = h.realPlayerGui:FindFirstChild("LifeSimModal")
			if h.has("SkipTutorial") then
				h.press("SkipTutorial")
				h.wait(0.4)
			end
			h.closeSheets()
			h.dailyClose = h.ui("Celebrate").daily(h.ctx, h.wrap(gui:FindFirstChildWhichIsA("Frame")), { streak = 3, day = 3, glow = 2, rewards = { 1, 1, 2, 1, 2, 2, 4 }, rolls = 1, lunacy = 10, prizeDay = 7 })
			h.wait(0.6)
			h.assert(h.has("Daily"), "no daily reward")
		end,
		after = function(h)
			if h.dailyClose then
				h.dailyClose()
				h.wait(0.4)
			end
		end,
	},
	-- A BRAND-NEW LIFE'S WINDOWS: each says what goes there and has the button for the first one
	{
		name = "new-jobs",
		note = "Your life, the jobs of a brand-new life.",
		pack = "BitLeveling",
		run = function(h)
			States.newLife(h, "openLife", "Tab_Career")
		end,
	},
	{
		name = "new-gear",
		note = "The bag of a brand-new life.",
		pack = "BitLeveling",
		run = function(h)
			States.newLife(h, "openGear", "Tab_bag")
		end,
	},
	{
		name = "new-friends",
		note = "Players and friends, a brand-new life.",
		pack = "BitLeveling",
		run = function(h)
			States.newLife(h, "openCrew")
		end,
	},
	{
		name = "new-party",
		note = "The party of a brand-new life: nobody yet.",
		pack = "BitLeveling",
		run = function(h)
			States.newLife(h, "openParty")
		end,
	},
	{
		name = "new-homes",
		note = "My places, nothing owned.",
		pack = "BitLeveling",
		run = function(h)
			States.newLife(h, "openPlaces")
		end,
	},
	{
		name = "new-guild",
		note = "Guilds, not in one.",
		pack = "BitLeveling",
		run = function(h)
			States.newLife(h, "openGuild")
		end,
	},
	{
		name = "new-news",
		note = "Hunter news in the very first year.",
		pack = "BitLeveling",
		run = function(h)
			States.newLife(h, "openNews")
		end,
	},
	{
		name = "new-auction",
		note = "The Auction House with nothing to sell.",
		pack = "BitLeveling",
		run = function(h)
			States.newLife(h, "openAuctionHouse", "Tab_sell")
		end,
	},
	{
		name = "hud",
		note = "A life some years in: the life column, the log, the stats, the dock.",
		run = function(h)
			h.waitFor(function()
				return h.state.life ~= nil and h.state.life.alive
			end, 30, "no life after the birth")
			h.wait(2)
			if h.has("SkipTutorial") then
				h.press("SkipTutorial")
				h.wait(0.4)
			end
			h.clearPending()
			-- (a window the step before left open goes first, by the game's own BACK)
			local L = h.ui("Layers")
			for _ = 1, 4 do
				if L.top() and not L.back() then
					break
				end
				h.wait(0.3)
			end
			-- (born under the Gates: nine years in is the story's own years, with news in them)
			h.liveYears(if States.pack == "BitLeveling" then 9 else 12)
			h.closeSheets()
			h.quiet()
		end,
	},
	{
		name = "kid-card",
		note = "A childhood card, with SKIP TO 12 under its choices.",
		pack = "BitLeveling",
		run = function(h)
			h.clearPending()
			h.admin({ op = "event", id = "lf_bully" })
			h.wait(0.8)
			h.quiet()
			assert(h.has("SkipTo12"), "no SKIP TO 12 on the card")
		end,
	},
	{
		name = "kid-skip",
		note = "SKIP TO 12 pressed on a card: the question, over the card.",
		pack = "BitLeveling",
		after = function(h)
			h.press("PromptButton1") -- (NOT NOW)
			h.wait(0.4)
		end,
		run = function(h)
			if not h.has("SkipTo12") then -- (asked for on its own)
				h.clearPending()
				h.admin({ op = "event", id = "lf_bully" })
				h.wait(0.8)
			end
			h.press("SkipTo12")
			h.wait(0.6)
			h.quiet()
			h.assert(h.findText("You go straight to Rank Day.") ~= nil, "SKIP TO 12 asks nothing")
		end,
	},
	{
		name = "kid-more",
		note = "MORE for a child: Skip to 12 among the rest.",
		pack = "BitLeveling",
		after = function(h)
			h.closeSheets()
		end,
		run = function(h)
			h.clearPending()
			h.closeSheets()
			h.actions.openMorePanel()
			h.wait(0.6)
			h.quiet()
			h.assert(h.findText("Skip to 12") ~= nil, "no Skip to 12 in MORE")
		end,
	},
	{
		name = "kid-day",
		note = "The day after SKIP TO 12: Rank Day's card, with somebody at the back of the hall who knows you, and what happened on the way.",
		pack = "BitLeveling",
		run = function(h)
			if h.S == nil then -- (asked for alone: --only)
				h.startApp()
			end
			h.waitFor(function()
				return h.S ~= nil
			end, 60, "no server yet")
			-- (a life of its own for the picture: this one goes on being a child)
			local sim = h.S.sim
			local life = sim:newLife({ seed = 72011, birthEra = "under" })
			sim:advance(life, sim.newReport())
			local report = sim:skipChildhood(life)
			h.assert(report and life.pending and string.find(life.pending, "aw_rankday_", 1, true), "no Rank Day")
			local card = sim:view(life).pending
			h.assert(card.guests and card.guests.friend and card.guests.hunter, "nobody in the hall")
			h.assert(string.find(card.text, "day of the siren", 1, true), "nobody knows you")
			h.ui("RankDay").build(overlay(h), { id = life.pending }, { beat = "reveal" })
			h.wait(0.3)
			for _, e in report.entries do
				print("  kid-day: " .. tostring(e.text))
			end
		end,
		after = function(h)
			local o = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if o then
				o:Destroy()
			end
		end,
	},
	{
		name = "event",
		note = "An everyday card from a life (a choice, a check, a fight).",
		run = function(h)
			h.clearPending()
			local ok = pcall(h.admin, { op = "event", id = if States.pack == "BitLeveling" then "lf_bully" else "life_school_fight" })
			if not ok then
				h.liveYears(1)
			end
			h.wait(0.8)
			h.quiet()
		end,
	},
	{
		name = "event-long",
		note = "A card with a long scene: its opening sentence, MORE for the rest, the choices in sight.",
		pack = "BitLeveling",
		run = function(h)
			h.clearPending()
			local ok = pcall(h.admin, { op = "event", id = "tq_ex_japan" })
			if not ok then
				h.liveYears(1)
			end
			h.wait(0.8)
			h.quiet()
		end,
	},
	{
		name = "card-story",
		note = "A card that matters (UI/SpecialCard): a beat of the main story. A roof with a crest and one word, a second line round the card, a light that goes round on it.",
		pack = "BitLeveling",
		after = States.specialOff,
		run = function(h)
			States.special(h, "story")
		end,
	},
	{
		name = "card-turn",
		note = "The same for a TURNING POINT: a choice that stays made.",
		pack = "BitLeveling",
		after = States.specialOff,
		run = function(h)
			States.special(h, "turn")
		end,
	},
	{
		name = "card-family",
		note = "The same for FAMILY: a day your family will talk of.",
		pack = "BitLeveling",
		after = States.specialOff,
		run = function(h)
			States.special(h, "family")
		end,
	},
	{
		name = "card-loss",
		note = "The same for a FAREWELL: pale and quiet.",
		pack = "BitLeveling",
		after = States.specialOff,
		run = function(h)
			States.special(h, "loss")
		end,
	},
	{
		name = "card-wonder",
		note = "The same for ONCE IN A LIFE: rare and good.",
		pack = "BitLeveling",
		after = States.specialOff,
		run = function(h)
			States.special(h, "wonder")
		end,
	},
	{
		name = "card-crown",
		note = "The same for THE CROWN, on a Monarch's card.",
		pack = "BitLeveling",
		after = States.specialOff,
		run = function(h)
			States.special(h, "crown")
		end,
	},
	{
		name = "card-rank",
		note = "The same for YOUR RANK, on an awakening: the rank's own badge is the crest.",
		pack = "BitLeveling",
		after = States.specialOff,
		run = function(h)
			States.special(h, "rank")
		end,
	},
	{
		name = "play-clock",
		note = "A card you play (UI/PlayedCard), QUICK: a decision against a clock. It waits while you read, then the bar runs out; doing nothing is an answer too.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_exam_1", 16)
		end,
	},
	{
		name = "play-clock-late",
		note = "The same with three seconds left: the bar and the number go red.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_exam_1", 16)
			h.waitFor(function()
				local c = h.find("Clock")
				return c ~= nil and c:GetAttribute("Left") == 3
			end, 40, "the clock never got to three")
			h.wait(0.3)
		end,
	},
	{
		name = "play-talk",
		note = "A card you play, TALK: somebody's face, what they say, and what you can say back.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_exam_2", 16)
		end,
	},
	{
		name = "play-street",
		note = "A story that starts in the walked city: you walked up to a man on a bench, and his card comes up right there, over the walk.",
		pack = "BitLeveling",
		after = States.streetOff,
		run = function(h)
			States.street(h, "tl_shoes_1", 26)
			h.wait(1.6)
		end,
	},
	{
		name = "play-street-mark",
		note = "The mark over somebody in the walked city who has a story for you (client/StreetMark), over their words: as big as it is on the screen, near and far.",
		pack = "BitLeveling",
		after = States.streetOff,
		run = function(h)
			if not h.ctx then
				h.startApp()
			end
			States.inCity(h)
			local Mark = h.require(h.clientRoot.StreetMark)
			local roblox = h.roblox
			local gui = States.overlay(h)
			for i, at in { { 0.34, 0.33, "What size are you?" }, { 0.66, 0.3, "It's ringing again!" } } do
				local body = h.wrap(roblox.Instance.new("Model"))
				local head = h.wrap(roblox.Instance.new("Part"))
				head.Name, head.Parent = "Head", body
				body:SetAttribute("StoryFor", h.service("Players").LocalPlayer.UserId)
				local mark = Mark.dress(body)
				h.assert(mark, "no mark over them")
				-- (a picture of the screen has no billboards: its parts, at the size they have there)
				local box = h.wrap(roblox.Instance.new("Frame"))
				box.BackgroundTransparency = 1
				box.Size = mark.Size
				box.Position = roblox.UDim2.new(at[1], -28, at[2], -62)
				box.Name, box.Parent = "Mark" .. i, gui
				for _, part in mark:GetChildren() do
					part.Parent = box
				end
			end
			h.wait(0.7)
		end,
	},
	{
		name = "play-street-2",
		note = "The same story answered: what came of it is said in the city's own window, and you walk on.",
		pack = "BitLeveling",
		after = States.streetOff,
		run = function(h)
			States.street(h, "tl_open_1", 34)
			States.spot(h, "stairs")
			States.spot(h, "table")
			h.assert(h.choice("'Two cups, Mrs. Gil."), "no answer to press")
			h.settle()
			h.wait(0.8)
			h.assert(h.street.told and h.ui("TalkBox").isOpen(), "nobody said what came of it")
		end,
	},
	{
		name = "play-talk-2",
		note = "The same talk one answer on: another face, what you said, and that he'll remember it. The scene's words make room.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_exam_2", 16, { "It's mine, sir." })
			h.wait(1.6)
			h.quiet(20)
		end,
	},
	{
		name = "play-talk-old",
		note = "A talk with an old woman on the phone (Is It Raining?): four things said, her face changes.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_ring_1", 27, { "It is, a bit." })
			h.wait(1.6)
		end,
	},
	{
		name = "play-talk-turn",
		note = "A talk on a card that matters (TURNING POINT): the roof over it and the talk in it.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_exam_4", 26, nil, function(life)
				life.flags.tl_exam_fish = true
			end)
			h.wait(1.6)
		end,
	},
	{
		name = "play-look",
		note = "A card you play, LOOK AROUND (UI/PlayedLook): the picture is bigger and holds still, with a ring on each thing that can be looked at.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_lights_1", 6)
		end,
	},
	{
		name = "play-look-2",
		note = "The same with both looks used: what the last one said, a check on each, and the two choices they opened (FOUND).",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_lights_1", 6)
			States.spot(h, "The drawer")
			States.spot(h, "The wall")
			h.wait(1.6)
			h.quiet(20)
		end,
	},
	{
		name = "play-look-flat",
		note = "An older card that is played now (Games/BitLeveling/Played.luau): the first flat of your own, nothing looked at yet.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "fam_moving_out", 23)
		end,
	},
	{
		name = "play-talk-baby",
		note = "The same for a talk: your mother, and somebody new in the house.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "fam_new_sibling", 7)
		end,
	},
	{
		name = "play-look-bus",
		note = "A card you look round on the bus: THE LAST STOP's first (Events/Tale_Bus), its bell, its sign, two things looked at.",
		pack = "BitLeveling",
		run = function(h)
			States.play(h, "tl_bus_1", 6)
		end,
		after = States.playOff,
	},
	{
		name = "play-talk-bus",
		note = "Mrs. Cha, who drives the 14, across from you with her torch (Events/Tale_Bus).",
		pack = "BitLeveling",
		run = function(h)
			States.play(h, "tl_bus_2", 6)
		end,
		after = States.playOff,
	},
	{
		name = "play-beat",
		note = "A card you play, YOUR HANDS (UI/PlayedHands): knock on the beat. Before the first press.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_lights_2", 6)
		end,
	},
	{
		name = "play-beat-2",
		note = "The same while it runs: dots slide into the ring; one met, one missed.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_lights_2", 6)
			local b = h.find("HandsButton")
			States.touch(h, b, "InputBegan")
			States.touch(h, b, "InputEnded")
			h.wait(1.62)
			States.touch(h, b, "InputBegan")
			States.touch(h, b, "InputEnded")
			h.wait(1.3)
		end,
	},
	{
		name = "play-hold",
		note = "YOUR HANDS: keep the mark inside the band (hold to push, let go to rest). Before the first press.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_drill_2", 16)
			h.quiet(20)
		end,
	},
	{
		name = "play-hold-2",
		note = "The same while it runs, outside the band: it goes red.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_drill_2", 16)
			States.touch(h, h.find("HandsButton"), "InputBegan")
			h.wait(2.4)
		end,
	},
	{
		name = "play-hold-3",
		note = "The same when it's over: how it went, in a word.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_drill_2", 16)
			States.touch(h, h.find("HandsButton"), "InputBegan")
			h.waitFor(function()
				local b = h.find("Hands")
				return b ~= nil and b:GetAttribute("Grade") ~= nil
			end, 20, "it never ended")
			h.wait(0.4)
		end,
	},
	{
		name = "play-trace",
		note = "YOUR HANDS: draw along the line (a signature). Before the first touch.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_sign_1", 15)
		end,
	},
	{
		name = "play-trace-2",
		note = "The same half way along: what's done is lit.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_sign_1", 15)
			local pad = h.find("Board")
			local marks = pad:FindFirstChild("Mark") and {} or nil
			h.assert(marks ~= nil, "no line on the pad")
			for _, m in pad:GetChildren() do
				if m.Name == "Mark" then
					table.insert(marks, m)
				end
			end
			States.touch(h, pad, "InputBegan", marks[1].Position.X.Scale, marks[1].Position.Y.Scale)
			for i = 2, math.floor(#marks * 0.6) do
				States.touch(h, pad, "InputChanged", marks[i].Position.X.Scale, marks[i].Position.Y.Scale)
				h.wait(0.03)
			end
		end,
	},
	{
		name = "play-first",
		note = "A card you play, WHO FIRST: three people, what they need, and time for two.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_drill_1", 16)
			h.quiet(20)
		end,
	},
	{
		name = "play-first-2",
		note = "The same after the first of them: who's next, or only them.",
		pack = "BitLeveling",
		after = States.playOff,
		run = function(h)
			States.play(h, "tl_drill_1", 16, { "Ona" })
		end,
	},
	{
		name = "gotaway-card",
		note = "The one that got away has somebody of yours: go now, ask for help, or give it what it wants.",
		pack = "BitLeveling",
		after = States.cardOff,
		run = function(h)
			States.gotAway(h, "c", "latchkey", 19)
		end,
	},
	{
		name = "gotaway-den",
		note = "The way to its den.",
		pack = "BitLeveling",
		after = States.cardOff,
		run = function(h)
			States.gotAway(h, "den", "thankyou", 24)
		end,
	},
	{
		name = "gotaway-end",
		note = "It is down: the three ends of it, in its den.",
		pack = "BitLeveling",
		after = function(h)
			h.ui("TalkBox").close()
		end,
		run = function(h)
			States.playOff(h)
			h.closeSheets()
			local row = h.S.sim.pack.gotAway.byId.thankyou
			h.ui("TalkBox").show(States.overlay(h), h.call, function() end, { key = "ga:1", name = row.name, title = "The end of it", text = row.see.down, choices = {
				{ i = 1, label = "Finish it", hint = "It never comes back. Neither does anything like it." },
				{ i = 2, label = "Let it go", hint = "It leaves this city for good." },
				{ i = 3, label = row.third.text, go = true },
			} })
			h.wait(0.6)
		end,
	},
	{
		name = "road-talk",
		note = "One of their own tells them about a land, in the street: a face, the words, go now or not today (Games/BitLeveling/RoadOut).",
		pack = "BitLeveling",
		after = function(h)
			h.ui("TalkBox").close()
		end,
		run = function(h)
			States.playOff(h)
			h.closeSheets()
			local road = h.S.sim.pack.roads.byId.steppe
			local Looks = h.require(h.sharedRoot.Hunter.Looks)
			local d = h.require(h.sharedRoot.Engine.Scenes).dressed("Lei Marsh", nil, 47)
			h.ui("TalkBox").show(States.overlay(h), h.call, function() end, { key = "road:steppe", name = "Lei", title = road.title, text = string.gsub(road.text, "{who}", "Lei"), face = { look = Looks.clean((Looks.forPerson(d.person, d.preset, d))), age = 47 }, choices = {
				{ i = 1, label = road.go[1], hint = road.go[2], go = true }, { i = 2, label = "Not today" },
			} })
			h.wait(0.8)
		end,
	},
	{
		name = "card-gate",
		note = "A Gate's card that is a turning point too: the Gate's own band stays, the roof stands over it.",
		pack = "BitLeveling",
		after = States.specialOff,
		run = function(h)
			States.special(h, "gate")
		end,
	},
	{
		name = "hunter-hud",
		note = "A C-rank Fighter at 24: rank badge and class on the HUD.",
		pack = "BitLeveling",
		run = function(h)
			h.clearPending()
			hunterLife(h, "hunter_c", "fighter")
			h.wait(0.5)
			h.quiet()
			States.still(h)
		end,
	},
	{
		name = "cine-boss",
		note = "A Gate boss walks in (FightCine.bossIntro): the party in the Gate's chamber, the boss's roar, its name card low on the left, SKIP.",
		pack = "BitLeveling",
		settle = 0,
		after = States.cineOff,
		run = function(h)
			cine(h, "bossIntro", 3.35, function(FightCine, ctx, layer)
				FightCine.bossIntro(ctx, layer, CINE_BOSS, { fighters = CINE_PARTY })
			end)
		end,
	},
	{
		name = "cine-boss-ready",
		note = "The boss intro's last shot: over your shoulder at the boss, the party squared up.",
		pack = "BitLeveling",
		settle = 0,
		after = States.cineOff,
		run = function(h)
			cine(h, "bossIntro", 5.7, function(FightCine, ctx, layer)
				FightCine.bossIntro(ctx, layer, CINE_BOSS, { fighters = CINE_PARTY })
			end)
		end,
	},
	{
		name = "cine-boss-drop",
		note = "A boss that drops from above (a spider's nest): the landing, its ring of dust.",
		pack = "BitLeveling",
		settle = 0,
		after = States.cineOff,
		run = function(h)
			cine(h, "bossIntro", 2.3, function(FightCine, ctx, layer)
				FightCine.bossIntro(ctx, layer, { id = "brood_mother", name = "Brood Mother", title = "Boss of a D-rank Gate", phases = 2, enemy = { id = "gate_d", name = "Brood Mother", kind = "creature" } }, { fighters = CINE_PARTY })
			end)
		end,
	},
	{
		name = "cine-clash",
		note = "A card's fight starts (FightCine.clash): you and the foe meet in the middle, time held.",
		pack = "BitLeveling",
		settle = 0,
		after = States.cineOff,
		run = function(h)
			cine(h, "clash", 1.52, function(FightCine, ctx, layer)
				FightCine.clash(ctx, layer, { enemy = CINE_FOE, fight = true })
			end)
		end,
	},
	{
		name = "cine-win",
		note = "A card's fight won (FightCine.outcome): the blow that ends it.",
		pack = "BitLeveling",
		settle = 0,
		after = States.cineOff,
		run = function(h)
			cine(h, "win", 1.16, function(FightCine, ctx, layer)
				FightCine.outcome(ctx, layer, { enemy = CINE_FOE, fight = true, won = true })
			end)
		end,
	},
	{
		name = "cine-lost",
		note = "A card's fight lost: thrown to one knee, YOU LOST.",
		pack = "BitLeveling",
		settle = 0,
		after = States.cineOff,
		run = function(h)
			cine(h, "loss", 2.4, function(FightCine, ctx, layer)
				FightCine.outcome(ctx, layer, { enemy = CINE_FOE, fight = true, won = false })
			end)
		end,
	},
	{
		name = "cine-finish",
		note = "A boss in turns brought down (FightCine.finisher): your finishing blow from above.",
		pack = "BitLeveling",
		settle = 0,
		after = States.cineOff,
		run = function(h)
			cine(h, "finisher", 2.8, function(FightCine, ctx, layer)
				FightCine.finisher(ctx, layer, { boss = CINE_BOSS, fighters = CINE_PARTY, grade = "Grade A" })
			end)
		end,
	},
	{
		name = "cine-clear",
		note = "The boss falls apart in light; the party gathers: GATE CLEARED.",
		pack = "BitLeveling",
		settle = 0,
		after = States.cineOff,
		run = function(h)
			cine(h, "finisher", 6.9, function(FightCine, ctx, layer)
				FightCine.finisher(ctx, layer, { boss = CINE_BOSS, fighters = CINE_PARTY, grade = "Grade A" })
			end)
		end,
	},
	{
		name = "combat-new",
		note = "A new Hunter in their first Gate: the Move has just opened (its button says NEW, one line says it), the closed places say which Gate opens them.",
		pack = "BitLeveling",
		run = function(h)
			local hud = combat(h, "city")
			local A = h.require(h.sharedRoot.Hunter.Abilities)
			local has = { ["@levelGate"] = true, ["@level1"] = true, ["@reached1"] = true, ["@slotGate"] = true, ["@slotE"] = true }
			local opens = {}
			for _, slot in A.SLOTS or { "Q", "E", "R", "T", "G" } do
				opens[slot] = A.slotOpens(slot, has)
			end
			local slots: any = {}
			for _, ab in A.list do
				if (ab.slot == "Q" or ab.slot == "E") and ab.class == "mage" and ab.tier == 1 then
					slots[ab.slot] = slots[ab.slot] or ab.id
				end
			end
			hud:setBar({ slots = slots, opens = opens })
			local SlotOpen = h.require(h.clientRoot.UI.SlotOpen)
			SlotOpen.show(hud, "E")
			hud:say({ who = "", tone = "good", line = SlotOpen.line("E", A.byId[slots.E].name, h.device.touch, true) })
		end,
	},
	{
		name = "combat-city",
		note = "Walking the city (the combat HUD): Health and MP, the five moves, the other controls and their binds, a Dungeon Break near you.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			h.clearPending()
			h.closeSheets()
			combat(h, "city")
		end,
	},
	{
		name = "combat-raid",
		note = "Inside a C-rank Gate: the dungeon tracker (room 2 of 3, monsters left), a locked target, the party, the count of hits.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			hud:setFocus(3, 4, "Shatter")
			hud:setString({ steps = { "1", "1", "2", "Q" }, at = 3, left = 9 })
			hud:setNote("Bonus: Rending Tide", 6, h.roblox.Color3.fromRGB(255, 211, 134))
		end,
	},
	{
		name = "power-pick",
		note = "Between two halls: three powers to pick from (Hunter/GatePowers), and the two you have already.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			hud:setTarget(nil)
			hud.s.combo = nil
			States.powers(h, hud, {
				have = { { id = "bolt", level = 1 }, { id = "mend", level = 1 } }, n = 3, most = 3,
				open = { { id = "orbs", level = 2, pair = true }, { id = "stars", level = 1 }, { id = "glass", level = 1 } },
			}, false)
		end,
	},
	{
		name = "power-first",
		note = "On the way in: the first three.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			hud:setTarget(nil)
			States.powers(h, hud, { have = {}, n = 1, most = 3, open = { { id = "ember", level = 1 }, { id = "ice", level = 1 }, { id = "mirror", level = 1 } } }, false)
		end,
	},
	{
		name = "power-keep",
		note = "At levels 15, 25, 35 and 45, in the quiet of the street: one of three to keep in every Gate (server/HunterLive/KeepPower).",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "city")
			States.powers(h, hud, { life = true, have = {}, n = 2, most = 4, open = { { id = "wide", level = 0.5 }, { id = "orbs", level = 1, pair = true }, { id = "ember", level = 0.5 } } }, false)
		end,
	},
	{
		name = "power-kept",
		note = "In a Gate with two you keep: half a step each, and one of them offered again.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			hud:setTarget(nil)
			hud.s.combo = nil
			States.powers(h, hud, {
				have = { { id = "wide", level = 0.5, kept = true }, { id = "bolt", level = 0.5, kept = true } }, n = 1, most = 4,
				open = { { id = "bolt", level = 2, kept = true }, { id = "thorn", level = 2, pair = true }, { id = "mend", level = 1 } },
			}, false)
		end,
	},
	{
		name = "power-row",
		note = "The same with a fight on: small, over the bar (a phone: one button), and what you have with its counts.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			States.powers(h, hud, {
				have = { { id = "orbs", level = 2 }, { id = "charge", level = 1 }, { id = "notyet", level = 1 }, { id = "glass", level = 1 } }, n = 4, most = 5,
				open = { { id = "fork", level = 2, pair = true }, { id = "quake", level = 1 }, { id = "hunger", level = 1 } },
			}, true, { orbs = 4, charge = 1, notyet = 1 })
		end,
	},
	{
		name = "combat-boss",
		note = "The boss room: the boss's bar with its phases, blows marked on the floor, a move coming back, the guard up.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			combat(h, "boss")
		end,
	},
	{
		name = "combat-form",
		note = "An S-rank whose form still sleeps: the slot beside the ultimate counts the small quest that wakes it (Hunter/Forms.QUEST), and says what to do.",
		pack = "BitLeveling",
		after = function(h)
			States.combatOff(h)
			local g = h.gui:FindFirstChild("MovementGui")
			if g then
				g:Destroy()
			end
		end,
		run = function(h)
			local hud = combat(h, "boss")
			-- (as client/Movement makes it)
			local roblox = h.roblox
			local UDim2, V2 = roblox.UDim2, roblox.Vector2
			local touch = h.device.touch
			local home = hud.bar
			if touch then
				home = h.wrap(roblox.Instance.new("ScreenGui"))
				home.Name, home.IgnoreGuiInset, home.DisplayOrder = "MovementGui", true, 42
				home.Parent = h.gui
			end
			local none = function() end
			local slot = h.ui("FormSlot").new(home, if touch
				then { touch = true, under = h.device.width < 700, size = 46, anchor = V2.new(0.5, 0.5), position = UDim2.new(1, -118, 0.36, 0), color = roblox.Color3.fromRGB(255, 190, 92), press = none }
				else { size = 48, position = UDim2.new(1, 2, 1, -54), color = roblox.Color3.fromRGB(255, 190, 92), press = none })
			slot:paint({ share = (1 + 2 / 3) / 3, key = "Z", quest = { count = "2/3", line = "Step 2: dodge or parry just in time" } })
			h.require(h.clientRoot.Notices).fight({ title = "YOUR FORM STIRS  1/3", sub = "Next: dodge or parry just in time, 3 times", hold = 2.4, rank = 1 })
			h.wait(0.4)
		end,
	},
	{
		name = "combat-arch",
		note = "The Arch Monarch (Hunter/ArchMonarch) in a boss fight: six lights on the rim of the Z slot, three of them lit; the rule line; the seconds left.",
		pack = "BitLeveling",
		after = function(h)
			States.combatOff(h)
			local g = h.gui:FindFirstChild("MovementGui")
			if g then
				g:Destroy()
			end
		end,
		run = function(h)
			local hud = combat(h, "boss")
			-- (as client/Movement makes it)
			local roblox = h.roblox
			local UDim2, V2 = roblox.UDim2, roblox.Vector2
			local touch = h.device.touch
			local home = hud.bar
			if touch then
				home = h.wrap(roblox.Instance.new("ScreenGui"))
				home.Name, home.IgnoreGuiInset, home.DisplayOrder = "MovementGui", true, 42
				home.Parent = h.gui
			end
			local none = function() end
			local slot = h.ui("FormSlot").new(home, if touch
				then { touch = true, under = h.device.width < 700, size = 46, anchor = V2.new(0.5, 0.5), position = UDim2.new(1, -118, 0.36, 0), color = roblox.Color3.fromRGB(255, 190, 92), press = none }
				else { size = 48, position = UDim2.new(1, 2, 1, -54), color = roblox.Color3.fromRGB(255, 190, 92), press = none })
			slot:lights("101100")
			slot:paint({ on = true, share = 0.7, left = 34, key = "Z", line = "Every third blow throws a wave" })
			h.require(h.clientRoot.Notices).fight({ title = "ARCH MONARCH", sub = "Six elements, two on every key", color = roblox.Color3.fromRGB(255, 226, 150), hold = 2.4, rank = 2 })
			h.wait(0.4)
		end,
	},
	{
		name = "combat-blades",
		note = "A Monarch's own thing over the bar: seven of ten blades stand.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "boss")
			local R = h.require(h.sharedRoot.Hunter.Reign)
			local W = h.ui("ReignHud")
			W.use(R)
			W.taught = {}
			local r = nil
			for _, x in R.byId do
				if x.hud.kind == "pips" then
					r = x
				end
			end
			W.set(hud, { id = r.id, tier = 3, n = 7, max = 10, word = "7 of 10" })
			stepHud(hud, 20)
			h.assert(h.visible(h.find("Reign") or h.gui) and h.findText(r.hud.label) ~= nil, "the Monarch's own widget isn't there")
		end,
	},
	{
		name = "combat-raised",
		note = "A Gravecaller in a fight: four of six raised and a great one, three echoes in reach (on touch the thumb has RAISE), the Monarch's own lanterns under it.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "boss")
			local W = h.ui("ReignHud")
			W.use(h.require(h.sharedRoot.Hunter.Reign))
			W.taught = { grave = true }
			W.set(hud, { id = "grave", tier = 1, n = 4, max = 6 })
			h.ui("RaisedHud").set(hud, { n = 4, max = 6, near = 3, great = { name = "Sir Orren of the Third Hall", hp = 0.65, more = 2 }, mp = 6.4, up = true, kept = 7 })
			hud:setRaise(3)
			stepHud(hud, 20)
			h.assert(h.findText("RAISED") ~= nil, "the line of the raised isn't there")
		end,
	},
	{
		name = "combat-roots",
		note = "The other one: how thick the bark is.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "boss")
			local R = h.require(h.sharedRoot.Hunter.Reign)
			local W = h.ui("ReignHud")
			W.use(R)
			W.taught = {}
			local r = nil
			for _, x in R.byId do
				if x.hud.kind == "bar" then
					r = x
				end
			end
			W.set(hud, { id = r.id, tier = 3, n = 4, max = 6, word = "ROOTED" })
			stepHud(hud, 20)
			h.assert(h.visible(h.find("Reign") or h.gui) and h.findText(r.hud.label) ~= nil, "the Monarch's own widget isn't there")
		end,
	},
	{
		name = "city-idle",
		note = "Walking the city with nothing going on: your plate, the nearest Gate in a line, three buttons in the corner.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			States.cityMenu(h, "city", nil)
		end,
	},
	{
		name = "city-notice",
		note = "A busy street: what an important notice looks like while you walk (one small card under the plate, with its answer on it).",
		pack = "BitLeveling",
		after = States.noticeOff,
		run = function(h)
			States.cityMenu(h, "city", nil)
			h.combatHud:setQuiet(false)
			States.notice(h, { text = "Han Jae-won invited you to a raid.", title = "Raid invite", icon = "tab.crew", level = "important", tone = "info", actions = { { text = "Answer", onClick = function() end }, { text = "Not now" } } })
		end,
	},
	{
		name = "fight-notice",
		note = "A fight: the answer to a press that did nothing is one line beside the moves; with a menu open it is a card.",
		pack = "BitLeveling",
		after = States.noticeOff,
		run = function(h)
			local hud = combat(h, "boss")
			hud.s.moment = nil
			if hud.live then
				hud.live.frame:Destroy()
				hud.live = nil
			end
			hud:tell("In combat, 8s remaining", "warning")
		end,
	},
	{
		name = "class-page",
		note = "Your class: the three steps, what the next one needs, the subclasses (client/UI/LadderPanel).",
		pack = "BitLeveling",
		after = function(h)
			h.ui("LadderPanel").close()
			local over = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if over then
				over:Destroy()
			end
		end,
		run = function(h)
			local layer = h.wrap(h.roblox.Instance.new("ScreenGui"))
			layer.Name = "UiShotOverlay"
			layer.DisplayOrder = 40
			layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			layer.Parent = h.gui
			h.ui("LadderPanel").open(layer, { call = function() end, onTree = function() end, view = {
				beast = { name = "Saber Cat", great = false, first = "Saber Cat", greatName = "Crested Tiger", level = 250 },
				class = "fighter", title = "Blade Master", tier = 1, stored = 1, cap = 2, next = 2, nextMark = "SS+", total = 24, missing = 15, needLevel = 250, level = 118, licensed = true, why = "Learn every skill of your subclass first.",
				capWhy = "An A-rank Hunter can take two. Rank up for the third.", sub = "blademaster", subName = "Blade Master", titles = { "Blade Master", "Sword Saint", "Monarch of the Edge" },
				monarch = { title = "Monarch of the Edge", blurb = "One cut, and the room is in two." }, subs = { { id = "blademaster", name = "Blade Master", blurb = "One blade, perfect cuts. Fast slashes that reach far." } }, canFly = false, flyWhy = "Flight comes at Hunter Level 250, or with the SS+ upgrade.",
			} })
			h.wait(0.3)
		end,
	},
	{
		name = "class-beast",
		note = "Your class, the end of the page: the beast it calls and the one to come (Hunter/Rides.CLASS).",
		pack = "BitLeveling",
		after = function(h)
			h.ui("LadderPanel").close()
			local over = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if over then
				over:Destroy()
			end
		end,
		run = function(h)
			local layer = h.wrap(h.roblox.Instance.new("ScreenGui"))
			layer.Name = "UiShotOverlay"
			layer.DisplayOrder = 40
			layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			layer.Parent = h.gui
			h.ui("LadderPanel").open(layer, { call = function() end, view = {
				beast = { name = "Saber Cat", great = false, first = "Saber Cat", greatName = "Crested Tiger", level = 250 },
				class = "fighter", title = "Blade Master", tier = 1, stored = 1, cap = 2, next = 2, nextMark = "SS+", total = 24, missing = 15, needLevel = 250, level = 118, licensed = true, why = "Learn every skill of your subclass first.",
				capWhy = "An A-rank Hunter can take two. Rank up for the third.", sub = "blademaster", subName = "Blade Master", titles = { "Blade Master", "Sword Saint", "Monarch of the Edge" },
				monarch = { title = "Monarch of the Edge", blurb = "One cut, and the room is in two." }, subs = { { id = "blademaster", name = "Blade Master", blurb = "One blade, perfect cuts. Fast slashes that reach far." } }, canFly = false, flyWhy = "Flight comes at Hunter Level 250, or with the SS+ upgrade.",
			} })
			h.wait(0.3)
			for _, d in layer:GetDescendants() do
				if d:IsA("ScrollingFrame") then
					d.CanvasPosition = h.roblox.Vector2.new(0, math.max(0, d.AbsoluteCanvasSize.Y - d.AbsoluteWindowSize.Y))
				end
			end
			h.wait(0.2)
		end,
	},
	{
		name = "class-arch",
		note = "The class page of a Leveler with a crown: what still stands between them and the Arch Monarch (Hunter/ArchMonarch).",
		pack = "BitLeveling",
		after = function(h)
			h.ui("LadderPanel").close()
			local over = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if over then
				over:Destroy()
			end
		end,
		run = function(h)
			local layer = h.wrap(h.roblox.Instance.new("ScreenGui"))
			layer.Name = "UiShotOverlay"
			layer.DisplayOrder = 40
			layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			layer.Parent = h.gui
			h.ui("LadderPanel").open(layer, { call = function() end, view = {
				arch = { open = false, lit = 2, of = 6, all = true, needs = { { say = "You are the Leveler", ok = true }, { say = "Hunter Level 700", ok = true }, { say = "A crown at SSS+", ok = true }, { say = "The Measure is over", ok = true } } },
				beast = { name = "Saber Cat", great = false, first = "Saber Cat", greatName = "Crested Tiger", level = 250 },
				class = "fighter", title = "Blade Master", tier = 3, stored = 3, cap = 3, total = 24, missing = 15, needLevel = 250, level = 118, licensed = true, why = "Learn every skill of your subclass first.",
				capWhy = "An A-rank Hunter can take two. Rank up for the third.", sub = "blademaster", subName = "Blade Master", titles = { "Blade Master", "Sword Saint", "Monarch of the Edge" },
				monarch = { title = "Monarch of the Edge", blurb = "One cut, and the room is in two." }, subs = { { id = "blademaster", name = "Blade Master", blurb = "One blade, perfect cuts. Fast slashes that reach far." } }, canFly = false, flyWhy = "Flight comes at Hunter Level 250, or with the SS+ upgrade.",
			} })
			h.wait(0.3)
		end,
	},
	{
		name = "class-arch-open",
		note = "The class page of a Leveler with a crown: what still stands between them and the Arch Monarch (Hunter/ArchMonarch).",
		pack = "BitLeveling",
		after = function(h)
			h.ui("LadderPanel").close()
			local over = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if over then
				over:Destroy()
			end
		end,
		run = function(h)
			local layer = h.wrap(h.roblox.Instance.new("ScreenGui"))
			layer.Name = "UiShotOverlay"
			layer.DisplayOrder = 40
			layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			layer.Parent = h.gui
			h.ui("LadderPanel").open(layer, { call = function() end, view = {
				arch = { open = true, lit = 6, of = 6, all = true, needs = { { say = "You are the Leveler", ok = true }, { say = "Hunter Level 700", ok = true }, { say = "A crown at SSS+", ok = true }, { say = "The Measure is over", ok = true } } },
				beast = { name = "Saber Cat", great = false, first = "Saber Cat", greatName = "Crested Tiger", level = 250 },
				class = "fighter", title = "Blade Master", tier = 3, stored = 3, cap = 3, total = 24, missing = 15, needLevel = 250, level = 118, licensed = true, why = "Learn every skill of your subclass first.",
				capWhy = "An A-rank Hunter can take two. Rank up for the third.", sub = "blademaster", subName = "Blade Master", titles = { "Blade Master", "Sword Saint", "Monarch of the Edge" },
				monarch = { title = "Monarch of the Edge", blurb = "One cut, and the room is in two." }, subs = { { id = "blademaster", name = "Blade Master", blurb = "One blade, perfect cuts. Fast slashes that reach far." } }, canFly = false, flyWhy = "Flight comes at Hunter Level 250, or with the SS+ upgrade.",
			} })
			h.wait(0.3)
		end,
	},
	{
		name = "class-new",
		note = "Your class before the first step: three subclasses to choose from.",
		pack = "BitLeveling",
		after = function(h)
			h.ui("LadderPanel").close()
			local over = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if over then
				over:Destroy()
			end
		end,
		run = function(h)
			local layer = h.wrap(h.roblox.Instance.new("ScreenGui"))
			layer.Name = "UiShotOverlay"
			layer.DisplayOrder = 40
			layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			layer.Parent = h.gui
			h.ui("LadderPanel").open(layer, { call = function() end, view = {
				class = "mage", title = "Mage", tier = 0, stored = 0, cap = 0, next = 1, nextMark = "S+", needLevel = 100, level = 12, licensed = true, why = "Class upgrades start at B-rank. A Hunter can awaken again to a higher rank.", capWhy = "Class upgrades start at B-rank. A Hunter can awaken again to a higher rank.",
				subs = { { id = "a", name = "Fire Mage", blurb = "Flames that spread from one monster to the next." }, { id = "b", name = "Frost Mage", blurb = "Slow them, stop them, break them." }, { id = "c", name = "Storm Caller", blurb = "Lightning that jumps, from across the street." } }, canFly = false, flyWhy = "Flight comes at Hunter Level 250, or with the SS+ upgrade.",
			} })
			h.wait(0.3)
		end,
	},
	{
		name = "barrow",
		note = "A Gravecaller's monsters (client/UI/Barrow): the lineup out, seven of sixteen kept.",
		pack = "BitLeveling",
		after = States.barrowOff,
		run = function(h)
			States.barrow(h, "full")
		end,
	},
	{
		name = "barrow-six",
		note = "An S-rank's six places, all full, three great ones among them.",
		pack = "BitLeveling",
		after = States.barrowOff,
		run = function(h)
			States.barrow(h, "six")
		end,
	},
	{
		name = "barrow-great",
		note = "A fourth boss is to go in: why it doesn't fit, and who can make way for it.",
		pack = "BitLeveling",
		after = States.barrowOff,
		run = function(h)
			States.barrow(h, "great")
		end,
	},
	{
		name = "barrow-now",
		note = "The same with two raised just now that can be kept, and the lineup at home.",
		pack = "BitLeveling",
		after = States.barrowOff,
		run = function(h)
			States.barrow(h, "now")
		end,
	},
	{
		name = "barrow-swap",
		note = "The lineup is full and another is to go in: who makes way?",
		pack = "BitLeveling",
		after = States.barrowOff,
		run = function(h)
			States.barrow(h, "swap")
		end,
	},
	{
		name = "barrow-empty",
		note = "Nobody kept yet: how it is done.",
		pack = "BitLeveling",
		after = States.barrowOff,
		run = function(h)
			States.barrow(h, "empty")
		end,
	},
	{
		name = "mounts",
		note = "Every beast in one window (client/UI/StableUI): bought with one press, and under you at once.",
		pack = "BitLeveling",
		after = States.stableOff,
		run = function(h)
			States.stable(h, "beasts")
		end,
	},
	{
		name = "mounts-rides",
		note = "The same window's other page: the bicycle to the helicopter.",
		pack = "BitLeveling",
		after = States.stableOff,
		run = function(h)
			States.stable(h, "rides")
		end,
	},
	{
		name = "city-menu",
		note = "The city's one menu (client/UI/CityMenu): M, or the corner's MENU.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			States.cityMenu(h, "city", "open")
		end,
	},
	{
		name = "fight-corner",
		note = "A boss fight with the corner of the walked city over it: BACK TO MY LIFE stays in sight.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			States.cityMenu(h, "boss", nil)
		end,
	},
	{
		name = "fight-menu",
		note = "The same key in a Gate: the small fight menu, with the fight still in sight.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			States.cityMenu(h, "boss", "openFight")
		end,
	},
	{
		name = "combat-tank",
		note = "A Tanker in the boss room: the guard bar under MP, how much it takes and how long it has left.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			combat(h, "tank", nil, "boss")
		end,
	},
	{
		name = "combat-heal",
		note = "A Healer: the ally with the least Health is marked HEAL in the party list.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			combat(h, "heal", nil, "raid")
		end,
	},
	{
		name = "combat-game",
		note = "A walked boss's phase change (server/HunterLive/BossGames): WEAPONS LOCKED under the boss's bar, three Hunters pushing, the bind that pushes (on a phone the plate is a PUSH button too).",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			combat(h, "game-struggle", nil, "boss")
		end,
	},
	{
		name = "combat-runes",
		note = "The same, a RUNE CIRCLE: the order was shown on the floor, now it's stepped (two of four done).",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			combat(h, "game-runes", nil, "boss")
		end,
	},
	{
		name = "combat-pad",
		note = "The same fight on a controller: the binds change to its buttons (on a phone: the Red Gate's boss, low on Health).",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			if h.device.touch then
				combat(h, "red")
			else
				combat(h, "boss", "pad")
			end
		end,
	},
	{
		name = "combat-duel",
		note = "A duel with another Hunter, fought in the open: the opponent's plate across the top.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			combat(h, "duel")
		end,
	},
	{
		name = "combat-worldboss",
		note = "A world boss in the city (server/HunterLive/WorldBoss.luau): the events card (its Health and phase, the top damage, your part, the bounty) over the walking HUD, and a Dungeon Break's card under it.",
		pack = "BitLeveling",
		after = function(h)
			h.require(h.clientRoot.LiveEvents).reset()
			h.liveEventsGui = nil
			States.combatOff(h)
		end,
		run = function(h)
			combat(h, "city")
			local LiveEvents = h.require(h.clientRoot.LiveEvents)
			-- (a Hunter walking the city, a little way from both events)
			local walker = {
				GetAttribute = function(_, key)
					return key == "HunterLive" or nil
				end,
				FindFirstChild = function(_, name)
					return if name == "HumanoidRootPart" then { Position = Vector3.new(0, 3, 0) } else nil
				end,
			}
			local st = LiveEvents.init({ gui = h.gui, me = 1, screen = Vector2.new(h.device.width, h.device.height - h.device.inset), character = function()
				return walker
			end })
			h.liveEventsGui = st and st.screen
			LiveEvents.on({ liveEvents = {
				{
					id = 1, kind = "worldBoss", title = "BASTION THE ROCK COLOSSUS", sub = "Risen at the TV tower", rank = 5, at = { 40, 0, -120 }, left = 412,
					objective = "Bring it down before it sinks back.",
					boss = { name = "Bastion", title = "The Rock Colossus", hp = 118400, maxHp = 266000, phase = 2, phases = 3 },
					top = { { name = "Seo-yun Cho", dealt = 31240 }, { name = "Kang Dae-ho", dealt = 28810 }, { name = "Park Min-ji", dealt = 19020 }, { name = "Lee Jun", dealt = 11300 }, { name = "Han So-ra", dealt = 8450 } },
					mine = { points = 41.5, dealt = 31240, escorted = 0, sealed = 0, crystals = 0, place = 1, of = 9 },
				},
				{
					id = 2, kind = "break", title = "DUNGEON BREAK", sub = "Market street", rank = 3, at = { -160, 0, 60 }, left = 188,
					objective = "Wave 3 of 5: hold the street.",
					progress = { have = 3, need = 5, label = "Wave" },
					mine = { points = 6, dealt = 2400, escorted = 2, sealed = 0, crystals = 0 },
				},
			} })
			h.wait(0.6)
		end,
	},
	{
		name = "combat-quietday",
		note = "A quiet day on Kettlehorn (server/HunterLive/IslandWild): what there is to do on the volcano, how far each is, and a light over the drum and over a pack you can take.",
		pack = "BitLeveling",
		after = function(h)
			h.require(h.clientRoot.LiveEvents).reset()
			h.liveEventsGui = nil
			States.combatOff(h)
		end,
		run = function(h)
			combat(h, "city")
			local LiveEvents = h.require(h.clientRoot.LiveEvents)
			-- (a Hunter walking the city, a little way from both events)
			local walker = {
				GetAttribute = function(_, key)
					return key == "HunterLive" or nil
				end,
				FindFirstChild = function(_, name)
					return if name == "HumanoidRootPart" then { Position = Vector3.new(0, 3, 0) } else nil
				end,
			}
			local st = LiveEvents.init({ gui = h.gui, me = 1, screen = Vector2.new(h.device.width, h.device.height - h.device.inset), character = function()
				return walker
			end })
			h.liveEventsGui = st and st.screen
			LiveEvents.on({ liveEvents = {
				{
					id = 99001, kind = "isleday", title = "Kettlehorn", sub = "B-rank kettlekin near you", at = { 40, 0, -120 }, mine = {},
					objective = "Put out 3 more packs. The light shows one you can take.",
					how = "Climb as high as you dare. Take three friends to the drum.",
					progress = { have = 2, need = 9, label = "Stamps" },
					goals = {
						{ name = "Packs", task = "Four put out in a day pay once.", have = 1, need = 4, far = 160 },
						{ name = "Black glass", task = "Break it off beside the lava. The craft bench uses it.", have = 2, need = 8, far = 88 },
						{ name = "Old Bellows", task = "Beat the drum in the crater twice, and he wakes.", have = 0, need = 1, far = 612 },
					},
					marks = { { -40, 20, -420 }, { 90, 6, -140 } }, markNames = { "The drum", "B-rank pack" },
					line = "Packs today 1 of 4", lineAt = { 90, 6, -140 },
				},
			} })
			st.open = true -- (pressed: the line's whole card)
			h.wait(0.6)
		end,
	},
	-- OLD BELLOWS in his crater (server/HunterLive/IslandBellows): his Health on the events' line, what to do now, and
	-- his own breath under it (client/LavaGauge)
	{
		name = "lava-bellows",
		note = "Old Bellows holds his breath: his Health, GET ON A STONE, the seconds left of the breath.",
		pack = "BitLeveling",
		after = States.crowdOff,
		run = function(h)
			States.crater(h, "hot", "hold", 1.6)
		end,
	},
	{
		name = "lava-valves",
		note = "Old Bellows' valves: one of two shut, his ribs open.",
		pack = "BitLeveling",
		after = States.crowdOff,
		run = function(h)
			States.crater(h, "valves", "in", 4, { have = 1, need = 2, label = "Valves shut" })
		end,
	},
	-- THE SHATTERED SKY's own line (server/HunterLive/SkyPlay view): a quest's step with its clock, and the islands
	{
		name = "sky-quest",
		note = "A quest in the Shattered Sky with seconds to go: its name, what to do, how far.",
		pack = "BitLeveling",
		after = States.crowdOff,
		run = function(h)
			local q = h.require(h.sharedRoot.Hunter.SkyRules).QUESTS[3]
			States.crowd(h, { { id = 99003, kind = "shattered", title = q.name, sub = q.steps[2].line, objective = q.steps[2].line, line = "To " .. q.steps[2].name, at = { 40, 0, -120 }, left = 47, mine = {} } }, true)
		end,
	},
	{
		name = "sky-ask",
		note = "Somebody in the Shattered Sky has work for you: who, how far, follow the light.",
		pack = "BitLeveling",
		after = States.crowdOff,
		run = function(h)
			local region = h.require(h.sharedRoot.Hunter.SkyLand).REGIONS.cinder.name
			States.crowd(h, { { id = 99003, kind = "shattered", title = "Talk to Tovan", sub = region, objective = "Follow the light. A new quest starts there.", line = "To Tovan", progress = { have = 3, need = 10, label = "Islands" }, at = { 40, 0, -120 }, mine = {} } }, true)
		end,
	},
	-- what the island tells you in the middle of a fight, as the fight's own line (client/Notices "how")
	{
		name = "island-how",
		note = "A fight on an island: a long hint as the fight's line, the first sentence big and the rest small.",
		pack = "BitLeveling",
		after = States.crowdOff,
		run = function(h)
			States.island(h, "From the shore you hardly scratch him. Get out on the stones.")
		end,
	},
	{
		name = "island-how-long",
		note = "The same with one sentence of 52 letters and nowhere to split it.",
		pack = "BitLeveling",
		after = States.crowdOff,
		run = function(h)
			States.island(h, "Doctor Crewe's people carried you back to the beach.")
		end,
	},
	{
		name = "sky-isles",
		note = "No quest in the Shattered Sky: how many of the region's islands you have stood on.",
		pack = "BitLeveling",
		after = States.crowdOff,
		run = function(h)
			local Land = h.require(h.sharedRoot.Hunter.SkyLand)
			local I = Land.BY.I01
			local region = Land.REGIONS[I.region].name
			States.crowd(h, { { id = 99003, kind = "shattered", title = I.name, sub = region, objective = string.format("Step on all %d islands of %s for a prize.", 10, region), progress = { have = 3, need = 10, label = "Islands" }, at = { 40, 0, -120 }, mine = {} } }, true)
		end,
	},
	{
		name = "combat-firstday",
		note = "The first quiet visit of a life (server/HunterLive/IslandFirst): Captain Holloway has said what she needs, the card lists the four things, the light stands over the next one",
		pack = "BitLeveling",
		after = function(h)
			h.require(h.clientRoot.LiveEvents).reset()
			h.liveEventsGui = nil
			States.noticeOff(h)
			States.combatOff(h)
		end,
		run = function(h)
			States.cityMenu(h, "city", nil)
			h.combatHud:setQuiet(false)
			local LiveEvents = h.require(h.clientRoot.LiveEvents)
			local first = h.require(h.sharedRoot.Games.BitLeveling.IslandArcs).DAY.kettlehorn.first
			local walker = {
				GetAttribute = function(_, key)
					return key == "HunterLive" or nil
				end,
				FindFirstChild = function(_, name)
					return if name == "HumanoidRootPart" then { Position = Vector3.new(0, 3, 0) } else nil
				end,
			}
			local st = LiveEvents.init({ gui = h.gui, me = 1, screen = Vector2.new(h.device.width, h.device.height - h.device.inset), character = function()
				return walker
			end })
			h.liveEventsGui = st and st.screen
			local goals = {}
			for k, s in first.steps do
				table.insert(goals, { name = s.name, have = 0, need = 1, done = k < 2, far = if k == 2 then 161 else nil })
			end
			LiveEvents.on({ liveEvents = {
				{
					id = 99001, kind = "isleday", title = "Kettlehorn", sub = "C-rank kettlekin near you", at = { 40, 0, -120 }, mine = {},
					objective = first.why, how = first.steps[2].say, progress = { have = 1, need = 4, label = "First visit" }, goals = goals,
					marks = { { 90, 6, -140 } }, markNames = { first.steps[2].name }, line = first.steps[2].line, lineAt = { 90, 6, -140 },
				},
			} })
			st.open = h.device.width > 700 -- (a phone shows the line until it is pressed)
			States.notice(h, { key = "isleday:first", level = "important", title = string.upper(first.from), text = first.hello, tone = "info" })
			h.wait(0.8)
		end,
	},
	-- THE MONARCH INVASION over the walking HUD (client/Invasion): the warning, a wave, the fight with an attack
	-- on its way, what you got
	{
		name = "monarch-warning",
		note = "The Monarch Invasion's warning: one band across the top (who, where, how long), the large words once.",
		pack = "BitLeveling",
		after = function(h)
			States.monarchOff(h)
		end,
		run = function(h)
			States.monarch(h, "warning", { ends = 41 })
			h.wait(1.2)
		end,
	},
	{
		name = "monarch-waves",
		note = "The invasion's waves: which one, and how many are left. The band stands clear of Roblox's own buttons.",
		pack = "BitLeveling",
		after = function(h)
			States.monarchOff(h)
		end,
		run = function(h)
			States.monarch(h, "waves", { wave = 2, waves = 3, left = 9, of = 16 })
			h.wait(1.2)
		end,
	},
	{
		name = "monarch-fight",
		note = "The Monarch's Health from edge to edge, and what it is doing now with the way out of it.",
		pack = "BitLeveling",
		after = function(h)
			States.monarchOff(h)
		end,
		run = function(h)
			local I = States.monarch(h, "stage1", { hp = 78000, max = 100000 })
			h.wait(1)
			local t = h.now()
			I.on(h.monarchGui, h.fxFolder, h.call, function() end, function() end, { attack = { key = "toll", name = "THREE TOLLS", tip = "Step into each ring after it has burst.", t0 = t, long = 3, strikes = { 1.3, 2.1, 2.9 }, dir = { 0, 0, -1 }, there = { 0, 0, 0 } } })
			h.wait(0.5)
		end,
	},
	{
		name = "monarch-plate",
		note = "What you did and what you got, once, after its fall: with first pick and something of the Monarch's own.",
		pack = "BitLeveling",
		after = function(h)
			States.monarchOff(h)
		end,
		run = function(h)
			local I = States.monarch(h, "ending", { outcome = "won" })
			I.on(h.monarchGui, h.fxFolder, h.call, function() end, function() end, { result = {
				won = true, outcome = "won", lord = "corrow", rank = 4, line = "The last bell is silent.", place = 2, of = 14, dealt = 48210, best = 2140, helped = 0, share = 0.11,
				top = { { name = "Seo-yun Cho", dealt = 61240 }, { name = "Hana Mori", dealt = 48210, me = true }, { name = "Park Min-ji", dealt = 39020 }, { name = "Lee Jun", dealt = 21300 }, { name = "Han So-ra", dealt = 18450 } },
				money = 184, xp = 1240, shards = 22, seconds = 431,
				items = { { id = "x", name = "Spiked Pads of the Last Bell", text = "Four pieces of it lend you its own three moves.", color = { 222, 168, 72 } }, { id = "y", name = "Stormcutter \226\152\133\226\152\133\226\152\133", text = "First pick, #2.", color = { 180, 110, 255 } } },
			} })
			h.wait(9)
		end,
	},
	{
		name = "gate-wait",
		pack = "BitLeveling",
		note = "Stepping through a Gate (its halls are being built)",
		run = function(h)
			local WB = h.require(h.clientRoot.WorkBoards)
			WB.on({ gateWait = true }, function() end)
			h.wait(1.1)
		end,
		after = function(h)
			h.require(h.clientRoot.WorkBoards).on({ gateWait = false }, function() end)
			h.wait(0.8)
		end,
	},
	{
		name = "combat-chips",
		note = "Every small piece of the walking HUD at once, each in its own slot (client/HudSlots): UPGRADE and CRYSTALS in one row under the target's bar, the guild war's score under them, the job tracker on the left, one city event card (+1 more) on the right; two alerts and the rest waiting.",
		pack = "BitLeveling",
		after = function(h)
			h.require(h.clientRoot.LiveEvents).reset()
			h.liveEventsGui = nil
			local HudSlots = h.require(h.clientRoot.HudSlots)
			HudSlots.characterHook = nil
			for _, name in { "MovementGui", "WorkBoardsGui", "WarGui" } do
				local g = h.gui:FindFirstChild(name)
				if g then
					g:Destroy()
				end
			end
			pcall(function()
				h.ui("Alerts").clear()
			end)
			States.combatOff(h)
		end,
		run = function(h)
			combat(h, "city")
			local HudSlots = h.require(h.clientRoot.HudSlots)
			local LiveEvents = h.require(h.clientRoot.LiveEvents)
			local walker = {
				GetAttribute = function(_, key)
					return key == "HunterLive" or nil
				end,
				FindFirstChild = function(_, name)
					return if name == "HumanoidRootPart" then { Position = Vector3.new(0, 3, 0) } else nil
				end,
			}
			HudSlots.characterHook = function()
				return walker
			end
			local st = LiveEvents.init({ gui = h.gui, me = 1, screen = Vector2.new(h.device.width, h.device.height - h.device.inset), character = function()
				return walker
			end })
			h.liveEventsGui = st and st.screen
			LiveEvents.on({ liveEvents = {
				{ id = 1, kind = "gateStorm", title = "GATE STORM", sub = "Five Gates over the river", rank = 4, at = { 40, 0, -120 }, left = 132, objective = "Seal the Gates before they break.", progress = { have = 2, need = 5, label = "Sealed" }, mine = { points = 8, dealt = 0, escorted = 0, sealed = 2, crystals = 0 } },
				{ id = 2, kind = "break", title = "DUNGEON BREAK", sub = "Market street", rank = 3, at = { -160, 0, 60 }, left = 188, objective = "Wave 3 of 5: hold the street.", mine = { points = 6, dealt = 2400, escorted = 2, sealed = 0, crystals = 0 } },
			} })
			-- the pieces, as their own modules make them (client/Movement, WorkBoards, UI/GuildWar)
			local compact = h.device.width < 700
			local Instance = { new = function(className: string)
				return h.wrap(h.roblox.Instance.new(className))
			end }
			local UDim, Color3 = roblox.UDim, roblox.Color3
			local function screen(name: string)
				local g = Instance.new("ScreenGui")
				g.Name = name
				g.IgnoreGuiInset = true
				g.ResetOnSpawn = false
				g.DisplayOrder = 42
				g.Parent = h.gui
				return g
			end
			local function round(inst: any, r: number, stroke: Color3)
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, r)
				c.Parent = inst
				local s2 = Instance.new("UIStroke")
				s2.Color = stroke
				s2.Transparency = 0.3
				s2.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				s2.Parent = inst
			end
			local mg, wg, war = screen("MovementGui"), screen("WorkBoardsGui"), screen("WarGui")
			local pill = Instance.new("TextButton")
			pill.Name = "UpgradePrompt"
			pill.Size = UDim2.fromOffset(if compact then 92 else 150, if compact then 28 else 30)
			pill.BackgroundColor3 = Color3.fromRGB(46, 36, 12)
			pill.Text = if compact then "UP  ·  S+" else "UPGRADE  ·  S+"
			pill.TextColor3 = Color3.fromRGB(255, 222, 140)
			pill.Font = Enum.Font.GothamBold
			pill.TextSize = if compact then 13 else 15
			pill.Parent = mg
			round(pill, 15, Color3.fromRGB(255, 208, 100))
			local chip = Instance.new("TextButton")
			chip.Name = "CrystalChip"
			chip.Size = UDim2.fromOffset(if compact then 76 else 132, 26)
			chip.BackgroundColor3 = Color3.fromRGB(14, 22, 36)
			chip.Text = if compact then "◆ 38" else "CRYSTALS  38"
			chip.TextColor3 = Color3.fromRGB(120, 200, 255)
			chip.Font = Enum.Font.GothamBold
			chip.TextSize = 12
			chip.Parent = wg
			round(chip, 13, Color3.fromRGB(120, 200, 255))
			local KitUi = h.ui("Kit")
			KitUi.cityLine({ parent = wg, name = "JobTracker" }).set("Walk the four checkpoints", "2/4", Color3.fromRGB(104, 222, 150))
			KitUi.cityLine({ parent = war, name = "GuildWarHud" }).set("Ironvale 12 : 9 Ashen Lions", "4:12", Color3.fromRGB(129, 233, 225))
			h.wait(0.3)
			LiveEvents.frame()
			h.wait(0.2)
			HudSlots.step()
			local Alerts = h.ui("Alerts")
			Alerts.clear()
			h.wait(0.3)
			Alerts.push("A red Gate has opened at Guro Station.", { level = "danger", title = "Red Gate", notice = "important" })
			Alerts.push("The Association thanks you for your patrol.", { level = "info", notice = "important" })
			Alerts.push("Rain is coming in over the river.", { level = "info", notice = "news" })
			h.wait(0.4)
			LiveEvents.frame()
			HudSlots.step()
			h.wait(0.4)
			local L = HudSlots.last()
			h.assert(L ~= nil and L.walking, "the slots see a Hunter walking")
			local boxes = {}
			for name, piece in (L and L.found) or {} do
				if piece.Visible and piece.AbsolutePosition.X > -1000 then
					local x, y, w, tall = h.pixels(piece)
					boxes[name] = { x = x, y = y, w = w, h = tall }
				end
			end
			local names = {}
			for name in boxes do
				table.insert(names, name)
			end
			table.sort(names)
			for i = 1, #names do
				for j = i + 1, #names do
					h.assert(not HudSlots.overlap(boxes[names[i]], boxes[names[j]]), names[i] .. " and " .. names[j] .. " don't overlap")
				end
			end
			h.assert(#names >= 3, "the pieces are on the screen (" .. table.concat(names, ", ") .. ")")
			h.assert(Alerts.count() == 1, "one notice shows, the other waits")
		end,
	},
	{
		name = "combat-won",
		note = "GATE CLEARED: how the raid went (time, kills, damage dealt and taken) and the way on.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "won")
			hud:powers(GATE_POWERS)
			if hud.s.summary then
				hud:summary(hud.s.summary)
			end
		end,
	},
	{
		name = "combat-next",
		note = "GATE CLEARED, alone: NEXT GATE is the first button, with its rank and its danger; the two others under or beside it.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "won")
			hud:powers(GATE_POWERS)
			local d = table.clone(hud.s.summary or hud.s.dungeon)
			d.clear = table.clone(GROUP_CLEAR)
			d.clear.evening, d.clear.bonus = nil, { grade = 5, streak = 2 }
			d.next = { rank = "B", word = "High", yes = {}, others = {} }
			hud:summary(d)
			stepHud(hud, 400)
			h.assert(h.findText("NEXT GATE") ~= nil and h.has("Continue") and h.has("MyLife"), "the three ways on")
		end,
	},
	{
		name = "combat-ways",
		note = "GATE CLEARED, alone: the two ways on as cards, each its sign, its name, its danger and what it pays; the other two buttons under or beside them.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "won")
			hud:powers(GATE_POWERS)
			local d = table.clone(hud.s.summary or hud.s.dungeon)
			d.clear = table.clone(GROUP_CLEAR)
			d.clear.evening, d.clear.bonus = nil, { grade = 5, streak = 2 }
			d.next = { rank = "D", word = "Moderate", yes = {}, others = {}, ways = {
				{ id = "known", name = "Oh Min-seo is in there", line = "Oh Min-seo is trapped in a cage and calls for you.", rank = "D", word = "Moderate", risk = 2, pay = "5M won and a friend for life", color = { 255, 190, 104 } },
				{ id = "arms", name = "An armed band", line = "Elites with good weapons. The best one is for your class.", rank = "D", word = "High", risk = 3, pay = "Fighter's weapon, 2+ stars", color = { 255, 122, 92 } },
			} }
			hud:summary(d)
			stepHud(hud, 400)
			h.assert(h.has("Way1") and h.has("Way2") and h.has("Continue") and h.has("MyLife") and not h.has("NextGate"), "two ways on, and the two ways home")
			for _, n in { "Way1", "Way2", "Continue", "MyLife" } do
				h.assert(hud.wide or h.find(n).AbsoluteSize.Y >= 44, n .. " is high enough for a thumb")
			end
		end,
	},
	{
		name = "combat-ways-first",
		note = "A new Hunter's first cleared Gate: the grade, what they got and the two ways on, and nothing else to read.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "won")
			hud:powers(GATE_POWERS)
			local d = table.clone(hud.s.summary or hud.s.dungeon)
			d.clear = table.clone(GROUP_CLEAR)
			d.clear.evening, d.clear.bonus, d.clear.few, d.clear.streak = nil, { grade = 2, first = 3 }, true, 1
			d.rank = "E"
			d.next = { rank = "E", word = "Low", yes = {}, others = {}, ways = {
				{ id = "pup", name = "A lost pup", line = "Something small is crying in there. Bring it out.", rank = "E", word = "Low", risk = 1, pay = "Something good to wear", color = { 255, 186, 146 } },
				{ id = "quiet", name = "A quiet one", line = "Few monsters, one big sleeper, and ore for the Forge.", rank = "E", word = "Low", risk = 1, pay = "1 ingot and 1 thread", color = { 160, 186, 255 } },
			} }
			hud:summary(d)
			stepHud(hud, 400)
			h.assert(h.has("Way1") and h.has("Way2") and h.findText("Your powers in this Gate") == nil and h.findText("First of this rank", true) == nil, "only what they need")
		end,
	},
	{
		name = "combat-ways-go",
		note = "One of the two pressed: it says GOING IN, the other goes dark; and a friend comes along.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "won")
			local d = table.clone(hud.s.summary or hud.s.dungeon)
			d.clear = table.clone(GROUP_CLEAR)
			d.next = { rank = "E", word = "Low", yes = { "Seo Ye-rin" }, others = {}, ways = {
				{ id = "vein", name = "A rich vein", line = "Crystals grow out of the floor in every hall. Run into them.", rank = "E", word = "Low", risk = 1, pay = "7 crystals", color = { 96, 214, 255 } },
				{ id = "rival", name = "Race Yoo Tae-min", line = "Yoo Tae-min went in two minutes ago. Beat them to the boss.", rank = "E", word = "Moderate", risk = 2, pay = "4 crystals and 4M won", color = { 196, 132, 255 } },
			} }
			hud:summary(d)
			stepHud(hud, 400)
			hud.act = function() end
			hud.nextGate.wait, hud.nextGate.way = hud.clock, 2
			hud:paintNext()
			stepHud(hud, 20)
			h.assert(h.findText("GOING IN") ~= nil and h.findText("Seo Ye-rin comes with you", true) ~= nil, "the pressed one says so")
			-- (their friend goes on ahead: one button, to join them)
			local n = table.clone(d.next)
			n.gone = "Seo Ye-rin"
			d.next, hud.nextGate.wait = n, nil
			hud:paintNext()
			h.assert(h.has("NextGate") and not h.has("Way1") and h.findText("JOIN SEO YE-RIN") ~= nil, "somebody in the next Gate: one button")
			n.gone = nil
			hud:paintNext()
			hud.nextGate.wait, hud.nextGate.way = hud.clock, 2
			hud:paintNext()
			stepHud(hud, 20)
		end,
	},
	{
		name = "combat-group-next",
		note = "GATE CLEARED together: the third Gate of the evening and what it pays, SAY THANKS, what each found by its name, and NEXT GATE WITH the one who leads.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			hud:powers(GATE_POWERS)
			local two = { table.clone(GROUP_RESULTS[2]), table.clone(GROUP_RESULTS[3]) }
			two[1].bonus, two[2].carried = nil, nil
			hud.s.found = { items = {}, words = { "Your weapon gets its second star, free." } }
			groupDungeon(hud, { state = "won", carried = false, fork = false, results = two, clear = GROUP_CLEAR, summary = { kills = 22, seconds = 611, dealt = 27880, taken = 2260 }, next = { rank = "B", word = "High", lead = "Seo Ye-rin", yes = {}, others = { "Seo Ye-rin" } }, room = { index = 4, count = 4, kind = "boss", name = "The boss room", left = 0, total = 1 } })
			stepHud(hud, 400)
			h.assert(h.findText("NEXT GATE WITH SEO YE-RIN") ~= nil and h.has("Thanks") and h.findText("SAYS THANKS") ~= nil, "the party's plate says who goes along, and thanks")
			-- (nothing of the fight shows behind a phone's results)
			h.assert(hud.wide or hud.h < 520 or (not h.visible(h.find("Vitals")) and not h.visible(hud.tracker)), "the health bar and the Gate's corner are out of the way")
		end,
	},
	{
		name = "combat-lost",
		note = "Fallen inside a Gate: the end of the raid.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			combat(h, "lost")
		end,
	},
	{
		name = "combat-red-forest",
		note = "The Red Gate's forest: two ways out, the clock and the bosses, as two big numbers.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			groupDungeon(hud, { kind = "red", title = "The Red Forest", theme = "redforest", exitLocked = true, objective = "Two ways out: stay alive 6:42  OR  kill both bosses 1/2", forest = { left = 402, elf = 1, bear = 0 } })
			hud.s.dungeon.room, hud.s.dungeon.carried = nil, nil
			hud:paintTracker()
			stepHud(hud, 30)
			h.assert(h.visible(h.find("Forest") or h.gui) and h.findText("6:42") ~= nil, "no clock in the Red Forest")
		end,
	},
	{
		name = "level-gear",
		note = "A level that put something on you: its picture, big, with the level and what it does.",
		pack = "BitLeveling",
		run = function(h)
			-- (a gain waits while a window is open: the one a picture before left up is put away)
			h.require(h.clientRoot.UI.Layers).clear()
			h.closeSheets()
			h.wait(0.3)
			local N = h.require(h.clientRoot.Notices)
			N.clear()
			N.gain({ level = 4, points = 4, text = "Rookie's Rain Cape: it's on your back now.", picture = "wr_rookie_rain_cape" })
			h.wait(4)
			h.assert(h.has("Alert"), "no card for the level's gear")
		end,
	},
	-- HOW TO PLAY: six pictures with a line each (UI/HowTo)
	{
		name = "howto-life",
		note = "HOW TO PLAY, 1 of 6: a place with you in it, what you press there, one line.",
		pack = "BitLeveling",
		run = function(h)
			States.howTo(h, 1)
		end,
	},
	{
		name = "howto-licence",
		note = "HOW TO PLAY, 2 of 6: a place with you in it, what you press there, one line.",
		pack = "BitLeveling",
		run = function(h)
			States.howTo(h, 2)
		end,
	},
	{
		name = "howto-city",
		note = "HOW TO PLAY, 3 of 6: a place with you in it, what you press there, one line.",
		pack = "BitLeveling",
		run = function(h)
			States.howTo(h, 3)
		end,
	},
	{
		name = "howto-gates",
		note = "HOW TO PLAY, 4 of 6: a place with you in it, what you press there, one line.",
		pack = "BitLeveling",
		run = function(h)
			States.howTo(h, 4)
		end,
	},
	{
		name = "howto-fight",
		note = "HOW TO PLAY, 5 of 6: a place with you in it, what you press there, one line.",
		pack = "BitLeveling",
		run = function(h)
			States.howTo(h, 5)
		end,
	},
	{
		name = "howto-strong",
		note = "HOW TO PLAY, 6 of 6: a place with you in it, what you press there, one line.",
		pack = "BitLeveling",
		run = function(h)
			States.howTo(h, 6)
		end,
	},
	-- GOING IN TOGETHER (server/HunterLive/Dungeon's group view): four Hunters in one B-rank Gate,
	-- the C-rank Fighter whose screen this is carried through it
	{
		name = "combat-group",
		note = "Four Hunters in a B-rank Gate, this C-rank one carried: the CARRIED tag (the share kept, no level up), the party split at a fork (your side, the others' side still fighting), the party with who's carried.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			groupDungeon(hud, {})
			stepHud(hud, 30)
		end,
	},
	{
		name = "combat-group-fork",
		note = "The way forks: 15 seconds to choose; going the other way splits the party (each side clears its own room, both meet at the next door).",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			groupDungeon(hud, { fork = { open = true, left = 11 } })
			stepHud(hud, 30)
		end,
	},
	{
		name = "combat-group-down",
		note = "Down in a Gate walked together: YOU'RE DOWN, a teammate can help you up by holding the prompt where you fell (or you pull out with what you got); the party shows you down.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			hud:setVitals({ hp = 0, maxHp = 420, mana = 40, manaMax = 320, potions = 1, dodges = 0, dodgeMax = 2, blocking = false, combo = 0 })
			groupDungeon(hud, { down = true })
			stepHud(hud, 30)
		end,
	},
	{
		name = "combat-group-results",
		note = "GATE CLEARED together: each Hunter's own kills, damage, finds and XP (most damage first), you marked, who was carried with the share they kept, who pulled out, and the carry bonus for the Hunters who carried.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			hud:powers(GATE_POWERS)
			groupDungeon(hud, { state = "won", results = GROUP_RESULTS, summary = { kills = 52, seconds = 538, dealt = 61240, taken = 5210 }, objective = "The Gate is cleared. Take what's here, and leave by the way you came in.", room = { index = 4, count = 4, kind = "boss", name = "The boss room", left = 0, total = 1 } })
			stepHud(hud, 30)
		end,
	},
	{
		name = "combat-group-left",
		note = "Pulled out of a Gate the others go on with: your own results and theirs so far.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			local early = {}
			for _, r in GROUP_RESULTS do
				local c = table.clone(r)
				c.bonus = nil
				c.state = if c.me then "fled" else "in"
				table.insert(early, c)
			end
			hud:setDungeon({ state = "fled", id = 41, title = "The Guro Station Gate", rank = 4, kind = "raid" }, true)
			hud:groupResults({ outcome = "fled", title = "The Guro Station Gate", rank = 4, results = early })
			stepHud(hud, 30)
		end,
	},
	{
		name = "combat-group-six",
		note = "Six Hunters out of a Gate (the most a party takes), two with display names as long as Roblox allows: every row's tags (YOU, CARRIED, PULLED OUT, DOWN, LOST CONNECTION) stay clear of the numbers, and the six fit.",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "raid")
			local six = {}
			for _, r in GROUP_RESULTS do
				table.insert(six, table.clone(r))
			end
			six[3].state = "fled" -- (you: carried, and out before the end)
			six[4].state = "away" -- (Bae Tae-oh: carried, and lost the connection: the longest tag there is)
			table.insert(six, { name = "MoonlitWanderer_2026", userId = 9005, rank = 5, kills = 21, dealt = 30410, taken = 3120, money = 31, chests = 4, crystals = 3, weapons = 1, potions = 0, xp = 420, downs = 0, revives = 2, state = "in", bonus = { money = 8, carried = 1, xp = 34 } })
			table.insert(six, { name = "Quietstep_Archivist", userId = 9006, rank = 2, kills = 2, dealt = 1180, taken = 960, money = 0, chests = 1, crystals = 0, weapons = 0, potions = 3, xp = 40, downs = 2, revives = 0, state = "down", carried = 25 })
			hud:powers(GATE_POWERS)
			groupDungeon(hud, { state = "won", results = six, clear = GROUP_CLEAR, summary = { kills = 67, seconds = 611, dealt = 87090, taken = 9990 }, objective = "The Gate is cleared. Take what's here, and leave by the way you came in.", room = { index = 4, count = 4, kind = "boss", name = "The boss room", left = 0, total = 1 } })
			stepHud(hud, 30)
			h.assert(h.findText("MoonlitWanderer_2026") ~= nil and h.findText("Quietstep_Archivist") ~= nil, "the six's results didn't show")
		end,
	},
	{
		name = "progress-hint",
		note = "The sky's first look: three short lines on how it works and GOT IT (shown once).",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "sky", nil, true)
			h.assert(h.has("SkyHint"), "no first-look hint")
		end,
	},
	{
		name = "progress-sky",
		note = "The long game: Hunter Level and XP, points and shards, the title worn; the constellation as a night sky (the Gate and a Fighter's Greatsword charted in part, the stars you can chart ringed in gold), a star read on its card.",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "sky")
		end,
	},
	{
		name = "progress-choose",
		note = "CHOOSE YOUR SUBCLASS: the class's three, side by side, each with its three branches, its first moves and where it ends; CHOOSE asks twice.",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "sky")
			h.assert(h.press("Tree_sub"), "no SUBCLASS chip on the card")
			h.wait(0.3)
			h.assert(h.has("SubclassChooser"), "the subclass choice didn't open")
		end,
	},
	{
		name = "progress-choose-four",
		note = "The same for a Mage, who has four paths: two and two.",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "sky", nil, nil, nil, "mage")
			h.assert(h.press("Tree_sub"), "no SUBCLASS chip on the card")
			h.wait(0.3)
			h.assert(h.has("SubclassChooser") and h.has("Sub_gravecaller"), "the Mage's fourth path isn't on the page")
		end,
	},
	{
		name = "progress-subclass",
		note = "A Blade Master's own tree: three branches (attack, defense, movement) climbing to the S+, SS+ and SSS+ crowns, the gold line to the next keystone. Only this Hunter's trees are drawn.",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "sky", nil, nil, nil, nil, true)
			h.assert(h.press("Tree_sub"), "no SUBCLASS chip on the card")
			h.wait(0.3)
		end,
	},
	{
		name = "progress-find",
		note = "The sky with a type picked (DEFENSE): what doesn't match is dimmed, and the card lists what's left to learn.",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "sky", nil, nil, nil, nil, true)
			h.assert(h.press("Type_defence"), "no DEFENSE chip on the card")
			h.wait(0.3)
		end,
	},
	{
		name = "progress-pad",
		note = "The sky on a controller: the binds it answers to under the sky (on a phone: the sky charted one star further, by a tap).",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			if h.device.touch then
				progress(h, "sky")
				h.assert(h.press("ShowNext"), "no LEARN for the star picked for you")
				h.wait(0.3)
			else
				progress(h, "sky", "pad")
			end
		end,
	},
	{
		name = "progress-mastery",
		note = "Mastery: the moves on the bar, rank I to V as five marks, how far to the next, the name each awakens into.",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "mastery")
		end,
	},
	{
		name = "progress-early",
		note = "The skill tree of a new Hunter at level 3: the first points to spend, nothing learned yet, and what to press first.",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "sky", nil, nil, 3)
			h.assert(h.findText("Hunter level 3") ~= nil or h.findText("Level 3") ~= nil, "not a level 3 Hunter's")
		end,
	},
	{
		name = "progress-early-stats",
		note = "The same Hunter's stats: the first stat points and what each gives.",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "build", nil, nil, 3)
			h.wait(0.4)
			h.assert(h.has("BuildList"), "no stats page")
		end,
	},
	{
		name = "progress-early-moves",
		note = "The same Hunter's moves: one or two known, the rest say when they come.",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "mastery", nil, nil, 3)
		end,
	},
	{
		name = "progress-stats",
		note = "Stats: the points to spend, what ten more of each stat gives, what the weapon scales on and asks, and the class's three builds with each condition ticked or not.",
		pack = "BitLeveling",
		run = function(h)
			progress(h, "build")
			h.wait(0.4)
			h.assert(h.has("BuildList"), "no stats page")
		end,
		after = function(h)
			States.progressOff(h)
		end,
	},
	{
		name = "progress-titles",
		note = "Titles: the one worn, the earned ones with WEAR, how far along the rest are, and what each gives.",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "titles")
		end,
	},
	{
		name = "rankday-s",
		note = "Rank Day: the orb's reveal for an S-rank (the letter slams in, in the rank's color, over the lit ladder).",
		pack = "BitLeveling",
		after = function(h)
			local o = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if o then
				o:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			h.ui("RankDay").build(overlay(h), { id = "aw_rankday_S" }, { beat = "reveal" })
			h.wait(0.3)
			h.assert(h.has("RankDay"), "no Rank Day scene")
		end,
	},
	{
		name = "rankday-e",
		note = "Rank Day: an E-rank's reveal (most Hunters ever are E).",
		pack = "BitLeveling",
		after = function(h)
			local o = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if o then
				o:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			h.ui("RankDay").build(overlay(h), { id = "aw_rankday_E" }, { beat = "reveal" })
			h.wait(0.3)
		end,
	},
	{
		name = "moment-cue",
		note = "A moment (UI/Moments), its first beat: the ring gathers.",
		pack = "BitLeveling",
		after = function(h)
			local o = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if o then
				o:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			local HU, T = h.ui("HunterUi"), h.ui("Theme")
			local _ = HU
			h.ui("Moments").build(overlay(h), { kicker = "Rank up", title = "B-rank Hunter", sub = "You lead. Others follow you in.", color = T.rankColor(4), badge = function(px) return HU.rankBadge(4, px) end }).draw(0.26)
			h.wait(0.1)
		end,
	},
	{
		name = "year-gift",
		note = "THE YEAR TURNS and something you put away opens (Birthday.luau, UI/Hud yearPassed): what it was, what it brings.",
		pack = "BitLeveling",
		after = function(h)
			h.require(h.clientRoot.Notices).clear()
		end,
		run = function(h)
			h.closeSheets()
			h.clearPending()
			local C = h.ui("Theme").colors
			h.ctx.moment({
				kind = "gift", hold = 7, kicker = "You put this away", title = "The Coin Jar", sub = "You broke it open on the kitchen floor. There was a button in it, and a note from your mother that said: dentist.", color = C.money, sound = "unlock",
				gains = { { text = "+4 million won", color = C.money }, { text = "+6 Luck", color = C.good } },
				badge = function(px)
					return h.ui("Emblem").make("act.gift", px, C.money, C.text)
				end,
			})
			h.wait(1.6)
		end,
	},
	{
		name = "moment-hit",
		note = "The second: the line crosses, the ring leaves.",
		pack = "BitLeveling",
		after = function(h)
			local o = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if o then
				o:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			local HU, T = h.ui("HunterUi"), h.ui("Theme")
			local _ = HU
			h.ui("Moments").build(overlay(h), { kicker = "Rank up", title = "B-rank Hunter", sub = "You lead. Others follow you in.", color = T.rankColor(4), badge = function(px) return HU.rankBadge(4, px) end }).draw(0.47)
			h.wait(0.1)
		end,
	},
	{
		name = "moment-rank",
		note = "Settled: a rank up, readable, waiting for a tap.",
		pack = "BitLeveling",
		after = function(h)
			local o = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if o then
				o:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			local HU, T = h.ui("HunterUi"), h.ui("Theme")
			local _ = HU
			h.ui("Moments").build(overlay(h), { kicker = "Rank up", title = "B-rank Hunter", sub = "You lead. Others follow you in.", gains = h.ui("Hud").rankNews(4), color = T.rankColor(4), badge = function(px) return HU.rankBadge(4, px) end }).draw(2.4)
			h.wait(0.1)
		end,
	},
	{
		name = "moment-class",
		note = "Settled: an awakening, in the class's color.",
		pack = "BitLeveling",
		after = function(h)
			local o = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if o then
				o:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			local HU, T = h.ui("HunterUi"), h.ui("Theme")
			local _ = HU
			h.ui("Moments").build(overlay(h), { kicker = "You awakened", title = "Mage", sub = "Mana shaped into magic, from across the street. Leans on Intelligence, Mana.", color = T.classes.mage.color, badge = function(px) return HU.classIcon("mage", px, T.classes.mage.color) end, gains = { { text = "+40 MP" }, { text = "+3 Intelligence" } } }).draw(2.4)
			h.wait(0.1)
		end,
	},
	{
		name = "moment-loot",
		note = "Settled: a weapon out of a boss's hoard, the weapon itself in the middle.",
		pack = "BitLeveling",
		after = function(h)
			local o = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if o then
				o:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			-- (what a boss's hoard gives: the one pop-up, with the weapon's picture)
			h.ui("Alerts").clear()
			h.ui("ChestPop").show({
				title = "THE BOSS'S HOARD", what = "hoard", rank = 3, money = 240, crystals = 6, shards = 0, potions = 1, n = 1,
				list = { { kind = "item", id = "w_frostwall_3", name = "Frostwall Pavise", rank = 3, stars = 3, n = 1, line = "C-rank shield.", better = true } },
			})
			h.wait(1.4)
		end,
	},
	{
		name = "moment-loot-place",
		note = "Settled: a weapon only this kind of place has, out of its boss's hoard, and the card says so.",
		pack = "BitLeveling",
		after = function(h)
			local o = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if o then
				o:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			h.ui("Alerts").clear()
			h.ui("ChestPop").show({
				title = "THE BOSS'S HOARD", what = "hoard", rank = 5, money = 2400, crystals = 9, shards = 0, potions = 1, n = 1,
				list = { { kind = "item", id = "w_drawbridge_1", name = "Drawbridge", rank = 6, stars = 1, n = 1, line = "S-rank halberd, only this kind of place has it. Power 9 120, 2 480 more than yours.", better = true } },
			})
			h.wait(1.4)
		end,
	},
	{
		name = "rankday-climb",
		note = "Rank Day: the light climbing the orb, the ladder lighting letter by letter.",
		pack = "BitLeveling",
		after = function(h)
			local o = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if o then
				o:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			h.ui("RankDay").build(overlay(h), { id = "aw_rankday_B" }, { beat = "climb" })
			h.wait(0.3)
		end,
	},
	{
		name = "rankday-leveler",
		note = "Rank Day: the Leveler, the reading the orb can't hold (question marks, UNBOUNDED).",
		pack = "BitLeveling",
		after = function(h)
			local o = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if o then
				o:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			h.ui("RankDay").build(overlay(h), { id = "aw_leveler" }, { beat = "reveal" })
			h.wait(0.3)
		end,
	},
	{
		name = "progress-ascend",
		note = "Ascend: the level ceiling of your rank, the moves your next rank opens, and the ascendant stars past Level 100 (rank by rank, I to X).",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "ascend", nil, nil, 320, "fighter")
		end,
	},
	{
		name = "progress-ascend-early",
		note = "Ascend for a Level 24 Hunter: what the next rank opens, and the ascendant stars still locked.",
		pack = "BitLeveling",
		after = States.progressOff,
		run = function(h)
			progress(h, "ascend")
		end,
	},
	{
		name = "progress-levelup",
		note = "A level up across the combat HUD while you walk the city (the next star to chart, and its key).",
		pack = "BitLeveling",
		after = States.combatOff,
		run = function(h)
			local hud = combat(h, "city")
			hud:moment({ title = "HUNTER LEVEL 25", sub = "A star to chart: 2 points free" .. (if h.device.touch then "" else " [J]"), color = h.roblox.Color3.fromRGB(255, 206, 110), hold = 30 })
			hud:step(0.3)
		end,
	},
	{
		name = "incident-city",
		note = "A Gate opens in the street in front of you: a B-rank Gate card.",
		pack = "BitLeveling",
		run = function(h)
			h.clearPending()
			h.incident("city", 4)
			h.wait(0.8)
			h.quiet()
			h.assert(h.state.life.pending, "no incident card")
		end,
	},
	{
		name = "check",
		note = "A check (a stat against the odds): the power bar and the result.",
		pack = "BitLeveling",
		settle = 0,
		run = function(h)
			h.assert(h.choice("licence") or h.choice("crowd") or h.pickChoice(true), "no check on the card")
			h.wait(1.6)
		end,
	},
	{
		name = "incident-break",
		note = "A Dungeon Break around you: an A-rank break card with its danger stripe.",
		pack = "BitLeveling",
		run = function(h)
			h.closeEvent()
			h.clearPending()
			h.incident("break", 5)
			h.wait(0.8)
			h.quiet()
		end,
	},
	{
		name = "approach",
		note = "A fight choice tapped: nobody picks a way of fighting (raid mode), the fight simply starts.",
		pack = "BitLeveling",
		settle = 0,
		run = function(h)
			h.assert(h.choice("Hold the line"), "no fight on the card")
			h.wait(0.4)
			h.assert(not h.has("Approach"), "a list of ways to fight was offered")
		end,
	},
	{
		name = "fight",
		note = "The fight screen (an incident's fight), mid-fight: one power bar, you against them.",
		pack = "BitLeveling",
		settle = 0,
		run = function(h)
			h.wait(1.2)
		end,
	},
	{
		name = "fight-end",
		note = "The fight is over: the result and Continue.",
		pack = "BitLeveling",
		run = function(h)
			h.waitFor(function()
				return h.findPattern("^CONTINUE$") ~= nil or not h.state.applying
			end, 60, "the fight never finished")
			h.wait(0.5)
		end,
	},
	{
		name = "incident-red",
		note = "A Red Gate: the raid's Gate turns red behind it.",
		pack = "BitLeveling",
		run = function(h)
			h.continueFight()
			h.closeEvent()
			h.clearPending()
			h.incident("red", 4)
			h.wait(0.8)
			h.quiet()
		end,
	},
	{
		name = "battle",
		note = "A boss fight that isn't walked (BitLeveling): the fight in turns, by hand. The boss and its Health with its phases, INCOMING (what it does next and what to do), the log, your party (Health, MP), and ATTACK, SKILL, GUARD, POTION, ORDERS, PULL OUT.",
		pack = "BitLeveling",
		run = function(h)
			h.closeEvent()
			h.clearPending()
			if States.pack == "BitLeveling" then
				-- a party of the game's own Hunters goes in with you: they show as ALLY
				pcall(h.party, {
					{ name = "Han Jae-won", rank = 4, class = "tanker", traits = { "loyal", "brave" } },
					{ name = "Seo Ye-rin", rank = 3, class = "healer", traits = { "kind", "cautious" } },
					{ name = "Bae Tae-oh", rank = 3, class = "mage", traits = { "proud" } },
				})
			end
			if States.pack == "BitLeveling" then
				-- (the mod menu's own boss fight walks into the boss's room: this is the one in turns)
				local S = h.S
				local life = h.serverLife()
				life.battle, life.battleWith, life.battleDone, life.pending = nil, nil, nil, nil
				-- (a Red Gate walked out of in a picture before this one keeps a seat for you: the
				-- server clears it a second later, and the fight you are in with it)
				life.redSeat = nil
				local id = "orc_warlord"
				local _, why = S.Engine.Battle.begin(S.sim, life, id, { title = S.Engine.Battle.def(S.sim, id).name })
				h.assert(life.battle, "the fight won't start: " .. tostring(why))
				States.sendFight(h, life)
			else
				h.admin({ op = "battle", id = "orc_warlord" })
			end
			h.wait(1.5)
			h.assert(h.has(if States.pack == "BitLeveling" then "FightView" else "BattleView"), "no battle screen")
			h.assert(h.serverLife().battle ~= nil, "a fight on the screen that the server doesn't have: " .. States.why(h))
		end,
	},
	{
		name = "battle-turn",
		note = "A turn played: ATTACK, a tap on the timing bar, and the turn's line, the log and the Health bars after it.",
		pack = "BitLeveling",
		run = function(h)
			States.fresh(h)
			if States.pack ~= "BitLeveling" then
				h.assert(h.press("Move_1"), "no first move")
				h.wait(3)
				return
			end
			h.assert(h.press("Act_attack"), "no ATTACK")
			h.wait(0.5)
			h.press("TapArea")
			-- (a heavy blow aimed at you brings the brace ring: it plays itself out)
			h.waitFor(function()
				return h.has("Act_attack") and not h.has("Timing") and not h.has("Brace")
			end, 14, "the turn didn't come back")
			h.wait(1.2)
		end,
	},
	{
		name = "battle-skills",
		note = "SKILL: your class skills, each with its MP cost and one short line; BACK.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Act_skill"), "no SKILL")
			h.wait(0.4)
			h.assert(h.has("Skills"), "no skills panel")
		end,
	},
	{
		name = "battle-orders",
		note = "ORDERS: what your party does (your call, all out, protect me, heal me).",
		pack = "BitLeveling",
		run = function(h)
			States.fresh(h)
			h.press("Back")
			h.wait(0.3)
			h.assert(h.press("Act_order"), "no ORDERS")
			h.wait(0.4)
			h.assert(h.has("Orders"), "no orders panel")
		end,
	},
	{
		name = "battle-timing",
		note = "The timing bar after ATTACK: tap while the marker is in the bright zone (Space on a PC), dead center for a critical.",
		pack = "BitLeveling",
		run = function(h)
			States.fresh(h)
			h.assert(h.press("Order_protect"), "no PROTECT ME")
			h.wait(0.4)
			h.assert(h.press("Act_attack"), "no ATTACK")
			h.wait(0.7)
			h.assert(h.has("Timing") and h.has("Marker"), "no timing bar")
		end,
	},
	{
		name = "battle-game",
		note = "A boss moment at the end boss's phase change: the Orc Warlord's WEAPONS LOCKED (tap fast, or hold, to push it back).",
		pack = "BitLeveling",
		run = function(h)
			-- (the timing bar above plays itself out, and the turn with it)
			h.waitFor(function()
				return h.has("Act_attack") and not h.has("Timing") and not h.has("Brace")
			end, 14, "the turn didn't come back")
			-- the boss just over its phase mark: the next hit takes it into its second phase
			local sim = h.S.sim
			local life = h.serverLife()
			local b = life and life.battle
			h.assert(b ~= nil, "the fight is over: " .. States.why(h))
			local def = sim.pack.bosses[b.boss]
			local mark = def.phases[b.phase] and def.phases[b.phase].at or 0.35
			b.hp = math.floor(b.maxHp * mark) + 1
			h.assert(h.press("Act_attack"), "no ATTACK")
			h.wait(0.3)
			h.press("TapArea")
			h.waitFor(function()
				return h.has("BossGame")
			end, 14, "no boss moment")
			h.wait(0.5)
			for _ = 1, 7 do
				h.press("PushButton")
				h.wait(0.08)
			end
		end,
	},
	{
		name = "battle-weakpoint",
		note = "WEAK POINT: one spot glows at a time; tap it before it moves (keys 1-5 on a PC).",
		pack = "BitLeveling",
		run = function(h)
			States.bossMoment(h, "brute", 3, nil)
			h.press("Point_" .. tostring(States.lastSpec.glows[1]))
			h.wait(0.4)
		end,
	},
	{
		name = "battle-runes",
		note = "RUNE SEAL: watch the runes light up in order, then tap them back.",
		pack = "BitLeveling",
		run = function(h)
			States.bossMoment(h, "undead", 2, "Watch the runes light up, then tap them in the same order.")
			h.wait(3.2)
			h.press("Rune_" .. tostring(States.lastSpec.order[1]))
			h.wait(0.3)
		end,
	},
	{
		name = "battle-crystals",
		note = "POWER CRYSTALS: break the crystals feeding the boss (a few taps each).",
		pack = "BitLeveling",
		run = function(h)
			States.bossMoment(h, "giant", 4, "Break the crystals feeding it!")
			for _ = 1, 3 do
				h.press("Crystal_1")
				h.wait(0.05)
			end
			h.press("Crystal_2")
			h.wait(0.4)
		end,
	},
	{
		name = "battle-finish",
		note = "The boss falls: FINISH IT, three quick rings, then the finishing blow (a flash, and the stage's camera pushes in).",
		pack = "BitLeveling",
		run = function(h)
			h.waitFor(function()
				return not h.has("BossGame") and h.has("Act_attack")
			end, 16, "the boss moment didn't end")
			local life = h.serverLife()
			local b = life and life.battle
			h.assert(b ~= nil, "the fight is over: " .. States.why(h))
			b.hp = 1
			b.game = nil
			h.assert(h.press("Act_attack"), "no ATTACK")
			h.wait(0.3)
			h.press("TapArea")
			h.waitFor(function()
				return h.has("Finisher")
			end, 14, "no finishing move")
			h.wait(0.5)
		end,
	},
	{
		name = "activities",
		note = "The activities sheet.",
		run = function(h)
			local function fightOpen(): boolean
				return h.has("BattleView") or h.has("FightView")
			end
			for _ = 1, 3 do
				if not fightOpen() then
					break
				end
				local last = nil
				for i = 1, 24 do
					if h.find("Move_" .. i) then
						last = i
					end
				end
				if last then
					h.press("Move_" .. last)
				elseif h.find("Act_flee") then
					-- (PULL OUT asks twice)
					h.press("Act_flee")
					h.wait(0.2)
					h.press("Act_flee")
				end
				h.wait(1)
				for _ = 1, 30 do
					if not fightOpen() then
						break
					end
					h.press("Continue")
					h.wait(0.3)
				end
			end
			h.clearPending()
			h.actions.openActivities()
			h.wait(0.6)
			h.quiet()
			-- (a phone: the DO sheet; a wide screen: the hub's DO tab)
			h.assert(h.has("Sheet") or h.has("ActionsLeft"), "no DO list")
		end,
	},
	{
		name = "life",
		note = "The life sheet (career).",
		run = function(h)
			h.closeSheets()
			h.actions.openLife("Career")
			h.wait(0.6)
			h.quiet()
		end,
	},
	{
		name = "hub-you",
		note = "The side panel: you (talent, class, traits).",
		run = function(h)
			h.closeSheets()
			h.actions.openYouPanel()
			h.wait(0.6)
			h.quiet()
		end,
	},
	{
		name = "hub-people",
		note = "The side panel: PEOPLE (your family and the people you know, each with their R6 portrait).",
		run = function(h)
			h.closeSheets()
			h.actions.openFamily()
			h.wait(0.6)
			h.quiet()
		end,
	},
	{
		name = "life-loops",
		note = "The life screen with what comes first and the bar that is slipping (life.loops; a sample one when the life has none).",
		run = function(h)
			h.closeSheets()
			local life = h.ctx.state.life
			if not life.loops then
				local function bar(key: string, name: string, value: number, word: string, arrow: number, line: string, low: boolean?)
					return { key = key, name = name, value = value, word = word, arrow = arrow, line = line, low = low == true }
				end
				local home = bar("home", "Home", 26, "Cold", -1, "The kitchen light is off when you get in.", true)
				local work = bar("work", "Work", 74, "Trusted", 1, "They ask you first.")
				local options = {}
				for _, o in {
					{ "home", "Home", "Closer to the people at home", "Everything else waits a little" }, { "work", "Work", "The next post comes easier", "They keep you a plate at home" },
					{ "money", "Money", "Extra money every year", "It wears you down a little" }, { "body", "Body", "Stronger, and you heal", "The early nights cost you evenings" },
					{ "friends", "Friends", "Closer to your friends", "Work notices" }, { "craft", "Practice", "You get better at what you do best", "Home sees less of you" },
				} do
					table.insert(options, { id = "ll_first_" .. o[1], key = o[1], name = o[2], gives = o[3], slips = o[4], on = o[1] == "work", enabled = true })
				end
				life.loops = {
					first = { key = "work", name = "Work", line = "First in, last out." }, options = options, show = { home, work },
					bars = { home, work, bar("money", "Money", 68, "Fine", 0, "It lasts till payday."), bar("body", "Body", 52, "Fine", 0, "Nothing hurts that shouldn't."), bar("name", "Name", 22, "A few know you", 1, "One old man waves."), bar("trouble", "Trouble", 12, "A little", 0, "You look behind you sometimes.") },
					work = { title = "Clerk", place = "Hunter Association", next = "Case officer", nextAt = 26, ready = "Good", mate = "Han Jae-won" },
					money = { inYear = 54, out = { { name = "Living", n = 12 }, { name = "The children", n = 6 } }, debt = 0, waiting = {} },
					home = { partner = { id = "x", name = "Mina", married = true, wants = "a night that isn't about Gates", state = "Strained" }, kids = { { id = "k", name = "Sora", age = 6, dream = "keeping bees", close = 71 } } },
					lends = "Your trade: Mana comes back a little faster.",
				}
			end
			h.ctx.hud:setLife(life)
			h.wait(0.6)
			h.quiet()
		end,
	},
	{
		name = "boots",
		note = "Every pair of boots there is, as its picture (UI/ItemPreview).",
		run = function(h)
			h.closeSheets()
			local W = h.require(h.sharedRoot.Hunter.Wearables)
			local sheet = h.ui("Sheets").open(h.ctx.sheetLayer, "Boots", nil, { wide = true })
			local grid = h.wrap(h.roblox.Instance.new("Frame"))
			grid.Name, grid.BackgroundTransparency, grid.Size = "Grid", 1, h.roblox.UDim2.new(1, 0, 0, 560)
			grid.Parent = sheet.content
			local n = 0
			for _, w in W.list do
				if w.slot == "feet" then
					local col, row = n % 7, math.floor(n / 7)
					h.ui("ItemPreview").wearable(grid, w.id, { size = h.roblox.UDim2.fromOffset(110, 110), position = h.roblox.UDim2.fromOffset(col * 122, row * 124), zIndex = 5 })
					n += 1
				end
			end
			h.assert(n > 0, "no boots found")
			h.wait(0.4)
		end,
	},
	{
		name = "life-page",
		note = "Your life: what comes first, how it's going, and the facts behind it (UI/LifePage).",
		run = function(h)
			h.actions.openLifePage()
			h.wait(0.6)
			h.quiet()
		end,
	},
	{
		name = "choices",
		note = "What your choices did: who is alive because of you, how the streets are, your last choices (UI/ChoicesPage). Stands on its own.",
		run = function(h)
			States.choices(h, {
				alive = 31,
				lost = 4,
				hurt = 12,
				streets = {
					{ name = "Seoul", here = true, level = 1, word = "uneasy", line = "Some shops are shut. People walk home before dark.", why = "the Dadar Gate" },
					{ name = "Busan", level = 2, word = "in chaos", line = "Shops are shut. Curfew at nine. People are leaving.", why = "the Gate at the old warehouse district" },
				},
				last = {
					{ age = 24, did = "You let the Dadar Gate go.", came = "It broke. Three people died. One of them was Felix Anderson, who knew every dog in the street by name.", tone = "bad" },
					{ age = 23, did = "You went into the Mapo Gate.", came = "Nineteen people are alive. One of them is your sister Mina.", tone = "good" },
					{ age = 21, did = "You let the Gate at the fish market go.", came = "Yuki Tanaka went. Yuki was hurt." },
				},
			})
		end,
	},
	{
		name = "choices-new",
		note = "What your choices did, before the first Gate: it says what will be written there. Stands on its own.",
		run = function(h)
			States.choices(h, {
				alive = 0,
				lost = 0,
				streets = { { name = "Seoul", here = true, level = 0, word = "calm", line = "Shops open, buses on time." } },
				last = {},
				empty = "Nothing yet. When a Gate opens near you one day, what you do about it is written here: who got out, who didn't, and what they said years later.",
			})
		end,
	},
	{
		name = "family-page",
		pack = "BitLeveling",
		note = "Your family: who they are, what home does for you, what they need (UI/FamilyPage).",
		run = function(h)
			h.closeSheets()
			local mine = h.serverLife()
			States.kinKeep(mine)
			States.kinAges(mine)
			h.S.sim.pack.family.join(mine)
			-- (a life that got to this age by itself: you were home last year, and Gran has waited since you were twenty)
			local want = { mother = "told", father = "door", grandparent = "sea" }
			for _, r in mine.relations do
				if r.fy and want[r.kind] then
					r.fy.w, r.fy.at = want[r.kind], if r.kind == "grandparent" then mine.age - 4 else mine.age - 1
					r.bond = if r.kind == "father" then 93 else r.bond
				end
			end
			if mine.loops and mine.loops.bar then
				mine.loops.bar.home = 66
			end
			h.pushLife()
			h.wait(0.3)
			local life = h.ctx.state.life
			local v = life and life.family
			h.assert(v ~= nil, "the life has a family view")
			h.actions.openFamilyPage()
			h.wait(0.8)
			h.quiet()
		end,
		after = function(h)
			h.closeSheets()
			States.kinOff(h)
		end,
	},
	{
		name = "family-page-alone",
		note = "The same page for somebody with nobody: who stands in, and what can grow.",
		run = function(h)
			h.closeSheets()
			local life = h.ctx.state.life
			local was = life.family
			life.family = {
				name = life.last, mood = "alone", word = "On your own", line = "Nobody here yet. That can change, at any age.", home = 50, people = {}, 
				helps = { { k = "free", text = "Nobody's Sunday to keep: one more thing to do each year." }, { k = "hard", text = "Nobody waiting up: you hit 6% harder in Gates." } },
				misses = { "No light on in the hall. Health and Mana come back at their own speed.", "No voice in your head in the Gate. Down is down." },
				keep = { { name = "The Dented Flask", who = "Gran", at = 24, does = "Mana comes back 4% faster", story = "It has been at the tape of every Gate you went into. It still smells of tea.", on = true } },
				standIn = { who = "The caretaker, and the night shift", text = "The caretaker has your spare key. The night shift at the depot keep a chair, and never ask.", grow = "Say yes when somebody offers you a chair. A home shared, a child, a friend who is Bound to you: that's a family too." },
			}
			h.actions.openFamilyPage()
			h.wait(0.8)
			h.quiet()
			life.family = was
		end,
		after = function(h)
			h.closeSheets()
		end,
	},
	{
		name = "family-card",
		note = "One of the family's own cards on a big day (Events/Family_Big): the license photo, and it glows.",
		pack = "BitLeveling",
		after = States.kinOff,
		run = function(h)
			States.kinCard(h, "fyb_blink", "mother", 13)
		end,
	},
	{
		name = "family-talk",
		note = "A family card you play: talking through the bathroom door with whoever has locked your license in.",
		pack = "BitLeveling",
		after = States.kinOff,
		run = function(h)
			States.kinCard(h, "fy_door", "mother", 14)
			h.wait(1.6)
		end,
	},
	{
		name = "family-last",
		note = "A farewell (Events/Family_Last): a talk on a card that matters, by the hospital window.",
		pack = "BitLeveling",
		after = States.kinOff,
		run = function(h)
			States.kinCard(h, "fyl_last_window", "mother", 34, nil, function(life, who)
				who.age, who.fy.s = 71, { k = "cough", at = 30, did = "time", due = 34 }
			end)
			h.wait(1.6)
		end,
	},
	{
		name = "family-next",
		note = "The next life: somebody at home tells the story of the one before you, a little wrong.",
		pack = "BitLeveling",
		after = States.kinOff,
		run = function(h)
			States.kinCard(h, "fy_told_wrong", "mother", 12, nil, function(life)
				life.fam.before = { first = "Hana", last = life.last, rank = 4, n = 41, did = "went into 41 Gates and came out of 41", call = "Gran", k = "flask", raised = true }
			end)
		end,
	},
	{
		name = "family-page-heir",
		note = "The family page in the next life: who was before you, and what they left.",
		pack = "BitLeveling",
		run = function(h)
			h.closeSheets()
			local life = h.serverLife()
			h.S.sim.pack.family.join(life)
			life.fam.before = { first = "Hana", last = life.last, rank = 4, n = 41, did = "went into 41 Gates and came out of 41", call = "Gran", k = "flask", raised = true }
			life.fam.keep = { { k = "flask", who = "Gran", first = "Hana", at = 0 } }
			h.pushLife()
			h.wait(0.4)
			h.actions.openFamilyPage()
			h.wait(0.8)
			h.quiet()
		end,
		after = function(h)
			h.closeSheets()
			local life = h.serverLife()
			life.fam.before, life.fam.keep = nil, {}
			h.pushLife()
		end,
	},
	{
		name = "hub-story",
		note = "The side panel: the story.",
		run = function(h)
			h.closeSheets()
			h.actions.openStory()
			h.wait(0.6)
			h.quiet()
		end,
	},
	{
		name = "hub-more",
		note = "The side panel: MORE (goals, the team, rankings, the Archive, the store, the guide).",
		run = function(h)
			h.closeSheets()
			h.actions.openMorePanel()
			h.wait(0.6)
			h.quiet()
		end,
	},
	{
		name = "crew",
		note = "Playing with friends: the crew sheet (BitLeveling's team).",
		run = function(h)
			h.closeSheets()
			h.actions.openCrew()
			h.wait(0.8)
		end,
		after = function(h)
			h.closeSheets()
		end,
	},
	{
		name = "rankings",
		note = "Rankings: the best lives, with a long name, a huge number and you among them.",
		pack = "BitLeveling",
		run = function(h)
			h.closeSheets()
			clearCards(h)
			local entries = {}
			for i, e in {
				{ "Maximiliane Hohenfels-Oberkirch", "A Monarch's last heir, aged 118", 9999999999999, nil },
				{ "Seo-yun Cheon", "S-rank Hunter, aged 96", 48200000, nil },
				{ "Tester", "Fighter, aged 41", 1250000, nil, true },
				{ "Bo", "Baker, aged 87", 940, nil },
			} do
				entries[i] = { rank = i, name = e[1], life = e[2], title = if i == 1 then "The One Who Stayed" else nil, value = e[3], display = e[4], you = e[5], patron = i == 2 }
			end
			local real = h.actions.loadLeaderboard
			h.actions.loadLeaderboard = function(id, done)
				done({ id = id, desc = "The lives that scored highest, of everybody who plays.", unit = "points", entries = entries })
			end
			h.actions.openRankings()
			h.wait(0.8)
			h.actions.loadLeaderboard = real
			h.assert(h.findText("SEO-YUN CHEON") ~= nil, "no names on the board")
		end,
		after = function(h)
			h.closeSheets()
		end,
	},
	{
		name = "duels",
		note = "Duels: a friend you can fight, one who plays rough, one who can't now, a long name.",
		pack = "BitLeveling",
		run = function(h)
			h.closeSheets()
			clearCards(h)
			local real = h.actions.loadDuelTargets
			h.actions.loadDuelTargets = function(done)
				done({
					{ userId = 1, name = "Maximiliane Hohenfels-Oberkirch", character = "Seo-yun Cheon, B-rank Berserker, aged 34" },
					{ userId = 2, name = "Kestrel", character = "Doyun Baek, aged 22", rough = true },
					{ userId = 3, name = "Bo", blocked = "They are in a Gate right now." },
				})
			end
			h.actions.openDuels()
			h.wait(0.8)
			h.actions.loadDuelTargets = real
			h.assert(h.has("Challenge"), "nobody to challenge")
		end,
		after = function(h)
			h.closeSheets()
		end,
	},
	{
		name = "store",
		note = "The store (only where it's open).",
		run = function(h)
			h.closeSheets()
			clearCards(h)
			h.actions.openStore()
			h.wait(1)
		end,
		after = function(h)
			h.closeSheets()
		end,
	},
	{
		name = "build-you",
		note = "(builds) YOU: a B-rank Berserker's build card: the archetype, its perk and what it does, primary/secondary/weak with their growth, the build it was born with.",
		pack = "BitLeveling",
		run = function(h)
			buildLife(h)
			States.still(h)
			h.actions.openYouPanel()
			h.wait(0.6)
			h.quiet()
			h.assert(h.findText("BERSERKER") ~= nil or h.findPattern("Berserker") ~= nil, "no archetype on the YOU panel")
		end,
	},
	{
		name = "build-gear",
		note = "(builds) The gear page, WEARING: eleven slots with what's on, the totals, the Berserker's synergy.",
		pack = "BitLeveling",
		run = function(h)
			h.closeSheets()
			h.actions.openLife("Gear")
			h.wait(0.8)
			h.assert(h.has("WornSlots"), "no wearable slots on the gear page")
			h.wait(1)
		end,
	},
	{
		name = "build-bag",
		note = "(builds) The gear page's BAG: every weapon and piece with its picture, one read in full.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Part_bag"), "no BAG part on the gear page")
			h.wait(1.4)
		end,
	},
	{
		name = "build-sets",
		note = "(builds) The gear page further down: the wearable sets (tiers lit when on), the wardrobe, the Jeweler's door and the drop odds.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Part_sets"), "no SETS part on the gear page")
			h.wait(1)
		end,
	},
	{
		name = "build-shops",
		note = "(builds) The gear page's SHOPS: the shop, the Jeweler, the Forge, the Wardrobe, where pieces come from.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Part_shops"), "no SHOPS part on the gear page")
			h.wait(0.5)
		end,
	},
	{
		name = "build-jeweller",
		note = "(builds) The Jeweler: this year's ten pieces, their prices, what each does, the odds.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("OpenJeweller"), "no Jeweler button")
			h.wait(0.8)
			h.assert(h.has("Stock"), "the Jeweler has no stock")
		end,
		after = function(h)
			h.closeSheets()
		end,
	},
	{
		name = "build-awaken",
		note = "(builds) The awakening card: the rank, the class, the build the mana showed and the archetype.",
		pack = "BitLeveling",
		run = function(h)
			h.closeSheets()
			h.clearPending()
			local S = h.S
			local sim = S.sim
			local HW = S.Engine.HunterWorld
			local life = h.serverLife()
			local cfg = HW.config(sim.pack)
			-- (a forced awakening into a Fighter: the states after this one expect one)
			local forced = table.clone(cfg)
			forced.awakening = table.clone(cfg.awakening)
			forced.awakening.byAge = { { from = 0, p = 1 } }
			local fighter = {}
			for _, c in cfg.awakening.classes or {} do
				if c.id == "fighter" then
					table.insert(fighter, c)
				end
			end
			forced.awakening.classes = fighter
			forced.awakening.rankWeights = { 0, 0, 1, 0, 0, 0 }
			for _, c in cfg.awakening.classes or {} do
				life.flags["class_" .. c.id] = nil
			end
			life.flags.aw_done = nil
			life.flags.reawakened = nil
			life.form = "human"
			life.build = nil
			life.queue = {}
			life.year = math.max(life.year, cfg.firstYear + 3)
			HW.awakening(sim, life, forced)
			h.assert(life.queue[1] ~= nil, "no awakening card queued")
			-- (the way a year shows it: its tokens are filled as it comes up)
			local report = sim.newReport()
			sim:advance(life, report)
			h.pushLife(report)
			h.wait(0.8)
			-- (the reading of the build is in the rest of the card)
			pcall(h.press, "More")
			h.wait(0.4)
			h.quiet()
		end,
		after = function(h)
			h.clearPending()
			hunterLife(h, "hunter_c", "fighter")
		end,
	},
	{
		name = "board",
		note = "Hunter News: the news, incidents near you, your record.",
		pack = "BitLeveling",
		run = function(h)
			h.closeSheets()
			local Board = h.ui("HunterBoard")
			Board.open(overlay(h), function(action, payload)
				return h.call(action, payload)
			end, nil)
			h.wait(0.8)
		end,
	},
	{
		name = "incidents",
		note = "Hunter News, the INCIDENTS tab: each Gate near you with its rank badge and outcome.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.pressText("INCIDENTS"), "no INCIDENTS tab")
			h.wait(0.6)
		end,
	},
	{
		name = "record",
		note = "Hunter News, the RECORD tab: this life's awakening, raids, breaks.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.pressText("RECORD"), "no RECORD tab")
			h.wait(0.6)
		end,
	},
	{
		name = "endings",
		note = "Hunter News, the ENDINGS tab: three found (one of them twice), and how to get to the others.",
		pack = "BitLeveling",
		run = function(h)
			local data = h.session().profile.Data
			States.fatesBefore = data.fates
			local some, n = {}, 0
			for _, f in h.require(h.sharedRoot.Engine.HunterWorld).fatesOf(h.S.sim.pack) do
				if f.canon ~= false and n < 3 then
					n += 1
					some[f.id] = if n == 1 then 2 else 1
				end
			end
			data.fates = some
			h.assert(h.pressText("ENDINGS"), "no ENDINGS tab")
			h.wait(0.6)
			h.assert(h.has("Endings1") and h.has("Endings2"), "no cards of endings")
		end,
		after = function(h)
			h.session().profile.Data.fates = States.fatesBefore
		end,
	},
	{
		name = "market-quiet",
		note = "The Auction House on a quiet server: no other player sells anything, the city's people do. The best for you today with one button, who sells it and why, ENDING SOON, the grid.",
		pack = "BitLeveling",
		run = function(h)
			auctionReady(h)
			local Market = h.ui("MarketUI")
			h.auction = Market.open(overlay(h), function(action, payload)
				return h.call(action, payload)
			end, nil)
			h.wait(1)
			local m = h.auction.market()
			h.assert(m and m.browse and m.browse.total >= 20, "the house is empty on a quiet server")
			h.assert(h.has("Pick"), "nothing is put first for you")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-quiet-grid",
		note = "The same, lower down: every listing a card with what it does for you, who sells it (CITY), its price and clock.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(#h.find("Market"):FindFirstChild("Grid", true):GetChildren() >= 12, "the grid is short")
			marketScroll(h, 720)
		end,
	},
	{
		name = "market-quiet-detail",
		note = "The Auction House, a thing somebody of the city sells: their face, what they do, why they sell it, the price, one big button, OFFER LESS.",
		pack = "BitLeveling",
		run = function(h)
			marketScroll(h, 0)
			h.auction.detail(nil, "weapon")
			h.wait(0.8)
			h.assert(h.has("SellerBox"), "no word of who sells it")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-quiet-offer",
		note = "OFFER LESS: a talk with whoever sells it, three offers.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.auction.offer() ~= nil, "nobody to talk to about a price")
			h.wait(0.6)
			h.assert(h.has("Offer2"), "no offers to make")
			noRawTokens(h, { "Confirm" }, true)
		end,
	},
	{
		name = "market-quiet-answer",
		note = "OFFER LESS, their answer in their own words, and the price now.",
		pack = "BitLeveling",
		run = function(h)
			h.press("Offer2")
			h.wait(1)
			h.assert(h.has("OfferBuy"), "no answer to the offer")
			noRawTokens(h, { "Confirm" }, true)
		end,
	},
	{
		name = "market-quiet-bids",
		note = "An auction of the city's: who is bidding, by name, and yours among them.",
		pack = "BitLeveling",
		run = function(h)
			h.press("OfferLater")
			h.wait(0.3)
			local m = h.auction.market()
			local v = nil
			for _, r in m.browse.ending or {} do
				if r.city and r.mode == "auction" and (r.bids or 0) > 1 and r.minBid * 3 < m.money then
					v = v or r
				end
			end
			h.assert(v ~= nil, "no auction of the city's with bids")
			pcall(h.call, "mkBid", { id = v.id, amount = v.minBid })
			h.wait(0.5)
			h.auction.show(v.id)
			h.wait(0.8)
			h.assert(h.has("Bidders"), "nobody is named among the bids")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-quiet-sell",
		note = "SELL: what you own, what the house pays on the spot, and GET MORE.",
		pack = "BitLeveling",
		run = function(h)
			h.auction.sell(0)
			h.wait(0.6)
			h.assert(h.has("Sell"), "nothing to put up")
			h.assert(h.has("SellsWell") and h.has("Wants"), "nobody says what of yours they'd like")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-quiet-sell-form",
		note = "SELL, one thing picked: who buys it (the city's people bid, or players buy), what it brings, one big button.",
		pack = "BitLeveling",
		run = function(h)
			h.auction.sell(2, "city")
			h.wait(0.6)
			h.assert(h.has("WayCity") and h.has("LetThemBid"), "no way to let the city bid")
			h.assert(h.has("Wants"), "nobody might want it")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-quiet-sale",
		note = "The city bids on what you put up: who, what they say, how much, and what you get.",
		pack = "BitLeveling",
		run = function(h)
			h.press("LetThemBid")
			h.wait(0.8)
			local id = next(h.session().profile.Data.auction.city.sales)
			h.assert(id ~= nil, "it isn't up with the city")
			saleTime(h, id, 60)
			h.auction.show(id)
			h.wait(0.8)
			h.assert(h.has("Bidders"), "nobody bids on it")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-quiet-sale-list",
		note = "MY LISTINGS while the city bids: WATCH, and what you'd get.",
		pack = "BitLeveling",
		run = function(h)
			h.auction.tab("listings")
			h.wait(0.6)
			h.assert(h.has("Watch"), "the sale isn't in MY LISTINGS")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-quiet-sold",
		note = "SOLD: who has it now, what they say, what you got.",
		pack = "BitLeveling",
		run = function(h)
			local id = next(h.session().profile.Data.auction.city.sales)
			h.assert(id ~= nil, "the sale was over too soon")
			saleTime(h, id, 400)
			h.auction.tab("listings")
			h.auction.fresh()
			h.wait(0.8)
			h.assert(h.has("SoldWord"), "no word that it's sold")
			noRawTokens(h, { "Sold" }, true)
		end,
	},
	{
		name = "market-tale",
		note = "Somebody with a story is at the Auction House: the first card on the page, who, one line, LISTEN.",
		pack = "BitLeveling",
		run = function(h)
			pcall(h.press, "SoldOk")
			taleNow(h, "okja")
			h.auction.tab("browse")
			h.auction.fresh()
			h.wait(0.8)
			h.assert(h.has("Tale") and h.has("TaleGo"), "nobody with a story on the page")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-tale-page",
		note = "Their page: the face, what they tell you, one question, three answers, the thing itself under it.",
		pack = "BitLeveling",
		run = function(h)
			h.press("TaleGo")
			h.wait(0.8)
			h.assert(h.has("Talk") and h.has("Answer1") and h.has("Answer3"), "no question, or no answers")
			h.assert(not h.has("Buy"), "it can be bought before you've answered")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-tale-said",
		note = "You promised to keep it: what they say to that, the price they made of it, BUY.",
		pack = "BitLeveling",
		run = function(h)
			h.press("Answer2")
			h.wait(0.8)
			h.assert(h.has("Said") and h.has("Buy"), "no answer to your answer")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-tale-promise",
		note = "SELL, the thing you promised never to sell: it says so before you do.",
		pack = "BitLeveling",
		run = function(h)
			local id = next(taleRow(h))
			local bought = h.call("mkBuy", { id = id, price = taleRow(h)[id].p })
			h.assert(bought and bought.ok, "it can't be bought: " .. tostring(bought and bought.error))
			h.auction.fresh()
			h.auction.sell(0)
			h.wait(0.6)
			local m = h.auction.market()
			local at = nil
			for i, v in m.sellables.weapons do
				at = if v.promise then i else at
			end
			h.assert(at ~= nil, "the sell page forgot the promise")
			h.auction.sell(at, "city")
			h.wait(0.6)
			h.assert(h.has("Promise"), "it doesn't say what you promised")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-tale-family",
		note = "Your mother or father sells something of the family's: a story in the family's color; one answer pays and takes nothing home, and says its price.",
		pack = "BitLeveling",
		run = function(h)
			taleNow(h, "kin")
			h.auction.sell(0)
			h.auction.tab("browse")
			h.auction.fresh()
			h.wait(0.6)
			h.press("TaleGo")
			h.wait(0.8)
			h.assert(h.has("Answer1"), "no answers")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-tale-given",
		note = "You paid and took nothing home: the last thing they say.",
		pack = "BitLeveling",
		run = function(h)
			h.press("Answer1")
			h.wait(0.5)
			h.press("ConfirmButton")
			h.wait(0.8)
			h.assert(h.has("SaidPanel"), "they say nothing")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-tale-lost",
		note = "A farewell: the family of somebody you lost has what they left. Silver, slow, nothing flashes.",
		pack = "BitLeveling",
		run = function(h)
			h.press("SaidOk")
			local life = h.serverLife()
			local gone = nil
			for _, r in life.relations do
				if r.alive and r.userId == nil and (r.kind == "friend" or r.kind == "rival" or r.kind == "mentor" or r.kind == "acquaintance") then
					gone = gone or r
				end
			end
			h.assert(gone ~= nil, "nobody to lose in this life")
			gone.alive, gone.bond, gone.rank = false, 88, math.max(2, gone.rank or 0)
			for _, c in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
				gone.class = if life.flags["class_" .. c] then c else gone.class
			end
			taleNow(h, "lost")
			h.auction.tab("browse")
			h.auction.fresh()
			h.wait(0.6)
			h.press("TaleGo")
			h.wait(0.8)
			h.assert(h.has("Answer3"), "no answers")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market",
		note = "The Auction House, BROWSE: other Hunters' listings (an enchanted Shiny with bids, fixed prices, crystals, cores) and yours, the city's people, filters, timers.",
		pack = "BitLeveling",
		run = function(h)
			auctionReady(h)
			pcall(h.press, "SoldOk")
			auctionSeed(h)
			-- yours: an auction and a fixed price; a bid you lead, a bid that's beaten, a buy
			pcall(h.call, "mkSell", { item = { kind = "weapon", gear = "w_warlord_blade_3_s" }, mode = "auction", price = 240, buyout = 900, hours = 24 })
			h.wait(2.2)
			pcall(h.call, "mkSell", { item = { kind = "weapon", gear = "w_thousand_cut_2+infuse_lightning2+keen3" }, mode = "fixed", price = 5200, hours = 48 })
			h.wait(2.2)
			pcall(h.call, "mkBid", { id = "Lrig0005", amount = 130 })
			h.wait(2.2)
			pcall(h.call, "mkBid", { id = "Lrig0004", amount = 1000 })
			h.wait(2.2)
			auctionOutbid(h, "Lrig0004", 1100)
			h.wait(2.2)
			pcall(h.call, "mkBuy", { id = "Lrig0002" })
			h.wait(2.5)
			local Market = h.ui("MarketUI")
			h.auction = Market.open(overlay(h), function(action, payload)
				return h.call(action, payload)
			end, nil)
			h.wait(0.8)
		end,
	},
	{
		name = "market-detail",
		note = "The Auction House, a listing's DETAIL: the enchanted Shiny large and turning, its price and clock, COMPARED with the weapon in your hand (green better, red worse), its enchants explained, its bids as a chart.",
		pack = "BitLeveling",
		run = function(h)
			h.auction.detail()
			h.wait(0.6)
			h.assert(h.find("Detail") ~= nil, "no detail view")
			h.assert(h.find("Compare") ~= nil, "no compare")
		end,
	},
	{
		name = "market-detail-more",
		note = "The detail, further down: the compare against your weapon, its enchants, its bid chart.",
		pack = "BitLeveling",
		run = function(h)
			local market = h.find("Market")
			local scroll = market and market:FindFirstChild("Body", true)
			if scroll then
				scroll.CanvasPosition = Vector2.new(0, 420)
			end
			h.wait(0.3)
		end,
	},
	{
		name = "market-buy",
		note = "The Auction House: BUY IT NOW, the confirmation: the item, what you get, what you pay (no fee for you), your money after.",
		pack = "BitLeveling",
		run = function(h)
			h.auction.tab("browse")
			h.wait(0.2)
			h.auction.buy()
			h.wait(0.4)
			h.assert(h.find("Confirm") ~= nil, "no confirmation")
		end,
	},
	{
		name = "market-bought",
		note = "The Auction House: the moment it's yours, before it flies into your stash.",
		pack = "BitLeveling",
		run = function(h)
			h.press("Back")
			h.wait(0.2)
			h.auction.bought()
			h.wait(0.4)
			h.assert(h.find("Bought") ~= nil, "no bought moment")
		end,
	},
	{
		name = "market-list",
		note = "The Auction House, BROWSE as a LIST: each listing a row with a small model, its price, its timer, BID and BUY.",
		pack = "BitLeveling",
		run = function(h)
			local bought = h.find("Bought")
			if bought then
				bought:Destroy()
			end
			h.auction.view("list")
			h.wait(0.4)
		end,
	},
	{
		name = "market-bid",
		note = "The Auction House: PLACE A BID on an enchanted Shiny, the least you can bid filled in.",
		pack = "BitLeveling",
		run = function(h)
			h.auction.view("grid")
			h.auction.bid()
			h.wait(0.4)
			h.assert(h.find("BidBox") ~= nil, "no bid box")
		end,
	},
	{
		name = "market-sell",
		note = "The Auction House, SELL: a weapon put up for auction: start, buyout, 12/24/48 hours, the suggestion, the deposit and the fee.",
		pack = "BitLeveling",
		run = function(h)
			h.press("Back")
			h.wait(0.2)
			h.auction.sell(2, "auction")
			h.wait(0.4)
		end,
	},
	{
		name = "market-listings",
		note = "The Auction House, MY LISTINGS: your auction and your fixed price, their timers, TAKE BACK.",
		pack = "BitLeveling",
		run = function(h)
			h.auction.tab("listings")
			h.wait(0.4)
		end,
	},
	{
		name = "market-offer",
		note = "MY LISTINGS, somebody of the city wants what you have up for players: their face, their price, SELL or No thanks.",
		pack = "BitLeveling",
		run = function(h)
			local data = h.session().profile.Data
			local city = h.S.AuctionHouse.city
			for id, r in data.auction.city.asks do
				if not r.w then
					r.nx = 0
				end
			end
			data.auction.city.askAt = nil
			h.S.AuctionHouse.step()
			h.wait(0.3)
			h.auction.fresh()
			h.wait(0.6)
			h.assert(city ~= nil and h.has("Ask"), "nobody asks about it")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-bids",
		note = "The Auction House, MY BIDS: one you lead, one you were outbid on (RAISE).",
		pack = "BitLeveling",
		run = function(h)
			h.auction.tab("bids")
			h.wait(0.4)
		end,
	},
	{
		name = "market-history",
		note = "The Auction House, HISTORY: what you won, what came back.",
		pack = "BitLeveling",
		run = function(h)
			h.auction.tab("history")
			h.wait(0.4)
		end,
	},
	{
		name = "market-wearables",
		note = "The Auction House, BROWSE by WEARABLES: other Hunters' rings, masks, mantles and torcs, each turning on a little stand in its rarity's color, with its slot, grade and set.",
		pack = "BitLeveling",
		run = function(h)
			h.auction.tab("browse")
			h.wait(0.3)
			h.auction.filter("kind", "accessory")
			h.wait(1.2)
			-- a wearable's card shows, and nothing in the house reads {token} or nil
			local market = h.find("Market")
			local scroll = market and market:FindFirstChild("Body", true)
			if scroll then
				scroll.CanvasPosition = Vector2.new(0, 0)
			end
			local found = false
			for _, d in (market and market:GetDescendants()) or {} do
				if (d:IsA("TextLabel") or d:IsA("TextButton")) and (string.find(d.Text, "Starlit Signet", 1, true) or string.find(d.Text, "Tattered Mantle", 1, true)) then
					found = true
				end
			end
			h.assert(found, "no wearable listing shows")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-wearable-detail",
		note = "A wearable's DETAIL: a B-grade ring of the Starlit set turning on its stand, its slot, grade, rarity and class, what it gives, its set, the build it belongs to, its price and bids.",
		pack = "BitLeveling",
		run = function(h)
			h.auction.detail(nil, "wr_starlit_signet")
			h.wait(0.8)
			h.assert(h.find("Detail") ~= nil, "no detail view")
			h.assert(h.find("Slot") ~= nil, "no slot chip")
			h.assert(h.find("Compare") ~= nil, "no compare")
			h.assert(h.find("SetBox") ~= nil, "no set")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-wearable-detail-more",
		note = "The wearable's detail, further down: its numbers against the weaker of the two rings you wear (green better, red worse), its set's bonuses and which pieces you own.",
		pack = "BitLeveling",
		run = function(h)
			local market = h.find("Market")
			local scroll = market and market:FindFirstChild("Body", true)
			if scroll then
				scroll.CanvasPosition = Vector2.new(0, 420)
			end
			h.wait(0.3)
		end,
	},
	{
		name = "market-wearable-bought",
		note = "The Auction House: the moment a wearable is yours, before it flies into your wardrobe.",
		pack = "BitLeveling",
		run = function(h)
			h.press("DetailBack")
			h.wait(0.2)
			h.auction.bought(nil, nil, "wr_lich_s_tattered_mantle")
			h.wait(0.5)
			h.assert(h.find("Bought") ~= nil, "no bought moment")
			noRawTokens(h, { "Bought" }, true)
		end,
	},
	{
		name = "market-sell-wearables",
		note = "The Auction House, SELL: the WEARABLES between your weapons and your materials, the wardrobe's first, then what you wear (WORN: selling it takes it off).",
		pack = "BitLeveling",
		run = function(h)
			local bought = h.find("Bought")
			if bought then
				bought:Destroy()
			end
			h.auction.filter("kind", nil)
			h.wait(0.4)
			h.auction.sell(0)
			h.wait(0.6)
			local market = h.find("Market")
			local scroll = market and market:FindFirstChild("Body", true)
			local headWord = market and market:FindFirstChild("WearHeading", true)
			h.assert(headWord ~= nil, "no WEARABLES section on the SELL tab")
			h.assert(h.find("SellWear1") ~= nil, "no wearable to sell")
			if scroll and headWord then
				local ok = pcall(function()
					-- (the heading a little under the top: the drawn page sets its rows a little
					-- taller than the rig's own layout does, more so on a wide screen)
					local dy = headWord.AbsolutePosition.Y - scroll.AbsolutePosition.Y
					scroll.CanvasPosition = Vector2.new(0, math.max(0, scroll.CanvasPosition.Y + dy - 16 - scroll.AbsoluteSize.Y * 0.18))
				end)
				if not ok then
					scroll.CanvasPosition = Vector2.new(0, 520)
				end
			end
			h.wait(0.3)
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-sell-wearable",
		note = "The Auction House, SELL: a worn ring put up at a fixed price (it says it's worn), the suggestion, the deposit and the fee.",
		pack = "BitLeveling",
		run = function(h)
			h.auction.sell(1, "fixed", "wr_nightveil_ring")
			h.wait(0.6)
			h.assert(h.find("SellHead") ~= nil, "no sell form")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "market-sell-wearable-confirm",
		note = "LIST IT? for a worn ring: what it is, the deposit now, and that it comes off when it's listed.",
		pack = "BitLeveling",
		run = function(h)
			h.press("Review")
			h.wait(0.4)
			-- (the form's piece stays on its stand behind the confirmation: the confirm shows a copy)
			local models = 0
			local market = h.realPlayerGui:FindFirstChild("Market", true)
			for _, name in { "SellHead", "Confirm" } do
				local box = market and market:FindFirstChild(name, true)
				local vp = box and box:FindFirstChild("View", true)
				if vp and vp:FindFirstChildOfClass("Model") then
					models += 1
				end
			end
			h.assert(models == 2, "the wearable's model is in " .. models .. " of the form and the confirmation")
			h.assert(h.find("Confirm") ~= nil, "no confirmation")
			noRawTokens(h, { "Confirm" }, true)
		end,
	},
	{
		name = "market-nothing",
		note = "The Auction House, BROWSE with filters nothing matches (a minimum price past anything listed): it says so, and how to see everything again.",
		pack = "BitLeveling",
		run = function(h)
			pcall(h.press, "Back")
			h.auction.tab("browse")
			h.wait(0.3)
			h.auction.filter("kind", "weapon")
			h.wait(0.6)
			h.auction.filter("min", 99999999)
			h.wait(1.2)
			h.assert(h.findText("Nothing for sale matches that") ~= nil, "no word for a search that found nothing")
			noRawTokens(h, { "Market" }, true)
		end,
	},
	{
		name = "forge",
		note = "The Forge (v0.20): an S-grade Shiny ★★★ with three enchants in hand, its numbers, FORGE, its slots, and an enchant picked for the free one.",
		pack = "BitLeveling",
		run = function(h)
			pcall(function()
				h.ui("MarketUI").close()
			end)
			-- (a boss fight still open from earlier states ends here: the Forge is a calm screen)
			local life0 = h.serverLife()
			if life0 then
				life0.battle, life0.battleWith, life0.pending, life0.run = nil, nil, nil, nil
				h.pushLife()
			end
			for p in h.S.sessions do
				h.S.pushTo(p, { battle = false })
			end
			h.wait(0.4)
			pcall(function()
				for _, name in { "BattleView", "FightView" } do
					local bv = h.find(name)
					if bv then
						bv.Visible = false
					end
				end
			end)
			-- a rich Hunter with materials, and a weapon worth enchanting
			pcall(h.admin, { op = "gear", id = "w_twin_comets_3_s" })
			pcall(h.admin, { op = "gear", id = "w_galestring_2" })
			local life = h.serverLife()
			h.assert(life ~= nil, "no life")
			life.money = 2500000
			life.mats = { crystals = 6000, cores = { 4, 6, 8, 10, 12, 30 } }
			-- (a travelling smith's scroll: the Forge works here)
			life.estate = life.estate or {}
			life.estate.smithUntil = os.time() + 1e6
			pcall(h.admin, { op = "gear", id = "w_twin_comets_3_s" })
			local id = "w_twin_comets_3_s"
			for _, step in { { "fgEnchant", "keen" }, { "fgRaise", "keen" }, { "fgRaise", "keen" }, { "fgEnchant", "infuse_lightning" }, { "fgEnchant", "bane_dragons" }, { "fgRaise", "bane" } } do
				local payload = if step[1] == "fgEnchant" then { gear = id, key = step[2] } else { gear = id, enchant = step[2] }
				local res = h.call(step[1], payload)
				if res and res.ok and res.gear then
					id = res.gear
				end
				h.wait(0.3)
			end
			h.pushLife()
			-- (the server allows eight requests a second)
			h.wait(1.2)
			local Forge = h.ui("ForgeUI")
			local handle = Forge.open(overlay(h), function(action, payload)
				return h.call(action, payload)
			end, nil)
			h.wait(0.8)
			if handle then
				handle.select(id)
			end
			h.forgeHandle = handle
			h.wait(1)
			h.assert(h.has("Forge"), "the Forge didn't open")
		end,
	},
	{
		name = "forge-strike",
		note = "The Forge, a star being struck: the weapon hot on the anvil, the hammer coming down, the ring closing on the spot.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Do"), "no button to forge the star")
			h.wait(2.1)
			h.assert(h.find("StrikeHere") ~= nil, "no show")
		end,
	},
	{
		name = "forge-enchant",
		note = "The Forge, ENCHANT: the weapon over the circle, a stone in each socket, and the one picked with what it gives next.",
		pack = "BitLeveling",
		run = function(h)
			h.press("SkipAct")
			h.wait(1.4)
			h.forgeHandle.tab("enchant")
			h.forgeHandle.socket(1)
			h.wait(1)
		end,
	},
	{
		name = "forge-pick",
		note = "The Forge, ENCHANT: a free socket, the family of great enchants, one picked: what it does, its price, what it costs.",
		pack = "BitLeveling",
		run = function(h)
			h.forgeHandle.socket(5)
			h.forgeHandle.pick("redtithe")
			h.wait(0.8)
		end,
	},
	{
		name = "forge-bind",
		note = "The Forge, a stone coming down into its socket and its light running up into the blade.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Do"), "no button to set it")
			h.wait(1.3)
		end,
	},
	{
		name = "forge-shop",
		note = "The Forge, SHOP: weapons as pictures, the one picked on the anvil and compared with yours.",
		pack = "BitLeveling",
		run = function(h)
			h.press("SkipAct")
			h.wait(1.2)
			h.forgeHandle.tab("buy")
			local v = h.call("fgOpen", {})
			local shop = v and v.forge and v.forge.shop or {}
			local row = nil
			for _, r in shop do
				if r.class == v.forge.class and (not row or (r.rank or 0) > (row.rank or 0)) then
					row = r
				end
			end
			row = row or shop[#shop]
			if row then
				h.forgeHandle.pick("buy", row.id)
			end
			h.wait(1)
		end,
	},
	{
		name = "forge-craft",
		note = "The Forge, CRAFT: your mana crystals by kind and grade with REFINE, parts, your scrolls with USE, and every recipe with what it needs and what's missing.",
		pack = "BitLeveling",
		run = function(h)
			local life = h.serverLife()
			h.assert(life ~= nil, "no life")
			local C = h.S.sim.pack.estate.Crafting
			for i, k in C.KINDS do
				C.gain(life, k, 1, 3 + i)
				C.gain(life, k, 3, 9 - i)
				C.gain(life, k, 5, i)
			end
			C.addPart(life, "paper", 3)
			C.addPart(life, "ink", 4)
			C.giveScroll(life, "sc_mend", 2)
			C.giveScroll(life, "sc_escape", 1)
			C.giveScroll(life, "sc_art_mage", 1)
			h.assert(h.press("Tab_craft"), "no CRAFT tab")
			h.wait(1.2)
			h.assert(h.find("CraftsLeft") ~= nil, "the CRAFT tab didn't draw")
		end,
	},
	{
		name = "forge-rules",
		note = "The Forge, HOW IT WORKS: certain steps, slots, levels, materials, the market's fee.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_help"), "no HELP tab")
			h.wait(0.4)
		end,
		after = function(h)
			pcall(function()
				h.ui("ForgeUI").close()
			end)
		end,
	},
	{
		name = "association",
		note = "The Hunter Association, STANDING: the tier and what it gives (levy, permits, legal cover, pension), strikes and fines, the branch and its head, medals, the tiers.",
		pack = "BitLeveling",
		run = function(h)
			local life = h.serverLife()
			h.assert(life ~= nil, "no life")
			local A = h.S.sim.pack.estate.Association
			life.flags.licensed = true
			A.merit(life, 180)
			A.earn(life, 2400)
			for _ = 1, 12 do
				A.kill(life, 3)
			end
			local bag = h.S.sim.pack.estate.Crafting.bag(life)
			bag.ember[1] += 4
			bag.frost[1] += 2
			bag.storm[2] += 1
			h.pushLife()
			h.wait(1.2)
			local UI = h.ui("AssociationUI")
			UI.open(overlay(h), function(action, payload)
				return h.call(action, payload)
			end, nil)
			h.wait(1.2)
			h.assert(h.has("Association"), "the Association screen didn't open")
			h.assert(h.findText("WHAT YOUR STANDING GIVES") ~= nil, "no standing")
		end,
	},
	{
		name = "association-desk",
		note = "The Hunter Association, DESK: Gate permits by rank with their fees, the license, fines, bounty slips to hand in.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_desk"), "no DESK tab")
			h.wait(0.5)
			h.assert(h.findText("GATE PERMITS") ~= nil, "no permits")
		end,
	},
	{
		name = "association-exchange",
		note = "The Hunter Association, EXCHANGE: this year's crystal prices (up or down), BUY and SELL, and the appraisal of monster cores.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_exchange"), "no EXCHANGE tab")
			h.wait(0.5)
			h.assert(h.findText("THE CRYSTAL EXCHANGE") ~= nil, "no exchange")
		end,
	},
	{
		name = "association-quests",
		note = "The Hunter Association, QUESTS: this year's crystal quests, what each pays, and what you still need.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_quests"), "no QUESTS tab")
			h.wait(0.5)
			h.assert(h.findText("CRYSTAL QUESTS") ~= nil, "no quests")
		end,
	},
	{
		name = "association-jobs",
		note = "The Hunter Association, JOBS: the missions board, a card for each job, what it pays, and the ones a later license opens.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_jobs"), "no JOBS tab")
			h.wait(0.8)
			h.assert(h.has("Take"), "no job to take")
		end,
	},
	{
		name = "association-licences",
		note = "The Hunter Association, JOBS, Licenses: the exams, how near your reputation is, and what each opens.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Part_exams"), "no Licenses part")
			h.wait(0.5)
		end,
	},
	{
		name = "association-sponsors",
		note = "The Hunter Association, JOBS, Sponsors: who pays you to wear their name, and the Hunter you can hire.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Part_sponsors"), "no Sponsors part")
			h.wait(0.5)
		end,
	},
	{
		name = "association-tiers",
		note = "The Hunter Association, STANDING with its more opened: the tiers, the branch and its rule.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_standing"), "no STANDING tab")
			h.wait(0.4)
			h.assert(h.press("More"), "no more")
			h.wait(0.5)
			h.assert(h.findText("THE TIERS") ~= nil, "no tiers")
			local win = h.realPlayerGui:FindFirstChild("UiShotOverlay"):FindFirstChild("Association")
			win.Body.CanvasPosition = Vector2.new(0, 760)
		end,
		after = function(h)
			pcall(function()
				h.ui("AssociationUI").close()
			end)
		end,
	},
	{
		name = "places",
		note = "MY PLACES: who is waiting, home, and the three lanes with every building as a picture, yours lit.",
		pack = "BitLeveling",
		run = function(h)
			local life = h.serverLife()
			h.assert(life ~= nil, "no life")
			local As = h.S.sim.pack.estate.Assets
			life.age = math.max(life.age or 0, 24)
			life.money = 52000
			local e = As.state(life)
			e.owned.training_hall = { tier = 2 }
			e.owned.cafe = { tier = 2 }
			e.owned.warehouse = { tier = 1 }
			e.owned.clinic = { tier = 2 }
			e.relics.deep_heart = true
			e.lastYear = { age = life.age, income = 130, upkeep = 85, net = 45 }
			As.sync(life)
			h.pushLife()
			h.wait(1.2)
			e.owned.cafe.calls, e.owned.cafe.trouble = { 1, 2 }, 1
			local UI = h.ui("PlacesUI")
			UI.open(overlay(h), function(action, payload)
				return h.call(action, payload)
			end, nil)
			h.wait(1.2)
			h.assert(h.has("Places"), "MY PLACES didn't open")
			h.assert(h.findText("WAITING FOR YOU") ~= nil and h.has("Lot_cafe") and h.has("Lot_guild_tower"), "no waiting list, or no streets")
		end,
	},
	{
		name = "places-one",
		note = "MY PLACES, one place: its picture and address, GO THERE, trouble, who is waiting with two answers each, this year's decision.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Lot_cafe"), "the cafe can't be pressed")
			h.wait(0.5)
			h.assert(h.has("Step_1") and h.has("Step_2"), "its steps don't stand side by side")
			h.assert(h.has("GoThere") and h.has("Fix") and h.has("Answer_1a") and h.has("Plan_high"), "something is missing on its page")
		end,
	},
	{
		name = "places-show",
		note = "MY PLACES, ON SHOW: what can stand on a set spot: your weapons, trophies and furniture.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Part_show"), "no ON SHOW")
			h.wait(0.3)
			h.assert(h.press("Spot_1"), "no spot")
			h.wait(0.3)
			h.assert(h.has("Item_f_plant"), "nothing to put there")
		end,
	},
	{
		name = "places-buy",
		note = "MY PLACES, a building you don't own: its picture, what it gives, its price and one button.",
		pack = "BitLeveling",
		run = function(h)
			h.press("Back")
			h.wait(0.2)
			h.press("Back")
			h.wait(0.3)
			h.assert(h.press("Lot_guild_tower"), "no guild tower on Crest Lane")
			h.wait(0.5)
			h.assert(h.has("Buy"), "no button to buy it")
		end,
	},
	{
		name = "places-home",
		note = "MY PLACES, a house you could buy: its street side, what it has, what you pay, and one button. (MY HOME leads to your rooms and the other homes.)",
		pack = "BitLeveling",
		run = function(h)
			h.press("Back")
			h.wait(0.3)
			h.assert(h.press("Lot_home_townhouse"), "no townhouse on Cedar Hill")
			h.wait(0.5)
			h.assert(h.has("MoveIn") and h.find("PlaceName").Text ~= "Rented Room", "no way to buy it, or your own home's name on it")
			h.press("Never")
			h.wait(0.3)
			h.assert(h.has("AddRoom") and h.has("House_home_estate"), "no rooms to add, or no other homes")
			h.press("House_home_townhouse")
			h.wait(0.3)
			h.assert(h.has("MoveIn"), "a home in the list doesn't open")
		end,
	},
	{
		name = "places-living",
		note = "MY PLACES, home, BUILDING: what living here gives you, a line each, and what the next home up would make of it.",
		pack = "BitLeveling",
		run = function(h)
			h.press("Never")
			h.wait(0.3)
			h.assert(h.has("Gives_rest") and h.has("Gives_family") and h.has("Gives_stats"), "what a home gives isn't said")
			local at = h.find("Gives_rest")
			local list = at.Parent
			while list and not list:IsA("ScrollingFrame") do
				at, list = list, list.Parent
			end
			-- (nothing scrolls in here: what stands above it steps aside)
			for _, ch in list:GetChildren() do
				if ch:IsA("GuiObject") and ch.LayoutOrder < at.LayoutOrder - 1 then
					ch.Visible = false
				end
			end
			h.wait(0.2)
		end,
	},
	{
		name = "places-look",
		note = "MY PLACES, home, BUILDING: the three steps of doing it up, and the colors of the whole house.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.has("AddFinish") and h.has("Look_night"), "no way to do the home up, or no colors")
			h.assert(h.press("Look_dojo"), "a color doesn't answer")
			h.wait(0.5)
			local at = h.find("Finish_1")
			local list = at.Parent
			while list and not list:IsA("ScrollingFrame") do
				at, list = list, list.Parent
			end
			-- (nothing scrolls in here: what stands above it steps aside)
			for _, ch in list:GetChildren() do
				if ch:IsA("GuiObject") and ch.LayoutOrder < at.LayoutOrder - 1 then
					ch.Visible = false
				end
			end
			h.wait(0.2)
		end,
	},
	{
		name = "places-auction",
		note = "MY PLACES, AUCTION: the Association's grand auction, this year's relic and its gear, each with its picture and its price.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_auction"), "no AUCTION tab")
			h.wait(0.5)
			h.assert(h.findText("THIS YEAR'S RELIC") ~= nil and h.has("Lot"), "no auction")
		end,
		after = function(h)
			pcall(function()
				h.ui("PlacesUI").close()
			end)
		end,
	},
	{
		name = "places-sheet",
		note = "Every business at its steps, side by side, as MY PLACES draws them (client/UI/PlacesUI.picture): each told apart at a glance, each step bigger than the last.",
		pack = "BitLeveling",
		run = function(h)
			local UI = h.ui("PlacesUI")
			local PL = h.require(h.sharedRoot.Hunter.PlaceLook)
			local As = h.S.sim.pack.estate.Assets
			local gui = overlay(h)
			local I, C3, F2 = h.roblox.Instance, h.roblox.Color3, h.roblox.Font
			local back = h.wrap(I.new("Frame"))
			back.Size, back.BackgroundColor3, back.ZIndex, back.Parent = UDim2.fromScale(1, 1), C3.fromRGB(24, 27, 34), 1, gui
			local _ = F2
			local names = {}
			for _, a in As.LIST do
				names[a.id] = a
			end
			local wide, high, col, row = 150, 108, 0, 0
			for _, id in { "cafe", "gear_shop", "workshop", "crystal_firm", "clinic", "studio", "warehouse", "refinery", "private_gate", "aircraft", "island", "guards", "training_hall", "lab", "academy", "guild_tower", "holdings", "home_estate" } do
				local n = math.min(3, #PL.HEIGHT[id])
				if id ~= "home_estate" then
					for t = 1, n do
						local f = h.wrap(I.new("Frame"))
						f.Position, f.Size = UDim2.fromOffset(12 + col * (wide * 3 + 22) + (t - 1) * (wide + 2), 58 + row * (high + 30)), UDim2.fromOffset(wide, high)
						f.BorderSizePixel, f.ClipsDescendants, f.ZIndex, f.Parent = 0, true, 2, back
						UI.sky(f)
						UI.picture(f, id, t, "lite", 3, wide / high, #PL.HEIGHT[id])
						local no = h.wrap(I.new("TextLabel"))
						no.BackgroundTransparency, no.Position, no.Size, no.Text, no.TextSize, no.TextColor3, no.ZIndex, no.Parent = 1, UDim2.fromOffset(6, 2), UDim2.fromOffset(20, 18), tostring(t), 14, C3.fromRGB(255, 255, 255), 5, f
					end
					local l = h.wrap(I.new("TextLabel"))
					l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromOffset(12 + col * (wide * 3 + 22), 58 + row * (high + 30) + high + 2), UDim2.fromOffset(wide * 3, 18)
					l.Text, l.TextSize, l.TextColor3, l.ZIndex, l.Parent = (names[id] and names[id].name or id) .. (if #PL.HEIGHT[id] > n then "  (and a fourth step)" else ""), 13, C3.fromRGB(230, 232, 238), 4, back
					l.TextXAlignment = Enum.TextXAlignment.Left
					col += 1
					if col == 3 then
						col, row = 0, row + 1
					end
				end
			end
			h.wait(0.4)
		end,
	},
	{
		name = "home-board",
		note = "The UPGRADE board in a home (server/HunterLive/Homes.dressBoard): its page for each house, as big as a player reads it close by.",
		pack = "BitLeveling",
		run = function(h)
			local Homes = h.require(h.serverRoot.HunterLive.Homes)
			local cash = h.S.sim.pack.estate.Assets.cash
			local gui = overlay(h)
			local wall = h.wrap(h.roblox.Instance.new("Frame"))
			wall.BackgroundColor3, wall.BorderSizePixel, wall.Size = h.roblox.Color3.fromRGB(70, 62, 54), 0, UDim2.fromScale(1, 1)
			wall.Parent = gui
			local names = h.S.sim.pack.homes
			local at = 0
			local function make(class)
				return h.wrap(h.roblox.Instance.new(class))
			end
			for _, id in names.order do
				local def = names[id]
				local room = make("Model")
				local face = make("Part")
				face.Parent = room
				Homes.dressBoard({ board = face, boardAt = h.roblox.CFrame.new() }, { title = def.name, line = cash(def.price), adds = def.adds }, id)
				local page = make("Frame")
				local k = 0.72
				page.BackgroundColor3, page.BorderSizePixel = h.roblox.Color3.fromRGB(232, 224, 206), 0
				page.Position, page.Size = UDim2.fromOffset(40 + (at % 4) * 290, 20 + math.floor(at / 4) * 380), UDim2.fromOffset(350 * k, 500 * k)
				page.Parent = gui
				for _, l in face:FindFirstChildOfClass("SurfaceGui"):GetChildren() do
					local label = make("TextLabel")
					label.BackgroundTransparency, label.Text, label.TextColor3, label.Font, label.TextXAlignment = 1, l.Text, l.TextColor3, l.Font, l.TextXAlignment
					label.TextSize = math.floor(l.TextSize * k)
					label.Position = UDim2.fromOffset(l.Position.X.Offset * k, l.Position.Y.Offset * k)
					label.Size = UDim2.fromOffset(l.Size.X.Offset * k, l.Size.Y.Offset * k)
					h.assert(l.Position.Y.Offset + l.Size.Y.Offset <= 500, id .. ": its words run off the page")
					label.Parent = page
				end
				at += 1
			end
			h.wait(0.2)
		end,
	},
	-- THE HUNTER'S JOURNEY (Games/BitLeveling/Journey.luau; client/UI/Journal and LegacyBook): a
	-- C-rank Hunter partway through the Journal, two quests ready (one a choice), the claim's
	-- moment, the side quests, the house's legacy, and the Legacy book of a Renowned house
	{
		name = "journal",
		note = "The Hunter's Journal, MAIN: quests ready to claim (a choice of three), quests in progress with their goals as bars, rewards as chips and tiles, what's coming up.",
		pack = "BitLeveling",
		run = function(h)
			local S = h.S
			local life0 = h.serverLife()
			h.assert(life0 ~= nil, "no life")
			life0.battle, life0.battleWith, life0.pending, life0.run = nil, nil, nil, nil
			-- (a C-rank Hunter already, after the Forge's states: the form step says so, harmlessly)
			pcall(hunterLife, h, "hunter_c", "fighter")
			for _, f in { "class_fighter", "aw_done", "licensed" } do
				pcall(h.admin, { op = "flag", id = f })
			end
			local life = h.serverLife()
			local J = S.Content.journey
			h.assert(J ~= nil, "no Journey in the pack")
			J.check(S.sim, life, nil)
			local jr = J.state(life)
			-- a life partway through: the youth and licence pages done, the C-rank trial's last two
			-- ready (one a choice), the guild's first page in progress
			for _, id in { "m_y_page", "m_y_news", "m_y_class", "m_y_runner", "m_y_friend", "m_y_drills", "m_y_strong", "m_y_adult", "m_l_licence", "m_l_first", "m_l_party", "m_t1_1", "m_t1_2", "m_t2_1", "m_t2_2", "m_t3_1", "s_p_circle", "s_w_loot1", "s_b_5", "s_m_10" } do
				jr.st[id] = "c"
				jr.at[id] = 18 + (#id % 6)
			end
			jr.st.m_t3_2 = "r"
			jr.st.m_t3_3 = "r"
			jr.new.m_t3_3 = true
			jr.titles["Gate Rookie"] = 19
			jr.titles["Dungeon Regular"] = 22
			jr.title = "Dungeon Regular"
			jr.relics.full_vial = 20
			J.check(S.sim, life, nil)
			jr.st.m_t3_2 = "r"
			jr.st.m_t3_3 = "r"
			h.pushLife()
			h.wait(1.2)
			local Journal = h.ui("Journal")
			Journal.open(overlay(h), function(action, payload)
				return h.call(action, payload)
			end, { tab = "main" })
			h.wait(0.8)
			h.assert(h.has("Journal"), "the Journal didn't open")
			h.assert(h.has("Claim"), "no CLAIM on a ready quest")
		end,
	},
	{
		name = "journal-claim",
		note = "The Journal: a quest claimed (its stamp, what it gave, a relic's tile).",
		pack = "BitLeveling",
		run = function(h)
			h.wait(0.5)
			h.assert(h.press("Claim"), "no CLAIM to press")
			h.wait(1)
			h.assert(h.has("ClaimMoment"), "no claim moment")
		end,
	},
	{
		name = "journal-side",
		note = "The Journal, SIDE: the arcs as filters, side quests ready and in progress.",
		pack = "BitLeveling",
		run = function(h)
			h.press("Continue")
			h.wait(0.5)
			h.assert(h.press("Tab_side"), "no SIDE tab")
			h.wait(0.5)
		end,
	},
	{
		name = "journal-claim-all",
		note = "The Journal, SIDE: CLAIM ALL pressed, what all of them gave together.",
		pack = "BitLeveling",
		run = function(h)
			if not h.has("ClaimAll") then
				-- (a life with fewer than two done: two more of its side quests are)
				local jr, n = h.S.Content.journey.state(h.serverLife()), 0
				for id, st in jr.st do
					if st == "a" and string.sub(id, 1, 2) == "s_" and n < 2 then
						jr.st[id] = "r"
						n += 1
					end
				end
				h.ui("Journal").open(overlay(h), function(action, payload)
					return h.call(action, payload)
				end, { tab = "side" })
				h.wait(0.8)
			end
			h.assert(h.press("ClaimAll"), "no CLAIM ALL")
			h.wait(1)
			h.assert(h.has("ClaimMoment"), "no claim moment")
		end,
		after = function(h)
			h.press("Continue")
			h.wait(0.4)
		end,
	},
	{
		name = "journal-legacy",
		note = "The Journal, LEGACY: the house's standing, the next life's start, the collection at a glance, this life's titles and relics.",
		pack = "BitLeveling",
		run = function(h)
			local S = h.S
			local life = h.serverLife()
			local data = h.session().profile.Data
			local L = S.Content.legacy
			local C = L.Collection
			local lg = L.state(data)
			local house = L.house(lg, life.last)
			house.renown = 240
			house.lives = 3
			house.best = 4
			house.vault = { { base = "jr_licence_blade", stars = 1, from = "Ha-eun" }, { base = "jr_tollgate_halberd", stars = 2, from = "Do-yun" }, { base = "jr_houseguard_katana", stars = 2, from = "Seo-yeon" } }
			lg.lives = 3
			lg.quests = 74
			for _, id in { "perk_early_drills", "perk_hunter_blood", "perk_family_savings", "perk_archive_key" } do
				lg.perks[id] = true
			end
			lg.pick.perks = { "perk_hunter_blood" }
			lg.pick.heirloom = 3
			for i, r in L.RECORDS do
				if i % 3 == 1 then
					lg.records[r.id] = 1
				end
			end
			local b = C.book(lg)
			for _, s in C.sections(S.Content) do
				for i, e in s.entries do
					if i % 3 == 1 then
						b[s.id][e.id] = if e.of then 5 else true -- (a set of five: which pieces, as bits)
					end
				end
			end
			h.assert(h.press("Tab_legacy"), "no LEGACY tab")
			h.wait(0.3)
			-- (the Journal reads the legacy when it opens: open it again)
			local Journal = h.ui("Journal")
			Journal.open(overlay(h), function(action, payload)
				return h.call(action, payload)
			end, { tab = "legacy", openBook = function() end })
			h.wait(0.6)
		end,
		after = function(h)
			pcall(function()
				h.ui("Journal").close()
			end)
		end,
	},
	{
		name = "legacy-book",
		note = "The Legacy book, HOUSE: renown and the tier ladder, the next life's perks, the heirloom from the vault, the birthplace.",
		pack = "BitLeveling",
		run = function(h)
			h.wait(1.2)
			local Book = h.ui("LegacyBook")
			Book.open(overlay(h), function(action, payload)
				return h.call(action, payload)
			end, { tab = "house" })
			h.wait(0.6)
			h.assert(h.has("LegacyBook"), "the Legacy book didn't open")
		end,
	},
	{
		name = "legacy-collection",
		note = "The Legacy book, COLLECTION: every section's progress and milestones.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_collection"), "no COLLECTION tab")
			h.wait(0.4)
		end,
	},
	{
		name = "legacy-section",
		note = "The Legacy book, one section open: the legendary arms found and not yet found.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Open_arms"), "no OPEN on the arms section")
			h.wait(0.4)
		end,
	},
	{
		name = "legacy-keeps",
		note = "The Legacy book, WHAT PLACES KEEP: weapons only one kind of Gate has, found and not yet found, and where to look.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("BackToBook"), "no way back to the sections")
			h.wait(0.3)
			h.assert(h.press("Open_keeps"), "no OPEN on what places keep")
			h.wait(0.4)
		end,
	},
	{
		name = "legacy-records",
		note = "The Legacy book, RECORDS: the Hunter Records set and still to set.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_records"), "no RECORDS tab")
			h.wait(0.4)
		end,
		after = function(h)
			pcall(function()
				h.ui("LegacyBook").close()
			end)
		end,
	},
	{
		name = "r6-creator",
		note = "WARDROBE: your one character, opened on BODY & FACE: the stage, the tabs (RANK SETS first), locked pieces with how to get them, UNDO / RANDOM / SAVE.",
		pack = "BitLeveling",
		run = function(h)
			pcall(function()
				h.ui("MarketUI").close()
			end)
			h.closeSheets()
			-- (a boss battle an earlier state left open sits in the cinema layer, over the overlay:
			-- it's put away while the creator is up, as the game never shows both)
			for _, g in h.realPlayerGui:GetChildren() do
				if g:IsA("ScreenGui") and (g.Name == "LifeSimCinema" or g:FindFirstChild("BattleView", true) or g:FindFirstChild("FightView", true)) then
					g.Enabled = false
					g:SetAttribute("HiddenForCreator", true)
				end
			end
			local Creator = h.ui("R6Creator")
			local R6Rig = h.require(h.sharedRoot.Hunter.R6Rig)
			local gui = overlay(h)
			gui.DisplayOrder = 45
			Creator.open(gui, function(action, payload)
				return h.call(action, payload)
			end, R6Rig)
			h.wait(1)
			h.assert(h.has("R6Creator") or h.has("Creator"), "the creator didn't open")
		end,
	},
	{
		name = "r6-creator-acc",
		note = "R6 LOOK, Accessories: the eight slots (head, face, neck, ears, wrists, hands, waist, back) and every class's pieces for one.",
		pack = "BitLeveling",
		run = function(h)
			local Creator = h.ui("R6Creator")
			pcall(Creator.close)
			local R6Rig = h.require(h.sharedRoot.Hunter.R6Rig)
			local gui = overlay(h)
			gui.DisplayOrder = 45
			Creator.open(gui, function(action, payload)
				return h.call(action, payload)
			end, R6Rig, { tab = "accessories", slot = "neck" })
			h.wait(1)
			h.assert(h.has("R6Creator") or h.has("Creator"), "the creator didn't open on its accessories")
		end,
	},
	{
		name = "r6-creator-outfit",
		note = "R6 LOOK, OUTFIT: clothes one piece at a time (top, color, trim, bottoms, shoes, gloves); no presets and no whole outfits in one click.",
		pack = "BitLeveling",
		run = function(h)
			local Creator = h.ui("R6Creator")
			pcall(Creator.close)
			local R6Rig = h.require(h.sharedRoot.Hunter.R6Rig)
			local gui = overlay(h)
			gui.DisplayOrder = 45
			Creator.open(gui, function(action, payload)
				return h.call(action, payload)
			end, R6Rig, { tab = "clothes" })
			h.wait(1)
			h.assert(h.has("R6Creator") or h.has("Creator"), "the creator didn't open on its outfit")
			h.assert(h.findText("PRESETS") == nil and h.findText("WEAR MY CLASS") == nil, "the creator still offers presets")
			namedPictures(h)
		end,
	},
	{
		name = "r6-creator-gear",
		note = "R6 LOOK, GEAR BY CLASS: armor grouped by class and rank, each piece a pick of its own, the back, the weapon, the presence and the aura; no button puts on a whole set.",
		pack = "BitLeveling",
		run = function(h)
			local Creator = h.ui("R6Creator")
			pcall(Creator.close)
			local R6Rig = h.require(h.sharedRoot.Hunter.R6Rig)
			local gui = overlay(h)
			gui.DisplayOrder = 45
			Creator.open(gui, function(action, payload)
				return h.call(action, payload)
			end, R6Rig, { tab = "gear" })
			h.wait(1)
			h.assert(h.has("R6Creator") or h.has("Creator"), "the creator didn't open on its gear")
			h.assert(h.findText("TRY GEAR") == nil, "the creator still tries on whole sets")
		end,
	},
	{
		name = "r6-creator-hair",
		note = "R6 LOOK, HAIR: the haircuts (Roblox hair and the kit's sculpted cuts), the dye and what's worn on the head; with no kit and no hair loaded, the figure wears each cut's block style.",
		pack = "BitLeveling",
		run = function(h)
			local Creator = h.ui("R6Creator")
			pcall(Creator.close)
			local R6Rig = h.require(h.sharedRoot.Hunter.R6Rig)
			local gui = overlay(h)
			gui.DisplayOrder = 45
			Creator.open(gui, function(action, payload)
				return h.call(action, payload)
			end, R6Rig, { tab = "hair" })
			h.wait(1)
			h.assert(h.has("R6Creator") or h.has("Creator"), "the creator didn't open on its hair")
			namedPictures(h)
		end,
	},
	{
		name = "wardrobe-sets",
		note = "WARDROBE, RANK SETS: each class's six sets, E to S (your class first): yours to wear, the rest locked with the rank that earns them; tap one to try it on.",
		pack = "BitLeveling",
		run = function(h)
			local Creator = h.ui("R6Creator")
			pcall(Creator.close)
			local R6Rig = h.require(h.sharedRoot.Hunter.R6Rig)
			local gui = overlay(h)
			gui.DisplayOrder = 45
			Creator.open(gui, function(action, payload)
				return h.call(action, payload)
			end, R6Rig, { tab = "sets" })
			h.wait(1)
			h.assert(h.has("R6Creator"), "the wardrobe didn't open on its rank sets")
			local sets, shut = 0, 0
			for _, d in h.realPlayerGui:GetDescendants() do
				if d:IsA("TextButton") and d.Name == "RankSet" and d:GetAttribute("Set") ~= nil and d:FindFirstAncestor("R6Creator") then
					sets += 1
					if d:GetAttribute("Locked") == true then
						shut += 1
					end
				end
			end
			h.assert(sets == #h.require(h.sharedRoot.Hunter.Looks).GEAR_SETS and sets >= 108 and shut > 0, string.format("the rank sets (three lines a class): %d shown, %d locked", sets, shut))
			-- (one tried on: a C-rank set; the stage shows it at its rank)
			for _, d in h.realPlayerGui:GetDescendants() do
				if d:IsA("TextButton") and d.Name == "RankSet" and d:GetAttribute("Set") == "mage:C" then
					h.press(h.wrap(d))
					break
				end
			end
			h.wait(0.6)
		end,
	},
	{
		name = "wardrobe-monarch",
		note = "WARDROBE, RANK SETS, for a Monarch: the class's three crowns stand first; the one held is worn over their clothes and a tap takes it off; the other two say who to become.",
		pack = "BitLeveling",
		run = function(h)
			local Creator = h.ui("R6Creator")
			pcall(Creator.close)
			local R6Rig = h.require(h.sharedRoot.Hunter.R6Rig)
			local gui = overlay(h)
			gui.DisplayOrder = 45
			Creator.open(gui, function(action, payload)
				local res = h.call(action, payload)
				if action == "r6Get" and type(res) == "table" then
					res.class, res.rank, res.crown = "fighter", 6, { id = "blade_master", on = true }
				end
				return res
			end, R6Rig, { tab = "sets" })
			h.wait(1)
			local n, shut = 0, 0
			for _, d in h.realPlayerGui:GetDescendants() do
				if d:IsA("TextButton") and d.Name == "CrownSet" and d:FindFirstAncestor("R6Creator") then
					n += 1
					shut += if d:GetAttribute("Locked") == true then 1 else 0
				end
			end
			local all = #h.require(h.sharedRoot.Hunter.CrownSets).order
			h.assert(all >= 18 and n == all and shut == n - 1, string.format("all %d Monarchs, the one held open: %d shown, %d locked", all, n, shut))
			h.assert(h.findText("You wear it. Tap for your own clothes.") ~= nil, "the crown held isn't worn")
		end,
	},
	{
		name = "class-page-monarch",
		note = "Your class, a Monarch's: the crown's outfit and the way out of it (wear my own clothes), over the crowns to switch to.",
		pack = "BitLeveling",
		after = function(h)
			h.ui("LadderPanel").close()
			local over = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if over then
				over:Destroy()
			end
		end,
		run = function(h)
			local layer = h.wrap(h.roblox.Instance.new("ScreenGui"))
			layer.Name = "UiShotOverlay"
			layer.DisplayOrder = 40
			layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			layer.Parent = h.gui
			h.ui("LadderPanel").open(layer, { call = function() end, view = {
				class = "fighter", title = "Monarch of the Edge", tier = 3, stored = 3, cap = 3, level = 480, licensed = true, max = 3, sub = "blademaster", subName = "Blade Master", titles = { "Blade Master", "Sword Saint", "Monarch of the Edge" },
				subclass = { id = "blade_master", name = "Blademaster", blurb = "Swords, and the air they leave behind." }, subs = {},
				crownOutfit = { id = "blade_master", name = "Edge Monarch", on = true },
				path = "blade_master", paths = { { id = "blade_master", name = "Edge Monarch", ultimate = "Nine Edge Heaven" }, { id = "iron_breaker", name = "Anvil Monarch", ultimate = "The Last Hammer" }, { id = "wildheart", name = "Wild Monarch", ultimate = "The Whole Pack" } },
			} })
			h.wait(0.3)
			h.assert(h.findText("Wear my own clothes") ~= nil, "no way out of the crown's outfit")
		end,
	},
	{
		name = "wardrobe-locked",
		note = "WARDROBE, OUTFIT: a locked top tried on: the lock and how to get it on every locked piece, and a BUY card with its Mana price on the stage.",
		pack = "BitLeveling",
		run = function(h)
			local Creator = h.ui("R6Creator")
			pcall(Creator.close)
			local R6Rig = h.require(h.sharedRoot.Hunter.R6Rig)
			local gui = overlay(h)
			gui.DisplayOrder = 45
			Creator.open(gui, function(action, payload)
				return h.call(action, payload)
			end, R6Rig, { tab = "clothes" })
			h.wait(1)
			local target = nil
			for _, d in h.realPlayerGui:GetDescendants() do
				if d:IsA("TextButton") and d.Name == "Option" and d:GetAttribute("Locked") == true and d:GetAttribute("Field") == "top" and d:GetAttribute("Option") == "puffer" then
					target = d
					break
				end
			end
			h.assert(target ~= nil, "no locked top in the wardrobe")
			h.press(h.wrap(target))
			h.wait(0.6)
			h.assert(h.has("BuyCard"), "trying on a locked piece shows no BUY card")
		end,
	},
	{
		name = "r6-creator-closed",
		note = "(closes the creator before the next state)",
		pack = "BitLeveling",
		run = function(h)
			pcall(function()
				h.ui("R6Creator").close()
			end)
			for _, g in h.realPlayerGui:GetChildren() do
				if g:GetAttribute("HiddenForCreator") then
					g.Enabled = true
					g:SetAttribute("HiddenForCreator", nil)
				end
			end
			h.wait(0.2)
		end,
	},
	{
		name = "party",
		note = "PARTY, opened the way the life screen's own pill opens it: members, candidates and their odds.",
		pack = "BitLeveling",
		run = function(h)
			pcall(function()
				h.ui("MarketUI").close()
			end)
			h.closeSheets()
			h.closeEvent()
			h.clearPending()
			local life = h.serverLife()
			local members = life and life.party and life.party.members
			if not members or #members == 0 then
				h.party({
					{ name = "Han Jae-won", rank = 4, class = "tanker", traits = { "loyal", "brave" } },
					{ name = "Seo Ye-rin", rank = 3, class = "healer", traits = { "kind", "cautious" } },
				})
			end
			-- (someone to ask, too: a friend who isn't in the party)
			local S = h.S
			local rel = S.sim:addRelation(h.serverLife(), { kind = "friend", name = "Kwon Da-eun", bond = 55, age = 24 })
			rel.rank, rel.class, rel.traits = 2, "ranger", { "cheerful", "ambitious" }
			h.pushLife()
			h.wait(0.3)
			h.assert(h.actions.openParty ~= nil, "the app has no openParty action")
			h.actions.openParty()
			h.wait(0.8)
			h.assert(h.has("PartySheet"), "the PARTY screen didn't open")
		end,
	},
	{
		name = "npc",
		note = "A person's profile: who they are, what you know of them so far, your history together.",
		pack = "BitLeveling",
		run = function(h)
			local life = h.serverLife()
			local who = nil
			for _, rel in life.relations do
				if rel.alive and rel.class then
					who = rel
				end
			end
			h.assert(who ~= nil, "nobody to look at")
			h.actions.closeParty()
			h.wait(0.2)
			h.actions.openNpc(who.id)
			h.wait(0.8)
			h.assert(h.has("NpcProfile"), "the profile didn't open")
		end,
	},
	{
		name = "party-closed",
		note = "(closes the party screens before the next state)",
		pack = "BitLeveling",
		run = function(h)
			h.actions.closeParty()
			h.wait(0.2)
		end,
	},
	{
		name = "guild-invite",
		note = "A guild's letter (UI/GuildInvite): a top guild's scout writes to a licensed B-rank Hunter with no guild. The crest in the wax, its tier and grade, the master who signed it, the letter, THE OFFER (role, salary, Gate access, perks, what it's known for), its name over the years, SIGN / SAY NO / ASK FOR MORE.",
		pack = "BitLeveling",
		run = function(h)
			local S = h.S
			local sim = S.sim
			local G = S.Content.hunterWorld.guilds
			h.closeSheets()
			h.closeEvent()
			h.clearPending()
			hunterLife(h, "hunter_b", "fighter")
			h.admin({ op = "flag", id = "licensed" })
			local life = h.serverLife()
			h.assert(life ~= nil, "no life")
			life.district = "seoul_gangnam"
			life.queue = {}
			-- (a world with guilds in it: guild-hud's own picture takes the flag back after this)
			h.inviteRewritten = life.flags.world_rewritten
			life.flags.world_rewritten = nil
			G.ensure(sim, life)
			local gd = G.state(life)
			h.assert(gd.guild == nil, "the life is already in a guild")
			local def = G.byId.ironvale
			gd.offer = { id = def.id, year = life.year, kind = "recruit" }
			-- (the card as the year's scout queues it; the forced card takes its tokens from it)
			life.gw.byEvent.gd_recruit = { tokens = G.offerTokens(sim, life, def, "recruit") }
			h.admin({ op = "event", id = "gd_recruit" })
			h.pushLife()
			h.wait(1.6)
			h.assert(h.find("Letter") ~= nil, "no letter")
			noRawTokens(h, { "Letter", "EventCard" })
		end,
	},
	{
		name = "guild-invite-offer",
		note = "The letter, further down: the offer's terms, the perks, what the guild is known for, its reputation over the years.",
		pack = "BitLeveling",
		run = function(h)
			local letter = h.find("Letter")
			h.assert(letter ~= nil, "no letter")
			local scroll = letter:FindFirstChild("Body")
			if scroll then
				scroll.CanvasPosition = Vector2.new(0, 260)
			end
			h.wait(0.3)
		end,
		after = function(h)
			pcall(function()
				h.ui("GuildInvite").close()
			end)
			local life = h.serverLife()
			if life then
				life.flags.world_rewritten = h.inviteRewritten
				local G = h.S.Content.hunterWorld.guilds
				G.state(life).offer = nil
			end
			h.inviteRewritten = nil
		end,
	},
	{
		name = "guild-hud",
		note = "The life screen of a Skyforge Hunter: ALERTS (with the unread count) at the top right beside STORE, and the guild beside PARTY where the strip has room.",
		pack = "BitLeveling",
		run = function(h)
			guildLife(h)
			h.wait(1.2)
			h.assert(h.has("QuickAlerts"), "no ALERTS pill in the quick bar")
		end,
	},
	{
		name = "guild-alerts",
		note = "The Hunter app: Gate alerts of every kind (your guild's, the roster's, another guild's, a Red Gate, a contract, an auction, a live Gate), each with its access and its way in.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.actions.openAlerts ~= nil, "the app has no openAlerts action")
			h.actions.openAlerts()
			h.wait(0.8)
			h.assert(h.has("HunterApp"), "the Hunter app didn't open")
		end,
	},
	{
		name = "guild-alerts-settings",
		note = "The Hunter app's SETTINGS: which kinds of alert reach you.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.pressText("SETTINGS"), "no SETTINGS tab")
			h.wait(0.5)
		end,
	},
	{
		name = "guild-sheet",
		note = "MY GUILD: Skyforge's crest, your rank on its ladder, favor and loyalty, its Gates near you, its people, its story.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("GuildUi").close()
			h.actions.openGuild()
			h.wait(0.8)
			h.assert(h.has("GuildSheet"), "the guild sheet didn't open")
		end,
	},
	{
		name = "guild-own",
		note = "YOUR OWN GUILD (UI/GuildFound): a tab of the guild page. What founding one asks for, how far you are, and the button.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("GuildUi").close()
			h.ui("GuildUi").openGuild("own")
			h.wait(0.8)
			h.assert(h.has("GetForm") or h.has("OwnOn"), "the founding page didn't open")
		end,
	},
	{
		name = "all-keys",
		note = "ALL KEYS (UI/AllKeys: F1, the city menu, How to play, Settings): what to press for what, for the input in your hands.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("GuildUi").close()
			h.ui("AllKeys").open(overlay(h), { change = function() end })
			h.wait(0.6)
			h.assert(h.has("Keys_fight"), "no keys")
		end,
	},
	{
		name = "all-keys-pad",
		note = "ALL KEYS, the controller's tab.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("AllKeys").open(overlay(h), { kind = "pad" })
			h.wait(0.6)
			h.assert(h.has("Keys_fight"), "no keys")
		end,
	},
	{
		name = "guild-war",
		note = "GUILD WAR (Home / Guild / Guild war): a live war on Morning Star, its score, the three points, GO TO THE BATTLE and the leader's peace terms.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("GuildUi").close()
			local gui = overlay(h)
			local function call(name: string)
				if name == "gwState" then
					return {
						ok = true, guild = "Amber Falcons", logo = h.require(h.sharedRoot.Hunter.GuildLogo).default(5), leader = true, season = { id = 12, name = "Season 12" },
						record = { wins = 2, losses = 1, draws = 0, season = 340, recruits = 1 },
						war = { state = "live", side = "a", a = { name = "Amber Falcons", logo = h.require(h.sharedRoot.Hunter.GuildLogo).default(5), kind = "player", score = 142 }, b = { name = "the Morning Star Guild", kind = "npc", npc = "morning_star", score = 96 }, target = 300, left = 131, wave = 3, master = "out",
							points = { { name = "North Point", owner = "a", progress = 1 }, { name = "Tower Steps", owner = "b", progress = 1 }, { name = "South Point", owner = nil, progress = 0.4 } } },
						terms = { { id = "truce", name = "Truce", text = "Both sides stop. Nobody wins, nobody pays." }, { id = "tribute", name = "Pay tribute", text = "You pay to end it. They keep their ground." }, { id = "surrender", name = "Surrender", text = "You give up the war. They win." } },
					}
				end
				return { ok = true }
			end
			local GW = h.ui("GuildWar")
			GW.open(gui, call, function() end)
			GW.onPush(gui, call, { guildWar = call("gwState").war }, function() end)
			h.wait(0.5)
			h.assert(h.has("GuildWar") and h.has("GuildWarHud"), "the guild war screen or its HUD didn't open")
		end,
	},
	-- A PLAYER'S OWN GUILD: its logo and its name (shared/Hunter/GuildLogo, client/UI/GuildMaker,
	-- client/UI/Residences)
	{
		name = "guild-logos",
		note = "Every emblem, shield, pattern and color a guild's logo can be made of, and what a guild with no logo of its own is given, large and small.",
		pack = "BitLeveling",
		run = function(h)
			local L = h.require(h.sharedRoot.Hunter.GuildLogo)
			local gui = overlay(h)
			local wall = h.wrap(h.roblox.Instance.new("Frame"))
			wall.BackgroundColor3, wall.BorderSizePixel, wall.Size = h.roblox.Color3.fromRGB(32, 35, 44), 0, UDim2.fromScale(1, 1)
			wall.Parent = gui
			local function put(logo, x, y, px)
				h.assert(L.ok(logo), "not a logo")
				L.draw(wall, logo, { size = px, position = UDim2.fromOffset(x, y) })
			end
			for i, e in L.EMBLEMS do
				put({ shape = "round", pattern = "plain", emblem = e.id, c1 = "bone", c2 = "indigo" }, 20 + ((i - 1) % 12) * 100, 16 + math.floor((i - 1) / 12) * 100, 92)
			end
			for i, e in L.SHAPES do
				put({ shape = e.id, pattern = "plain", emblem = "star", c1 = "gold", c2 = "wine" }, 20 + (i - 1) * 100, 216, 92)
				put({ shape = e.id, pattern = "cross", emblem = "sword", c1 = "ember", c2 = "night" }, 620 + (i - 1) * 100, 216, 92)
			end
			for i, e in L.PATTERNS do
				put({ shape = "shield", pattern = e.id, emblem = "drop", c1 = "bone", c2 = "tide" }, 20 + (i - 1) * 100, 316, 92)
			end
			for i = 1, 24 do
				put(L.default(i * 7919), 20 + ((i - 1) % 12) * 100, 416 + math.floor((i - 1) / 12) * 100, 92)
				put(L.default(i * 7919), 20 + (i - 1) * 50, 624, 40)
				put(L.default(i * 7919), 20 + (i - 1) * 50, 672, 22)
			end
			h.wait(0.2)
		end,
	},
	{
		name = "guild-maker",
		note = "Founding a guild: the logo live, its name, and the emblems.",
		pack = "BitLeveling",
		run = function(h)
			local gui = overlay(h)
			local L = h.require(h.sharedRoot.Hunter.GuildLogo)
			h.ui("GuildMaker").open(gui, function()
				return { ok = true, refused = "Roblox's chat filter doesn't allow that name. Try another." }
			end, function() end, { name = "Amber Falcons", logo = { shape = "shield", pattern = "bend", emblem = "flame", c1 = "gold", c2 = "wine" } })
			h.wait(0.4)
			h.assert(h.has("GuildMaker") and h.has("Pick_crown") and L.ok(L.random()), "the guild maker didn't open")
			for _, part in { "Shield", "Pattern", "Colors", "Emblem" } do
				h.assert(h.findText(part) ~= nil, "no strip of " .. part)
			end
		end,
	},
	{
		name = "guild-maker-colors",
		note = "The guild maker's colors, with a name Roblox's filter turned away.",
		pack = "BitLeveling",
		run = function(h)
			local gui = overlay(h)
			local maker = h.ui("GuildMaker").open(gui, function()
				return { ok = true, refused = "Roblox's chat filter doesn't allow that name. Try another." }
			end, function() end, { name = "Amber Falcons", logo = { shape = "hex", pattern = "ring", emblem = "wolf", c1 = "bone", c2 = "jade" } })
			h.wait(0.4)
			maker.part("colors")
			h.wait(0.2)
			h.press("Color_c1_gold")
			h.assert(maker.logo().c1 == "gold", "the color wasn't taken")
			h.press("Make")
			h.wait(0.4)
			h.assert(h.has("GuildMaker") and h.findText("doesn't allow that name") ~= nil, "it doesn't say why the name was refused")
		end,
	},
	{
		name = "guild-mine",
		note = "HOME AND GUILD, the guild's page for its leader: the logo, the name, what they can do.",
		pack = "BitLeveling",
		run = function(h)
			local gui = overlay(h)
			local L = h.require(h.sharedRoot.Hunter.GuildLogo)
			h.ui("Residences")(gui, function()
				return { ok = true, name = "Amber Falcons", logo = { shape = "shield", pattern = "bend", emblem = "flame", c1 = "gold", c2 = "wine" }, leader = true, rows = {}, balance = 200, level = 2, deeds = 34, nextAt = 60, refinery = true }
			end, function() end, function() end, "Guild")
			h.wait(0.4)
			h.assert(h.findText("Change its name or logo") ~= nil and L ~= nil, "a leader can't change the logo")
			h.assert(h.findText("Guild level 2") ~= nil and h.findText("26 more deeds") ~= nil, "it doesn't say how far the guild is")
		end,
	},
	-- CITY STORIES (client/CityStories): the list, and a part of one with its choices
	{
		name = "stories",
		note = "City stories: one you are in, one not begun.",
		pack = "BitLeveling",
		after = States.storiesOff,
		run = function(h)
			States.stories(h)
			h.assert(h.findText("Go on") ~= nil, "no story to go on with")
		end,
	},
	{
		name = "stories-part",
		note = "City stories: a part of one, with three choices.",
		pack = "BitLeveling",
		after = States.storiesOff,
		run = function(h)
			States.stories(h, 1)
			h.assert(h.has("Option3"), "no choices")
		end,
	},
	-- HUNTER WORK (client/WorkBoards), its five pages, with the longest reasons, big numbers and long
	-- names; and the walked city's two battles (client/WarDesk, client/CrownFront) with nobody in them
	{
		name = "work-jobs",
		note = "HUNTER WORK, the jobs: three you can take, two that need a license, the exams, the sponsors, a Hunter for hire.",
		pack = "BitLeveling",
		after = States.workOff,
		run = function(h)
			local need = "Needs the Field License."
			States.work(h, "JOBS", { workBoard = {
				licence = "Hunter License", tier = "Unknown", rep = 12, nextAt = 30, nextName = "Known", refresh = 130,
				missions = {
					{ id = "a", kind = "bounty", rank = 1, name = "Bounty", line = "Put down 6 monsters of E-rank or stronger.", pay = 3, rep = 7 },
					{ id = "b", kind = "inspection", rank = 1, name = "Gate inspection", line = "Go to an open Gate and read it for the Association.", pay = 2, rep = 6 },
					{ id = "c", kind = "collection", rank = 1, name = "Collection crew", line = "Pick up 6 mana crystals for the collection team.", pay = 2, rep = 6, locked = true, why = need },
					{ id = "d", kind = "escort", rank = 6, name = "Escort", line = "Walk a collection crew to the place marked. Stay close and keep them safe.", pay = 1250000, rep = 1150, locked = true, why = "Needs the Master License, and ten Gates cleared this year." },
					{ id = "e", kind = "mining", rank = 2, name = "Mining run", line = "Mine 4 crystal veins at the place marked. Something guards them.", pay = 7, rep = 10, done = true },
				},
				exams = {
					{ id = 1, name = "Field License", line = "Lets you take escort and mining jobs.", fee = 2, rep = 20, ok = true },
					{ id = 2, name = "Senior License", line = "Lets you take contracts and lead a hired Hunter.", fee = 8, rep = 90, why = "You need 90 reputation." },
					{ id = 3, name = "Master License", line = "Top pay on every job, and first pick in a Big Hunt.", fee = 30, rep = 300, why = "You need 300 reputation." },
				},
				sponsors = {
					{ id = "brightcup", name = "Brightcup Tea", line = "Free travel inside your country.", stipend = 10, ok = true },
					{ id = "ironlace", name = "Ironlace Boots", line = "One more Forge crystal from every crystal you pick up.", stipend = 15, why = "When you are respected" },
				},
				hire = { cost = 12, ok = true },
			} })
			h.assert(h.findText("Take it") ~= nil and h.findText("Hire a Hunter") ~= nil, "no jobs on the board")
		end,
	},
	{
		name = "island-pick",
		note = "On the way to an island: the card that asks where to land (server/HunterLive/IslandActs).",
		pack = "BitLeveling",
		run = function(h)
			States.still(h)
			local WB = h.require(h.clientRoot.WorkBoards)
			overlay(h)
			WB.on({ arcPick = { title = "Where do we land?", left = 30, of = {
				{ id = "beach", name = "THE BLACK SAND", line = "People wait there. So does everything that burns." },
				{ id = "glass", name = "THE GLASS SHORE", line = "Quiet. Somebody waves there, all alone." },
			} } }, function()
				return { ok = true }
			end)
			h.wait(0.8)
			h.assert(h.findText("THE GLASS SHORE") ~= nil, "no card that asks where to land")
			WB.on({ arcPick = false })
			h.wait(0.3)
			h.assert(not WB.cardUp(), "the card stays after the landing")
			WB.on({ arcPick = { title = "Where do we land?", left = 30, of = { { id = "beach", name = "THE BLACK SAND", line = "People wait there. So does everything that burns." }, { id = "glass", name = "THE GLASS SHORE", line = "Quiet. Somebody waves there, all alone." } } } }, function()
				return { ok = true }
			end)
			h.wait(0.8)
		end,
	},
	{
		name = "work-hunt",
		note = "HUNTER WORK, the Big Hunt while people sign up: when it starts, who comes, its Gates, the ranking.",
		pack = "BitLeveling",
		after = States.workOff,
		run = function(h)
			States.work(h, "HUNT", { hunt = { posted = true, state = "posted", rank = 4, startsIn = 95, signed = 11, mine = true, line = "Three B-rank Gates open at once, all over the city.", loot = "The best three get a weapon.",
				squads = { { name = "Blue Lantern Rescue Company", rank = 4, n = 6 }, { name = "Amber Falcons", rank = 3, n = 5 } },
				gates = { { label = "Gate at the Grand Bridge" }, { label = "Gate at Harbor Yards", cleared = true, by = "Amber Falcons" } },
				ranking = { { place = 1, name = "Christopherson_TheThird", pts = 1204500 }, { place = 2, name = "You", pts = 88, me = true }, { place = 3, name = "Amber Falcons", pts = 1, squad = true } } } })
			h.assert(h.findText("The Big Hunt") ~= nil, "no hunt on the board")
		end,
	},
	{
		name = "work-hunt-none",
		note = "HUNTER WORK, no Big Hunt right now: what one is, in three pictures.",
		pack = "BitLeveling",
		after = States.workOff,
		run = function(h)
			States.work(h, "HUNT", { hunt = { nextIn = 1500 } })
			h.assert(h.has("Later"), "an empty Big Hunt page has no pictures")
		end,
	},
	{
		name = "work-travel",
		note = "HUNTER WORK, travel: where you can go first, then what isn't open, a card a country.",
		pack = "BitLeveling",
		after = States.workOff,
		run = function(h)
			local cities = {}
			for _, c in { { "Japan", "Tokyo", "place", 12 }, { "Japan", "Osaka" }, { "South Korea", "Seoul", "here" }, { "South Korea", "Busan", "local", 0 }, { "At sea", "Saltwind", "closed", 0, true }, { "Brazil", "Rio de Janeiro" }, { "Brazil", "Sao Paulo" }, { "Canada", "Montreal" }, { "Canada", "Toronto" }, { "Canada", "Vancouver" }, { "United States", "New York" }, { "United States", "Los Angeles" } } do
				table.insert(cities, { id = string.lower(c[2]), name = c[2], countryName = c[1], country = c[1], mode = c[3] or "closed", fare = c[4] or 5, line = if c[5] then "The boats sail again in spring." else "", special = c[5] })
			end
			States.work(h, "TRAVEL", { travel = { where = "Seoul", wait = 0, cities = cities } })
			h.assert(h.findText("Where you can go") ~= nil or h.findText("WHERE YOU CAN GO") ~= nil, "it doesn't say where you can go")
		end,
	},
	{
		name = "work-friends-none",
		note = "HUNTER WORK, friends, with nobody playing: what goes there, and a way to ask somebody.",
		pack = "BitLeveling",
		after = States.workOff,
		run = function(h)
			States.work(h, "FRIENDS", { friends = {} })
			h.assert(h.has("Later"), "an empty friends page has no pictures")
		end,
	},
	{
		name = "work-crystals",
		note = "HUNTER WORK, crystals: how many you have, where they come from, what they are for.",
		pack = "BitLeveling",
		after = States.workOff,
		run = function(h)
			local W = h.require(h.sharedRoot.Games.BitLeveling.HunterWork)
			States.work(h, "CRYSTALS", { workBoard = { crystals = 1284, crystalHelp = W.CRYSTALS.lines } })
			h.assert(h.findText("Show me the Forge") ~= nil, "no way to the Forge")
		end,
	},
	{
		name = "street-war",
		note = "STREET WAR (client/WarDesk): its four chapters, one won, none running.",
		pack = "BitLeveling",
		run = function(h)
			h.require(h.clientRoot.WarDesk).open(overlay(h), function()
				return { ok = true, rows = {
					{ name = "The Late Train", summary = "The last passenger gives you a ticket punched tomorrow. Your brother got off at the bridge.", done = true },
					{ name = "Every Radio on the Bridge", summary = "Every radio on the bridge plays your brother saying run. The last word is missing. Restore three relays to hear it." },
					{ name = "Dead Badges", summary = "The rescue team at HQ wears your guild colors. Their badges belong to dead Hunters. Stop the three couriers." },
					{ name = "The School Bell", summary = "Each time the school bell rings, a building disappears. Your brother is holding the gate shut from the other side." },
				} }
			end, function() end)
			h.wait(0.6)
			h.assert(h.has("Chapter_4") and h.findText("Start battle") ~= nil, "the chapters aren't there")
		end,
	},
	{
		name = "old-crowns",
		note = "DEFEND THE CITY (client/CrownFront) while nobody attacks: how you win, one button.",
		pack = "BitLeveling",
		after = States.workOff,
		run = function(h)
			h.require(h.clientRoot.CrownFront).on(overlay(h), h.service("Workspace"), function()
				return { ok = true }
			end, function() end, function() end, { open = true })
			h.wait(0.6)
			h.assert(h.findText("Call the invasion") ~= nil, "no way to call it")
		end,
	},
	{
		name = "gate-got",
		note = "WHAT YOU GOT (client/UI/GateCard), the one card outside a Gate: the money, the crystals, every thing by its picture.",
		pack = "BitLeveling",
		run = function(h)
			States.still(h)
			h.require(h.clientRoot.UI.GateCard).draw({ id = "shot", how = "cleared", title = "The Night Carnival under Teheran Station", rank = 4, seconds = 754, kills = 128, haul = States.HAUL }, function() end, {})
			h.wait(1)
			h.assert(h.findText("WHAT YOU GOT") ~= nil, "no card outside the Gate")
		end,
		after = function(h)
			local gui = h.realPlayerGui:FindFirstChild("GateCard")
			if gui then
				gui:Destroy()
			end
		end,
	},
	{
		name = "goals",
		note = "GOALS: the part of life you are in, your ambitions, your cases, the feats and how close each is.",
		pack = "BitLeveling",
		run = function(h)
			h.closeSheets()
			h.ui("Goals").open(h.ctx, overlay(h))
			h.wait(0.6)
			h.assert(h.has("Sheet"), "Goals didn't open")
		end,
	},
	{
		name = "guild-houses",
		note = "HOME AND GUILD at the guild houses: the hall, the lodge, the tower, and the corner shop across the court.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("Residences")(overlay(h), function()
				return { ok = true, name = "Amber Falcons", leader = true, rows = {}, balance = 200, near = true, lodge = true, refinery = true, tower = true, level = 2, deeds = 34, nextAt = 60 }
			end, function() end, function() end)
			h.wait(0.4)
			for _, text in { "Visit the guild hall", "Enter the guild lodge", "Climb the watchtower", "Corner shop" } do
				h.assert(h.findText(text) ~= nil, "no way to: " .. text)
			end
		end,
	},
	{
		name = "guild-list",
		note = "HOME AND GUILD, the guilds of this server for a Hunter who has none.",
		pack = "BitLeveling",
		after = function(h)
			local w = h.realPlayerGui:FindFirstChild("Residences", true)
			if w then
				w:Destroy()
			end
		end,
		run = function(h)
			local gui = overlay(h)
			local L = h.require(h.sharedRoot.Hunter.GuildLogo)
			local rows = {}
			for i = 1, 5 do
				table.insert(rows, { id = i, name = L.name(i * 7919), logo = L.default(i * 7919), people = i, leader = ({ "Mina", "Hoon", "Sora", "Dain", "Yuri" })[i], pending = i == 2 or nil })
			end
			h.ui("Residences")(gui, function()
				return { ok = true, rows = rows, balance = 20 }
			end, function() end, function() end, "Roster")
			h.wait(0.4)
			h.assert(h.findText("Led by Mina") ~= nil, "the guilds aren't listed")
		end,
	},
	{
		name = "guild-war-declare",
		note = "The leader picks a rival: the Guild Quarter's six guilds (crest, its Hunters and master, what a win gives, how it went before), and the server's other player guilds.",
		pack = "BitLeveling",
		run = function(h)
			local gui = overlay(h)
			local function call(name: string)
				if name == "gwState" then
					local rivals = warRivals(h)
					return { ok = true, guild = "Amber Falcons", logo = h.require(h.sharedRoot.Hunter.GuildLogo).default(5), leader = true, season = { id = 12, name = "Season 12" }, record = { wins = 0, losses = 0, draws = 0, season = 0, recruits = 0 }, rivals = rivals, guilds = { { id = 2, name = "Winter Bells", logo = h.require(h.sharedRoot.Hunter.GuildLogo).default(9) } }, terms = {} }
				end
				return { ok = true }
			end
			h.ui("GuildWar").open(gui, call, function() end)
			h.wait(0.5)
			h.assert(h.has("GuildWar"), "the guild war screen didn't open")
			h.assert(h.press("Rival_morning_star"), "no Morning Star on the list")
			h.wait(0.3)
			h.assert(h.findText("Declare war on Morning Star") ~= nil, "picking a rival doesn't give the button")
		end,
	},
	{
		name = "guild-challenge",
		note = "The war screen of a member of Skyforge, when a rival picked a fight: who it is, what a win gives, Fight them or No.",
		pack = "BitLeveling",
		run = function(h)
			local gui = overlay(h)
			local GW = h.require(h.sharedRoot.Games.BitLeveling.GuildWars)
			local function call(name: string)
				if name ~= "gwState" then
					return { ok = true }
				end
				return { ok = true, guild = "Skyforge", house = "Skyforge", leader = false, season = { id = 12, name = "Season 12" }, record = { wins = 3, losses = 1, draws = 0, season = 40, recruits = 0 }, rivals = warRivals(h), guilds = {}, terms = {}, challenge = { id = "ironvale", name = "Ironvale", money = GW.prize("top"), left = 540 } }
			end
			h.ui("GuildWar").open(gui, call, function() end)
			h.wait(0.5)
			h.assert(h.findText("Ironvale wants a war") ~= nil and h.findText("Fight them") ~= nil, "the challenge isn't on the war screen")
		end,
	},
	{
		name = "gpage-mine",
		note = "MY GUILD: its crest, the five places in it and what each gives, its people standing there, what it has done, its friends and rivals.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("GuildSheet").close()
			local view, call = guildView(h, "ironvale")
			h.ui("GuildSheet").open(overlay(h), call, { view = view })
			h.wait(1.2)
			h.assert(h.has("GuildSheet"), "the guild sheet didn't open")
		end,
	},
	{
		name = "gpage-people",
		note = "MY GUILD, further down: the places in it, and what each gives.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("GuildSheet").close()
			local view, call = guildView(h, "ironvale")
			h.ui("GuildSheet").open(overlay(h), call, { view = view })
			h.wait(1.2)
			guildScroll(h, "Steps")
		end,
	},
	{
		name = "gpage-other",
		note = "Another guild's page: its crest, how to join, its people standing there, its record.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("GuildSheet").close()
			local view, call = guildView(h, "ironvale")
			local Sheet = h.ui("GuildSheet")
			Sheet.open(overlay(h), call, { view = view, tab = "directory" })
			h.wait(0.6)
			Sheet._page("crimson_kite")
			h.wait(1.2)
			h.assert(h.has("PageHead"), "the page didn't open")
		end,
	},
	{
		name = "gpage-cards",
		note = "The cards of all the guilds for a member of Ironvale: place in the world, streets or city, yours, friend, rival.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("GuildSheet").close()
			local view, call = guildView(h, "ironvale")
			h.ui("GuildSheet").open(overlay(h), call, { view = view, tab = "directory" })
			h.wait(0.8)
			h.assert(h.has("Wall_top"), "no wall of crests")
		end,
	},
	{
		name = "gpage-apply",
		note = "The page of a guild that would take you: Apply over the whole width.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("GuildSheet").close()
			local view, call = guildView(h, "ironvale")
			view.guild = nil
			for _, c in view.directory do
				c.mine, c.tie, c.canApply, c.why = false, nil, c.tier ~= "top", if c.tier == "top" then "B-rank or higher." else nil
			end
			local Sheet = h.ui("GuildSheet")
			Sheet.open(overlay(h), call, { view = view, tab = "directory" })
			h.wait(0.6)
			Sheet._page("crimson_kite")
			h.wait(1.2)
			h.assert(h.findText("Apply to Crimson Kite") ~= nil, "no Apply on the page")
		end,
	},
	{
		name = "gpage-alert",
		note = "Alerts: a rival picked a fight with your guild (Fight them, No), one answered, one that is over.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("GuildSheet").close()
			local view, call = guildView(h, "skyforge")
			local text = "War at their tower. Win: 40 million won and their Gates this season. No answer in 10 minutes, and the win is theirs."
			view.unread = 1
			view.alerts = {
				{ id = 3, kind = "challenge", live = true, guild = "ironvale", action = "war", tone = "danger", title = "IRONVALE WANTS A REMATCH", text = text },
				{ id = 2, kind = "challenge", guild = "crimson_kite", action = "none", done = true, read = true, tone = "danger", title = "CRIMSON KITE CHALLENGES YOUR GUILD", text = "You told them no." },
				{ id = 1, kind = "challenge", guild = "azure_tide", action = "none", expired = true, read = true, tone = "danger", title = "AZURE TIDE CHALLENGES YOUR GUILD", text = "Nobody answered. The win is theirs." },
			}
			h.ui("GuildUi").openAlerts(overlay(h), call, { view = view })
			h.wait(0.6)
			h.assert(h.findText("Fight them") ~= nil, "no answer to the challenge")
			h.ui("GuildUi").close()
			h.ui("GuildUi").openAlerts(overlay(h), call, { view = view })
			h.wait(0.6)
		end,
	},
	{
		name = "enter-gate",
		note = "The Gate's card in the city: a guild holds it (its crest, its fee, what you keep), and who of your own guild comes along.",
		pack = "BitLeveling",
		run = function(h)
			local G = h.require(h.sharedRoot.Games.BitLeveling.Guilds)
			local P = G.people
			local def, mine = G.byId.crimson_kite, G.byId.ironvale
			local list = {}
			for i, m in P.members(mine) do
				if i >= 3 and #list < 4 then
					table.insert(list, { key = m.key, name = m.name, rank = math.min(m.rank, 4), class = m.class, role = m.role })
				end
			end
			h.ui("EnterGate").open(overlay(h), {
				alone = true,
				gate = { rank = 3, danger = "Moderate", place = "Harbor Yards, Pier 4", stake = { line = "About 2,300 people live here.", near = "Your sister works two streets away.", skip = "Somebody else might go. They might not.", leave = true }, fee = "2 million won", keep = "20 million won", holder = { id = def.id, name = def.name, short = def.short, color = def.color, logo = P.logo(def) } },
				bring = { max = 2, guild = "Ironvale", now = { list[2].key }, list = list },
			}, function()
				return { ok = true }
			end, function() end, "Someone to come home to: blows hurt you a little less.\nYou've eaten at home: blows hurt you 4% less, healing does 5% more.\nOnce, Mom's voice gets you up again.\nThe Dented Flask: mana comes back 4% faster.")
			h.wait(0.6)
			h.assert(h.has("GoIn") and h.has("Bring_nobody") and h.has("Holder"), "the way in, the holder or the names aren't there")
			h.assert(h.has("Stake") and h.has("LeaveIt"), "who lives there, or leaving it to others, isn't there")
		end,
	},
	{
		name = "friends-group",
		note = "PLAY WITH FRIENDS: somebody asks you, your group (one ready, one asked), friends in the game and players here, each with the one thing a press does.",
		pack = "BitLeveling",
		run = function(h)
			local gui = overlay(h)
			local function call(name: string)
				if name == "fsState" then
					return {
						ok = true, own = false, count = 5, asks = { { group = "g2", name = "Sora", userId = 7, open = true } },
						group = { leader = true, leaderName = "You", ready = 2, asked = 1, members = { { userId = 1, name = "MinaPlays", ready = true, you = true }, { userId = 2, name = "JunTheTank", ready = true }, { userId = 3, name = "AriWaves", ready = false } } },
						friends = { { userId = 2, name = "JunTheTank", here = true, note = "In this server", state = "in" }, { userId = 3, name = "AriWaves", note = "In Seoul, another server", state = "asked" }, { userId = 4, name = "Kai_Night", note = "In their own server", own = true } },
						players = { { userId = 5, name = "RiverFox" } },
					}
				end
				return { ok = true }
			end
			h.ui("FriendsPlay").open(gui, call, { toast = function() end })
			h.wait(0.6)
			h.assert(h.has("FriendsPlay") and h.has("PlayTogether"), "the friends window or its PLAY didn't open")
		end,
	},
	{
		name = "friends-own",
		note = "PLAY WITH FRIENDS, on your own server: who is here, who can still be asked, and the way back to a public one.",
		pack = "BitLeveling",
		run = function(h)
			local gui = overlay(h)
			local function call(name: string)
				if name == "fsState" then
					return {
						ok = true, own = true, count = 3, asks = {},
						group = { leader = true, leaderName = "You", ready = 3, asked = 0, members = { { userId = 1, name = "MinaPlays", ready = true, you = true }, { userId = 2, name = "JunTheTank", ready = true }, { userId = 3, name = "AriWaves", ready = true } } },
						friends = { { userId = 4, name = "Kai_Night", note = "Another server" } }, players = {},
					}
				end
				return { ok = true }
			end
			h.ui("FriendsPlay").open(gui, call, { toast = function() end })
			h.wait(0.6)
			h.assert(h.has("ToPublic") and h.has("Friend_4"), "the way back, or a friend to ask, isn't there")
		end,
	},
	{
		name = "friends-trip",
		note = "The cover while you change servers: where to, and that your life is saved.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("FriendsPlay").push({ friendTrip = { on = true, text = "Going to your own server" } }, function() end, function() end)
			h.wait(0.3)
			h.assert(h.has("FriendTrip"), "the cover didn't come up")
		end,
		after = function(h)
			pcall(function()
				h.ui("FriendsPlay").trip(false) -- (or it lies over every state after this one)
			end)
		end,
	},
	{
		name = "together-trade",
		note = "PLAYERS HERE with a trade open: both sides next to each other, what you put in, the confirm.",
		pack = "BitLeveling",
		run = function(h)
			States.together(h, true)
			h.assert(h.has("Together") and h.has("Theirs") and h.has("Confirm"), "the trade didn't open")
		end,
	},
	{
		name = "together",
		note = "PLAYERS HERE: a rival's fight, a place in your party, what you look for, and everyone on this server.",
		pack = "BitLeveling",
		run = function(h)
			States.together(h, false)
			h.assert(h.has("Together") and h.has("Goals") and h.has("Trade_9001"), "the Together screen didn't open")
		end,
	},
	{
		name = "guild-directory",
		note = "The guild DIRECTORY: every guild, yours first, with tier, crest, specialty, what it takes, and APPLY.",
		pack = "BitLeveling",
		run = function(h)
			-- (one window at a time: the war and trade screens before this one closed the guild's)
			if not h.has("GuildSheet") then
				h.actions.openGuild()
				h.wait(0.6)
			end
			h.assert(h.pressText("DIRECTORY"), "no DIRECTORY tab")
			h.wait(0.5)
			h.assert(h.has("Wall_top"), "no wall of crests")
		end,
	},
	{
		name = "guild-directory-small",
		note = "The directory filtered to SMALL guilds in THE COUNTRY: the wide base of the pyramid.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Filters"), "no FILTERS")
			h.wait(0.3)
			h.assert(h.press("Tier_small"), "no SMALL filter")
			h.wait(0.3)
			h.assert(h.press("Where_country"), "no COUNTRY filter")
			h.wait(0.4)
		end,
	},
	{
		name = "guild-page",
		note = "A guild's PAGE (Ironvale, Skyforge's rival): its crest, grade and tier, its master's figure and its officers, its reputation over the years, the people you know there, its Gates you've seen, its rivals, its story, what it takes.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tier_all"), "no ALL filter")
			h.wait(0.3)
			h.assert(h.press("Where_all"), "no EVERYWHERE filter")
			h.wait(0.3)
			h.assert(h.press("Guild_ironvale"), "no Ironvale crest on the wall")
			h.wait(0.6)
			h.assert(h.has("PageHead"), "the guild's page didn't open")
		end,
	},
	{
		name = "guild-page-more",
		note = "The guild's page, further down: the people you know, its Gates, its rivals, its story.",
		pack = "BitLeveling",
		run = function(h)
			local sheet = h.find("GuildSheet")
			local scroll = sheet and sheet:FindFirstChild("Body", true)
			if scroll then
				scroll.CanvasPosition = Vector2.new(0, 380)
			end
			h.wait(0.3)
		end,
	},
	{
		name = "auction",
		note = "The Gate-rights auction (YOUR CITY): lots with rank, theme, yield and risk, the top bid and its holder, the guilds bidding, the days left, BID.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("GuildSheet").close()
			h.actions.openAuction("city")
			h.wait(0.8)
			h.assert(h.has("AuctionBoard"), "the auction board didn't open")
		end,
	},
	{
		name = "auction-live",
		note = "The live auction (LIVE): the live city's license on a clock, the same for everyone on the server, with your bid held.",
		pack = "BitLeveling",
		run = function(h)
			local S = h.S
			local GA = S.HunterLive and S.HunterLive.gates
			if GA and GA.openLot and S.HunterLive.spawn then
				local inc = S.HunterLive.spawn({ rank = 5 })
				if inc then
					inc.owner, inc.ownerName, inc.ownerShort = nil, nil, nil
					-- (held still for the picture: no police, no measurement team, no raid yet)
					inc.at = { raid = 600 }
					GA.openLot(inc)
					local lot = GA.liveLots["live:" .. tostring(inc.id)]
					if lot then
						pcall(h.call, "gdBid", { lot = lot.id, amount = lot.reserve })
					end
				end
			end
			h.ui("AuctionBoard").close()
			h.actions.openAuction("live")
			h.wait(0.8)
			h.assert(h.has("AuctionBoard"), "the auction board didn't open")
		end,
	},
	{
		name = "gate-card-owner",
		note = "A guild raid card from the Hunter app: your guild's Gate, with its license line (Licensed to Skyforge. Raid in N days).",
		pack = "BitLeveling",
		run = function(h)
			h.ui("AuctionBoard").close()
			local life = h.serverLife()
			local id = nil
			for _, a in life.gd.alerts do
				if a.kind == "guild" and not a.live and a.action == "raid" then
					id = a.id
				end
			end
			h.assert(id ~= nil, "no guild alert to act on")
			local res = h.call("gdAct", { id = id })
			h.assert(res and res.ok, "acting on the alert failed: " .. tostring(res and res.error))
			h.pushLife()
			h.wait(0.8)
			h.quiet()
			h.assert(h.state.life.pending, "no raid card")
		end,
	},
	{
		name = "board-owner",
		note = "Hunter News, INCIDENTS: each Gate near you with who held its license (a guild, the auction, the Association roster).",
		pack = "BitLeveling",
		run = function(h)
			h.closeEvent()
			h.clearPending()
			local Board = h.ui("HunterBoard")
			Board.open(overlay(h), function(action, payload)
				return h.call(action, payload)
			end, nil)
			h.wait(0.8)
			h.assert(h.pressText("INCIDENTS"), "no INCIDENTS tab")
			h.wait(0.5)
		end,
	},
	{
		name = "guild-closed",
		note = "(closes the guild screens before the next state)",
		pack = "BitLeveling",
		run = function(h)
			pcall(function()
				h.ui("HunterBoard").close()
				h.ui("GuildUi").close()
				h.ui("GuildSheet").close()
				h.ui("AuctionBoard").close()
			end)
			local life = h.serverLife()
			if life and h.guildRewritten then
				life.flags.world_rewritten = h.guildRewritten
				h.guildRewritten = nil
				h.pushLife()
			end
			h.wait(0.2)
		end,
	},
	{
		name = "widgets",
		note = "The Hunter style's pieces: rank badges E to S, Gates (a Red Gate, a Double Dungeon), the six classes, stars, a hazard stripe.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("MarketUI").close()
			local UI = h.ui("HunterUi")
			local Kit = h.ui("Kit")
			local Theme = h.ui("Theme")
			local gui = overlay(h)
			-- (a sheet that fits the screen: each row of pieces wraps on a phone)
			local panel = Kit.panel({ Name = "Widgets", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -24, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = gui }, {
				Kit.new("UISizeConstraint", { MaxSize = Vector2.new(560, 10000) }),
				Kit.padding(20, 24, 22, 24),
				Kit.list(14),
			}, Theme.colors.accent)
			local rows = 0
			local function line(): Frame
				rows += 1
				return Kit.new("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = rows, Parent = panel }, {
					Kit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = roblox.UDim.new(0, 14), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
				})
			end
			local function row(_y: number, items)
				local holder = line()
				for i, w in items do
					w.Position = UDim2.new()
					w.LayoutOrder = i
					w.Parent = holder
				end
			end
			local ranks, gates, classes, badges = {}, {}, {}, {}
			for r = 1, 6 do
				table.insert(ranks, UI.rankBadge(r, 44))
				table.insert(gates, UI.gateBadge(r, if r == 4 then "red" elseif r == 2 then "double" else nil, 52))
			end
			for _, id in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
				table.insert(classes, UI.classIcon(id, 40))
				table.insert(badges, UI.classBadge(id, 44))
			end
			row(20, ranks)
			row(80, gates)
			row(150, classes)
			row(206, badges)
			local stars = UI.stars(3, 5, 22)
			local pill = UI.rankPill(6, "S-RANK HUNTER", 26)
			row(270, { stars, pill })
			local strip = UI.hazard(panel, Theme.colors.crimson, 8)
			strip.LayoutOrder = rows + 1
			h.wait(0.3)
		end,
	},
	{
		name = "duel",
		note = "A duel that isn't walked (sample data). BitLeveling: the same turn screen as a boss fight (both choose at once; their Health and MP across the top, what you can see of them, your moves, GIVE UP); the kit: turns, with every move's odds.",
		run = function(h)
			local plain = States.pack == "BitLeveling"
			local life = h.state.life
			local mine = life and (life.appearance or { look = life.look, age = life.age, form = life.form })
			local theirs = mine and { look = mine.look, age = 27, form = mine.form }
			local log = {
				{ text = "Kwon Ji-ho guards.", tone = "muted" },
				{ text = "Seo-yun hits Kwon Ji-ho's guard: 9.", tone = "good" },
				{ text = "Kwon Ji-ho drinks a potion (+21).", tone = "muted" },
				{ text = "Seo-yun gets through first with Heavy Swing: 31.", tone = "good" },
			}
			if plain then
				local FightView = h.ui("FightView")
				local fv = FightView.open(h.ctx, overlay(h), {}, "duel")
				States.duelView = fv
				local bar = { time = 2.6, speed = 0.9, center = 0.6, zone = { 0.49, 0.71 }, sweet = { 0.565, 0.635 } }
				fv:set({
					turn = 4,
					blood = false,
					me = { key = "me", name = "Seo-yun", full = "Seo-yun Han", hp = 168, start = 238, floor = 60, chosen = false, steady = false, recovers = 2, mp = 64, mpMax = 120, class = "fighter", appearance = mine },
					them = { key = "them", name = "Kwon Ji-ho", full = "Kwon Ji-ho", hp = 121, start = 214, floor = 54, chosen = true, steady = true, recovers = 1, mp = 40, mpMax = 110, class = "assassin", appearance = theirs },
					log = log,
					options = {
						{ id = "attack", action = "attack", name = "Attack", hit = 32 },
						{ id = "skill", action = "skill", name = "Skill" },
						{ id = "guard", action = "guard", name = "Guard" },
						{ id = "potion", action = "potion", name = "Potion", left = 2 },
						{ id = "yield", action = "yield", name = "Give up" },
					},
					turns = {
						mp = 64,
						mpMax = 120,
						potions = 2,
						bar = bar,
						skills = {
							{ id = "basic_fighter", name = "Heavy Swing", role = "power", word = "Big hit", cost = 36, desc = "A big hit. Better odds, more damage.", tier = 1, enabled = true },
							{ id = "sk_shoulder_charge", name = "Shoulder Charge", role = "break", word = "Break", cost = 30, desc = "Stops a charge. Blocks its next blow on you.", tier = 2, enabled = true },
						},
					},
				})
				fv:say("Good hit! You dealt 31  ·  They drank a potion")
				h.wait(1.2)
				h.assert(h.has("FightView"), "no duel screen")
				return
			end
			local DuelView = h.ui("DuelView")
			local dv = DuelView.open(h.ctx, overlay(h), {}, "duel")
			States.duelView = dv
			dv:set({
				turn = 3,
				blood = false,
				me = { key = "me", name = "Seo-yun", full = "Seo-yun Han", hp = 168, start = 238, floor = 60, chosen = false, steady = true, recovers = 2, appearance = mine },
				them = { key = "them", name = "Kwon Ji-ho", full = "Kwon Ji-ho", hp = 121, start = 214, floor = 54, chosen = true, recovers = 1, appearance = theirs },
				log = log,
				options = {
					{ action = "strike", approach = "fight", stat = "strength", name = "Strike", odds = 0.71, hit = 32 },
					{ action = "guard", name = "Guard", desc = "Take less than half, and steady your next strike." },
					{ action = "recover", name = "Patch up", desc = "Heal 14 to 20 Health.", left = 2 },
					{ action = "yield", name = "Yield", desc = "Give them the duel." },
				},
			})
			-- (the opening banner says DUEL over everything for a moment first)
			h.wait(3)
			h.assert(h.has("DuelView"), "no duel screen")
		end,
	},
	{
		name = "duel-timing",
		note = "BitLeveling: the duel's timing bar after ATTACK (the tap is the player's only; the server rolls the rest).",
		pack = "BitLeveling",
		run = function(h)
			h.assert(States.duelView ~= nil, "no duel open")
			h.assert(h.press("Act_attack"), "no ATTACK")
			h.wait(0.6)
			h.assert(h.has("Timing"), "no timing bar")
		end,
	},
	{
		name = "controls",
		note = "Settings > Controls: a row for every action with its key, the camera and sprint options, RESET TO DEFAULT.",
		run = function(h)
			h.closeSheets()
			h.ui("Settings").openControls(h.ctx, h.ctx.sheetLayer)
			h.wait(0.6)
		end,
	},
	{
		name = "settings",
		note = "Settings.",
		run = function(h)
			if States.duelView then
				pcall(States.duelView.close, States.duelView)
				States.duelView = nil
			end
			local shot = h.realPlayerGui:FindFirstChild("UiShotOverlay")
			if shot then
				shot:Destroy()
			end
			h.closeSheets()
			h.actions.openMenu()
			h.wait(0.6)
		end,
	},
	{
		name = "street-talk",
		note = "Somebody of your main story, met in the street: their words, your answers, and what came of one (server/HunterLive/LifePeople, client/UI/TalkBox).",
		pack = "BitLeveling",
		run = function(h)
			local asked = nil
			local function call(name, d)
				asked = name .. ":" .. tostring(d.key) .. ":" .. tostring(d.n)
				return { ok = true, text = "It took two hours. Asha knows every short cut in the city. Nobody would learn that many who didn't have to." }
			end
			local talk = {
				key = "main:ms_bus_2", name = "Asha", title = "The Stop At Hill Road", face = { look = h.require(h.sharedRoot.Hunter.Looks).forPerson("street:asha", nil, { civilian = true, mixed = true }), age = 16 },
				text = "Asha walks everywhere. 'The last bus came. We put our hands out. Somebody at the front said FULL, and it drove off. I could see in.' She holds up four fingers. 'I could count, you know. I was six.'",
				choices = { { i = 1, label = "Walk home with Asha", hint = "Somebody will remember this" }, { i = 2, label = "Get on the bus. You've gone cold." } },
			}
			local gui = overlay(h)
			local T = h.ui("TalkBox")
			T.show(gui, call, function() end, talk)
			h.wait(0.4)
			h.assert(T.isOpen(), "nobody spoke")
			local function answer(name)
				return gui:FindFirstChild(name, true)
			end
			h.assert(answer("Answer2") and answer("Answer3") and answer("Answer90"), "two answers, and a way to leave it for later")
			h.assert(h.press("Answer2"), "no Answer2 to press")
			h.wait(0.3)
			h.assert(asked == "lifeTalk:main:ms_bus_2:1", "the answer went out as " .. tostring(asked))
			h.assert(answer("Answer2") and not answer("Answer3"), "what came of it, and one way on")
			h.assert(h.press("Answer2"), "no Answer2 to press")
			h.wait(0.3)
			h.assert(not T.isOpen(), "and it's gone")
			T.show(gui, call, function() end, talk)
			h.wait(0.4)
		end,
	},
	{
		name = "street-kid",
		note = "Somebody from your childhood, met in the city: what they say, and what they've brought (Games/BitLeveling/ChildhoodLater). KID=street|siren|race, V=1..4, N=1..3.",
		pack = "BitLeveling",
		run = function(h)
			h.closeSheets()
			h.quiet()
			if h.S == nil then -- (asked for alone: --only)
				h.startApp()
			end
			h.waitFor(function()
				return h.S ~= nil
			end, 60, "no server yet")
			local env = require("@lune/process").env
			local moment, v, n = env.KID or "siren", tonumber(env.V) or 2, tonumber(env.N) or 2
			local sim = h.S.sim
			local pack = sim.pack
			local life = sim:newLife({ seed = 5150, birthEra = "under" })
			life.year = 6
			life.age = pack.childhood.AGES[moment]
			for _, role in { "pal", "rival" } do
				pack.lifeStory.ensure(sim, life, role)
			end
			life.queue, life.pending = {}, "ch_" .. moment .. "_" .. v
			assert(sim:choose(life, n), "that can't be answered so")
			life.age = 15
			local w = pack.lifeStreet.next(sim, life)
			h.assert(w and string.sub(w.key, 1, 4) == "kid:", "nobody came")
			local face = nil
			if w.who then
				local d = h.require(h.sharedRoot.Engine.Scenes).dressed(w.who.name, w.who.look, w.who.age)
				local Looks = h.require(h.sharedRoot.Hunter.Looks)
				face = { look = Looks.clean((Looks.forPerson(d.person, d.preset, d))), age = w.who.age }
			end
			local T = h.ui("TalkBox")
			T.show(overlay(h), function(_, d)
				return { ok = true, text = pack.lifeStreet.answer(sim, life, w.key, d.n, { entries = {} }) }
			end, function() end, { key = w.key, name = w.name, text = w.text, choices = w.choices, face = face })
			h.wait(0.6)
			h.assert(T.isOpen(), "nobody spoke")
		end,
	},
	{
		name = "home-talk",
		note = "Sitting down at home in the walked city: they bring up what you did last, and you eat together (server/HunterLive/HomeTable, client/UI/TalkBox).",
		pack = "BitLeveling",
		run = function(h)
			-- (nothing else on the screen: a reveal from the life before this picture would cover it)
			h.closeSheets()
			h.quiet()
			h.wait(1.2)
			local T = h.ui("TalkBox")
			T.show(overlay(h), function()
				return { ok = true, text = "You say you're not hungry. There's a plate in front of you before you've finished saying it. You'll go in full." }
			end, function() end, {
				key = "home:4:1", name = "Mom, Minseo", title = "At home", face = { appearance = { person = { person = "home:minseo", civilian = true }, age = 47, form = "human" } },
				text = "'Show me both hands.' You show her both hands. She counts the fingers anyway. 'It was in the paper,' she says. 'It didn't say your name. I rang everybody.' You're closer.",
				choices = { { i = 1, label = "Eat with Mom", hint = "Your next Gate: blows hurt 4% less, healing does 5% more", go = true }, { i = 2, label = "Tell Mom how it really was", hint = "Closer, and it weighs less" }, { i = 3, label = "Just sit for a while" } },
			})
			h.wait(0.4)
			h.assert(T.isOpen(), "nobody spoke")
		end,
		after = function(h)
			h.ui("TalkBox").close()
		end,
	},
	{
		name = "guide",
		note = "The guide.",
		run = function(h)
			h.closeSheets()
			h.actions.openGuide()
			h.wait(0.8)
		end,
	},
	{
		name = "prompt",
		note = "A prompt (a choice to confirm).",
		run = function(h)
			h.closeSheets()
			h.ctx.prompt({
				title = "Start a new life?",
				text = "The life you're living ends here. Its fate is decided by how it ended.",
				buttons = { { label = "Keep living", style = "ghost", onClick = function() end }, { label = "New life", style = "danger", onClick = function() end } },
			})
			h.wait(0.6)
		end,
	},
	{
		name = "celebrate",
		note = "A big moment: the celebration banner, and a toast under it.",
		settle = 0,
		run = function(h)
			h.pressText("KEEP LIVING")
			h.wait(0.3)
			h.closeSheets()
			local toastGui = h.realPlayerGui:FindFirstChild("LifeSimToast")
			local column = toastGui and toastGui:FindFirstChild("Column")
			h.assert(column, "no toast layer")
			local Celebrate = h.ui("Celebrate")
			local Theme = h.ui("Theme")
			Celebrate.banner(h.ctx, h.wrap(column), { title = "Ambition met", sub = "Clear a B-rank Gate with your own party.", color = Theme.colors.accentHi })
			h.ctx.toast("+120 million won from the raid")
			h.wait(0.6)
		end,
	},
	{
		name = "alerts",
		note = "Every notice in one look (client/Notices, UI/Alerts): one at a time, and the same one three times merged as x3.",
		settle = 0,
		run = function(h)
			h.pressText("KEEP LIVING")
			h.wait(0.3)
			h.closeSheets()
			local Alerts = h.ui("Alerts")
			h.ui("Layers").clear() -- (a window a state before this one left open: notices wait for it)
			Alerts.clear()
			h.wait(0.3)
			for _ = 1, 3 do
				Alerts.push("A red Gate opened near the river. Stay clear.", { level = "danger", title = "Red Gate", icon = "act.gate", notice = "important" })
			end
			Alerts.push("Your guild has a contract for you.", { level = "info", notice = "important" })
			h.wait(0.6)
			h.assert(Alerts.count() == 1, "one notice on the screen, never more")
			h.assert(Alerts.waiting() == 1, "the other waits its turn")
			h.assert(h.findText("x3") ~= nil, "the same one merged as x3")
		end,
		after = function(h)
			pcall(function()
				h.ui("Alerts").clear()
			end)
		end,
	},
	{
		name = "surnames",
		note = "The family name spin.",
		run = function(h)
			h.quiet()
			h.actions.openSurnames()
			h.wait(0.8)
		end,
	},
	{
		name = "surnames-house",
		pack = "BitLeveling",
		note = "The family name spin with a house rolled: its kind and seat, its words, its history, what it hands down, its perk.",
		run = function(h)
			h.quiet()
			h.closeSheets()
			local data = h.session().profile.Data
			data.surname = { name = "Namgung", tier = "rare" }
			data.pendingSurname = nil
			data.rolls = 4
			data.namesSeen = { Namgung = true, Kim = true, Bang = true, Hwangbo = true, Okafor = true, Seomun = true, Walker = true, Eo = true }
			h.actions.loadSurnames()
			h.wait(0.3)
			h.actions.openSurnames()
			h.wait(0.8)
			h.assert(h.findText("Copy it out and it is yours.") ~= nil or h.findPattern("Copy it out") ~= nil, "the house's words aren't on the sheet")
		end,
	},
	{
		name = "surnames-album",
		pack = "BitLeveling",
		note = "Every name there is, tier by tier; the ones you've rolled can be read.",
		run = function(h)
			h.quiet()
			h.assert(h.press(h.find("Album")), "the sheet has no album button")
			h.wait(0.8)
			h.assert(h.find("Names_common") ~= nil, "the album didn't open")
			for _, b in h.findAll("Name") do
				if b.Text == "Seomun" then
					h.press(b)
					break
				end
			end
			h.wait(0.5)
			h.assert(h.find("NamePage") ~= nil, "a rolled name's page didn't open")
		end,
	},
	{
		name = "fell-died",
		note = "Dying out in the walked city: YOU DIED over the city (who, how, that this life is over, what stays behind and what carries on).",
		pack = "BitLeveling",
		after = function(h)
			local g = h.realPlayerGui:FindFirstChild("HunterFell")
			if g then
				g:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			h.ui("FellScreen").show(h.gui, { where = "city", hold = 60, cause = "Fell fighting a C-rank monster at the Old Market", name = "Seo-yeon", age = 27 })
			h.wait(3)
			h.assert(h.has("HunterFell"), "no YOU DIED screen")
		end,
	},
	{
		name = "fell-knockout",
		note = "Down in the city with no blow: KNOCKED OUT, the clinic's bill, and that the life goes on.",
		pack = "BitLeveling",
		after = function(h)
			local g = h.realPlayerGui:FindFirstChild("HunterFell")
			if g then
				g:Destroy()
			end
		end,
		run = function(h)
			h.closeSheets()
			h.ui("FellScreen").show(h.gui, { kind = "knockout", where = "city", hold = 60, line = "You blacked out in the street and woke up at the clinic. The bill: 12 million won.", name = "Seo-yeon", age = 27 })
			h.wait(2)
			h.assert(h.has("HunterFell"), "no KNOCKED OUT screen")
		end,
	},
	{
		name = "death-scene",
		note = "The last moment: the fall, the cause typed out, the fate under the name, the record closed.",
		settle = 0,
		run = function(h)
			h.pressText("KEEP LIVING")
			h.wait(0.3)
			h.closeSheets()
			h.clearPending()
			h.assert(h.state.life and h.state.life.alive, "the life is already over")
			-- (somebody grown up: in the first pictures it was a baby)
			h.admin({ op = "stat", stat = "age", value = math.max(34, h.state.life.age) })
			h.clearPending()
			h.admin({ op = "kill" })
			h.wait(1)
			-- (a death from the mod menu goes straight to the record: the scene the game plays on a
			-- death in a life is played here on the same dead life)
			local life = h.state.life
			h.assert(life and not life.alive, "the life didn't end")
			local DeathScene = h.ui("DeathScene")
			local layer = h.ctx.cinemaLayer
			-- the record the server filed for it (its epitaph, whether its fate is new)
			local lantern = nil
			pcall(function()
				local list = h.session().profile.Data.lanterns
				lantern = list[#list]
			end)
			h.vtask.spawn(function()
				DeathScene.play(h.ctx, layer, { life = life, cause = (lantern and lantern.cause) or life.cause or "Taken by something nobody saw coming", lantern = lantern })
			end)
			h.waitFor(function()
				return h.has("DeathScene")
			end, 5, "no death scene")
			-- the fate rises under the fallen figure (the kit's scene ends on its stamp)
			pcall(h.waitFor, function()
				return h.has("FateReveal")
			end, 8, "no fate")
			h.wait(if h.has("FateReveal") then 1.2 else 4.2)
		end,
	},
	{
		name = "death",
		note = "The end of a life: its fate (name, rarity, canon badge), the epitaph, the record.",
		run = function(h)
			h.waitFor(function()
				return not h.has("DeathScene")
			end, 20, "the death scene never ended")
			h.wait(1.5)
			h.settle()
		end,
	},
	{
		name = "lobby",
		note = "Lives together: the lobby (host, age, place, who's ready).",
		run = function(h)
			h.closeSheets()
			h.actions.openLobby()
			h.wait(1)
			h.assert(h.has("Lobby") or h.findText("TOGETHER") ~= nil or h.findText("LOBBY") ~= nil, "the lobby didn't open")
		end,
	},
	{
		name = "lobby-guest",
		note = "The party as a guest sees it: the host's choices, a character of your own, and waiting.",
		pack = "BitLeveling",
		run = function(h)
			local ctx = h.ctx
			h.closeSheets()
			h.actions.openLobby()
			h.wait(1)
			local crew = ctx.state.crew
			local me = crew.members[1]
			me.leader = false
			crew.captain = false
			crew.max = 8
			crew.members = { { userId = 5001, name = "Mina", leader = true }, me, { userId = 5002, name = "Jun" } }
			crew.together = { ready = { ["5001"] = true, [tostring(me.userId)] = true, ["5002"] = false }, made = {}, everyone = false, youReady = true }
			crew.lobby = { open = true, difficulty = crew.lobby.difficulty, mode = crew.lobby.mode, district = "tokyo" }
			ctx.lobbyRefresh()
			h.wait(1)
			h.assert(h.has("Waiting") and not h.has("StartTogether"), "a guest can only wait")
		end,
	},
	{
		name = "lobby-city",
		note = "The lobby with a country picked: only its own cities under it.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.has("Lobby"), "the lobby isn't open")
			h.assert(not h.has("Picker_district"), "ANYWHERE has no cities under it")
			h.actions.lobbySet("district", "tokyo")
			h.wait(1)
			h.assert(h.has("Picker_district"), "a country shows its cities")
		end,
	},
	-- (the main menu as others meet it: last, so whatever walks this list to a life never meets them)
	{
		name = "menu-life",
		note = "The main menu with a C-rank's life: their face on the big card, their Hunter before the Gate.",
		pack = "BitLeveling",
		run = function(h)
			titleOf(h, "life", nil)
		end,
		after = States.titleOff,
	},
	{
		name = "menu-monarch",
		note = "The same for a Monarch: the crown's name on the card, the Gate's light in their rank's color.",
		pack = "BitLeveling",
		run = function(h)
			titleOf(h, "monarch", nil)
		end,
		after = States.titleOff,
	},
	{
		name = "menu-lives",
		note = "MY LIVES: everybody being lived, and the free places.",
		pack = "BitLeveling",
		run = function(h)
			titleOf(h, "life", "slots")
		end,
		after = States.titleOff,
	},
	{
		name = "menu-legacy",
		note = "LEGACY: the book, the endings, the intro.",
		pack = "BitLeveling",
		run = function(h)
			titleOf(h, "life", "legacy")
		end,
		after = States.titleOff,
	},
	{
		name = "menu-spins",
		note = "SPINS, for somebody who has not lived yet.",
		pack = "BitLeveling",
		run = function(h)
			titleOf(h, nil, "spins")
		end,
		after = States.titleOff,
	},
	{
		name = "menu-new",
		note = "YOUR NEW LIFE: how hard, alone or with friends.",
		pack = "BitLeveling",
		run = function(h)
			titleOf(h, nil, "new")
			-- (the hardest one stands whole above the button: on a phone its line was cut in two)
			local last, go = h.find("World_extreme"), h.find("Go")
			h.assert(last and go, "no difficulties on the page of a new life")
			h.assert(last.AbsolutePosition.Y + last.AbsoluteSize.Y <= go.AbsolutePosition.Y + 1, "the last difficulty is cut by CREATE MY CHARACTER")
		end,
		after = States.titleOff,
	},
	{
		name = "menu-back",
		note = "The title while a friend is still in the Gate you lost the connection in: GO BACK TO KAI first, CONTINUE under it.",
		pack = "BitLeveling",
		run = function(h)
			titleOf(h, "life", nil, { back = { id = 502, name = "Kai", gate = true, line = "C-rank Gate, hall 4 of 6. Your place is kept." } })
			h.assert(h.has("Tile_BACK") and h.has("Tile_CONTINUE"), "no way back on the title")
		end,
		after = States.titleOff,
	},
	{
		name = "menu-back-long",
		note = "The same with the longest kind of name, and the friend out in the city.",
		pack = "BitLeveling",
		run = function(h)
			titleOf(h, "life", nil, { back = { id = 503, name = "MoonlitSparrow2014", line = "In Seoul. You go straight to them." } })
			h.assert(h.has("Tile_BACK"), "no way back on the title")
		end,
		after = States.titleOff,
	},
	{
		name = "menu-over",
		note = "The title when that Gate is over by then: how it ended and what you got, in one line where the button stood.",
		pack = "BitLeveling",
		run = function(h)
			local t = titleOf(h, "life", nil, { back = { id = 502, name = "Kai", gate = true, line = "C-rank Gate, at the boss. Your place is kept." } })
			t.setBack(nil, "Kai and Jun cleared that Gate. You get 1,280 XP for your 3 halls.")
			h.wait(0.6)
			h.assert(not h.has("Tile_BACK") and h.has("GateOver"), "the button is still there")
		end,
		after = States.titleOff,
	},
}

-- THE MOD MENU (client/UI/AdminMenu.luau, server/Admin.luau) as an admin sees it in Studio
-- (tests/mod_menu_check and tests/admin_ui_check press its buttons), after the guide
do
	local mods = {}
	local function group(h, id: string)
		if not h.has("ModMenu") then
			h.closeSheets()
			h.actions.openAdmin()
			h.wait(1)
		end
		h.find("Search").Text = ""
		h.assert(h.press("AdminTab_" .. id) or h.press("Tab_" .. id), "no " .. id .. " group in the mod menu")
		h.wait(0.6)
	end
	for _, t in {
		{ "start", "what was pinned and used last, and good things to start with" },
		{ "new", "what came lately, each one press away" },
		{ "build", "rank, class, level, mastery, stars, stats, talents" },
		{ "fight", "foes and bosses by name, a dummy, never die and the rest" },
		{ "gates", "a Gate of any rank, kind and place, and what can be done inside one" },
		{ "city", "places, events, time and weather" },
		{ "checks", "how the game runs here, a walk through all of it, a report to copy" },
		{ "search", "what a few letters find", function(h)
			group(h, "start")
			h.find("Search").Text = "ash"
			h.wait(0.6)
		end },
	} do
		table.insert(mods, {
			name = "mod-" .. t[1],
			note = "The mod menu, " .. t[1] .. ": " .. t[2] .. ".",
			pack = "BitLeveling",
			run = t[3] or function(h)
				group(h, t[1])
			end,
		})
	end
	mods[#mods].after = function(h)
		h.closeSheets()
	end
	local at = #STATES + 1
	for i, st in STATES do
		if st.name == "guide" then
			at = i + 1
		end
	end
	for i, st in mods do
		table.insert(STATES, at + i - 1, st)
	end
end

States.list = STATES
States.overlay = overlay
States.hunterLife = hunterLife

-- is this state for the pack being driven?
-- The creator's two spins (BitLeveling's FAMILY and TALENT steps), if they're there and not done:
-- BE BORN stays locked until both are. A creator without the steps is left alone.
function States.spins(h)
	local sn = h.state.surnames
	local spun = sn and sn.birth and sn.birth.spins and next(sn.birth.spins) ~= nil
	if h.has("Tab_family") and not spun then
		h.press("Tab_family")
		h.wait(0.3)
		h.press("FamilySpin")
		h.wait(3)
	end
	if h.has("Tab_talent") and not (h.state.talent and h.state.talent.spun) then
		h.press("Tab_talent")
		h.wait(0.3)
		h.press("TalentSpin")
		h.wait(4.5)
	end
end

function States.forPack(s, pack: string): boolean
	if s.pack == nil then
		return true
	end
	if s.pack == "other" then
		return pack ~= "BitLeveling"
	end
	return s.pack == pack
end

return States
