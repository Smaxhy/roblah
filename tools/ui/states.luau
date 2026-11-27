--[[
	THE STATES THE UI RIG DRIVES THE GAME TO (tools/ui/screens.luau takes a picture of each;
	tests/ui_check.luau checks each one built). In the order a player gets there: the title, the
	life creator, being born, the HUD a few years in, the cards (an everyday one, Gate incidents of
	every kind), a check, a fight, a boss battle, the sheets and side panels, Hunter News, the
	market, settings, the guide, a prompt, and the end of the life.

		local States = require("./states")
		for _, s in States.list do ... s.run(h) ... end      (s.pack: only for that pack; "other":
		                                                      only for packs that aren't BitLeveling)
]]

local roblox = require("@lune/roblox")
local Vector2, UDim2, Enum = roblox.Vector2, roblox.UDim2, roblox.Enum

local States = {}
States.pack = "BitLeveling" -- set by the driver before it runs them

local function hunterLife(h, rankForm: string?, class: string?)
	-- a grown-up awakened Hunter: the form is the licence (E to S), the flag the class
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "stat", stat = "vitality", value = 400 })
	h.admin({ op = "form", id = rankForm or "hunter_c" })
	h.admin({ op = "flag", id = "class_" .. (class or "fighter") })
	h.admin({ op = "flag", id = "aw_done" })
	local life = h.serverLife()
	if life and life.gw then
		life.gw.class = class or "fighter"
	end
	h.pushLife()
	h.clearPending()
end

-- a full-screen layer of its own (the live city opens the news board and the market on one)
local function overlay(h)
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
		name = "menu",
		note = "PLAY opens the main menu.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Play"), "no PLAY")
			h.wait(1.2)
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
				h.assert(h.pressText("NEW LIFE"), "no NEW LIFE on the menu")
				h.wait(0.5)
				h.assert(h.pressText("BEGIN"), "no BEGIN on the new life page")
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
		name = "creator-class",
		note = "The creator's class and talent tab: leanings toward the six classes, the talent card.",
		run = function(h)
			h.assert(h.press("Tab_sins"), "no Sins / class tab")
			h.wait(0.6)
			h.quiet()
		end,
	},
	{
		name = "birth",
		note = "Born: the reveal (family, city, talent, the name).",
		settle = 0,
		run = function(h)
			h.assert(h.press("BeBorn"), "no BE BORN")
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
		name = "hud",
		note = "A life twelve years in: the life column, the log, the stats, the dock.",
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
			h.liveYears(12)
			h.closeSheets()
			h.quiet()
		end,
	},
	{
		name = "event",
		note = "An everyday card from a life (a choice, a check, a fight).",
		run = function(h)
			h.clearPending()
			local ok = pcall(h.admin, { op = "event", id = "life_school_fight" })
			if not ok then
				h.liveYears(1)
			end
			h.wait(0.8)
			h.quiet()
		end,
	},
	{
		name = "hunter-hud",
		note = "A C-rank Fighter at 24: rank badge and class on the HUD.",
		run = function(h)
			h.clearPending()
			hunterLife(h, "hunter_c", "fighter")
			h.wait(0.5)
			h.quiet()
		end,
	},
	{
		name = "incident-city",
		note = "A Gate opens in the street in front of you: a B-rank Gate card.",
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
		note = "A check (a stat against the odds): the coins and the result.",
		settle = 0,
		run = function(h)
			h.assert(h.choice("licence") or h.choice("crowd") or h.pickChoice(true), "no check on the card")
			h.wait(1.6)
		end,
	},
	{
		name = "incident-break",
		note = "A Dungeon Break around you: an A-rank break card with its danger stripe.",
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
		note = "The fight choice tapped: how do you fight? Each way in with its odds.",
		run = function(h)
			h.assert(h.choice("Fight") or h.choice("Hold the line"), "no fight on the card")
			h.wait(0.4)
			h.assert(h.has("Approach"), "no approach picker under the fight")
		end,
	},
	{
		name = "fight",
		note = "The fight screen (an incident's fight), mid-fight.",
		settle = 0,
		run = function(h)
			if h.has("Approach") then
				h.approach(1)
			else
				h.assert(h.choice("Fight") or h.choice("Hold the line"), "no fight on the card")
				h.wait(0.2)
				if h.has("Approach") then
					h.approach(1)
				end
			end
			h.wait(2.6)
		end,
	},
	{
		name = "fight-end",
		note = "The fight is over: the result and Continue.",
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
		note = "A boss fought in turns: HP bars, the telegraphed move, the moves.",
		run = function(h)
			h.closeEvent()
			h.clearPending()
			h.admin({ op = "battle", id = "orc_warlord" })
			h.wait(1.5)
			h.assert(h.has("BattleView"), "no battle screen")
		end,
	},
	{
		name = "battle-turn",
		note = "After a turn: the hits land, the boss's next move is telegraphed.",
		run = function(h)
			h.assert(h.press("Move_1"), "no first move")
			h.wait(3)
		end,
	},
	{
		name = "activities",
		note = "The activities sheet.",
		run = function(h)
			for _ = 1, 3 do
				if not h.has("BattleView") then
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
				end
				h.wait(1)
				for _ = 1, 30 do
					if not h.has("BattleView") then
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
			h.assert(h.has("Sheet"), "no activities sheet")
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
		note = "Hunter News, the ENDINGS tab: fates found and hints.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.pressText("ENDINGS"), "no ENDINGS tab")
			h.wait(0.6)
		end,
	},
	{
		name = "market",
		note = "The Hunters' Market.",
		pack = "BitLeveling",
		run = function(h)
			h.ui("HunterBoard").close()
			h.wait(0.2)
			-- something to sell and something listed: a frost saber in the stash, a shiny blade on
			-- the market
			for _, id in { "w_frostbite_saber_2", "w_warlord_blade_3_s", "w_crystal_longsword_1" } do
				pcall(h.admin, { op = "gear", id = id })
			end
			pcall(h.call, "mkSell", { gear = "w_warlord_blade_3_s", price = 240 })
			local Market = h.ui("MarketUI")
			Market.open(overlay(h), function(action, payload)
				return h.call(action, payload)
			end, nil)
			h.wait(0.8)
		end,
	},
	{
		name = "market-sell",
		note = "The Hunters' Market, SELL: your weapons with a price box.",
		pack = "BitLeveling",
		run = function(h)
			h.assert(h.press("Tab_sell"), "no SELL tab")
			h.wait(0.4)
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
			local panel = Kit.panel({ Name = "Widgets", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 360), AutomaticSize = Enum.AutomaticSize.None, Parent = gui }, nil, Theme.colors.accent)
			local function row(y: number, items)
				for i, w in items do
					w.Position = UDim2.fromOffset(24 + (i - 1) * 86, y)
					w.Parent = panel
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
			stars.Position = UDim2.fromOffset(24, 270)
			stars.Parent = panel
			local pill = UI.rankPill(6, "S-RANK HUNTER", 26)
			pill.Position = UDim2.fromOffset(200, 268)
			pill.Parent = panel
			local strip = UI.hazard(panel, Theme.colors.crimson, 8)
			strip.Position = UDim2.new(0, 0, 1, -8)
			h.wait(0.3)
		end,
	},
	{
		name = "settings",
		note = "Settings.",
		run = function(h)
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
		name = "surnames",
		note = "The family name spin.",
		run = function(h)
			h.quiet()
			h.actions.openSurnames()
			h.wait(0.8)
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
			h.admin({ op = "kill" })
			h.wait(1)
			-- (a death from the mod menu goes straight to the record: the scene the game plays on a
			-- death in a life is played here on the same dead life)
			local life = h.state.life
			h.assert(life and not life.alive, "the life didn't end")
			local DeathScene = h.ui("DeathScene")
			local layer = h.ctx.cinemaLayer
			h.vtask.spawn(function()
				DeathScene.play(h.ctx, layer, { life = life, cause = life.cause or "Taken by something nobody saw coming" })
			end)
			h.waitFor(function()
				return h.has("DeathScene")
			end, 5, "no death scene")
			h.wait(4.2)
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
}

States.list = STATES
States.overlay = overlay
States.hunterLife = hunterLife

-- is this state for the pack being driven?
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
