--[[
	Opens the BitLeveling client screens (UI/HunterBoard, UI/R6Creator) on @lune/roblox GUI
	instances with sample data: every class and property they set is checked against Roblox's API.
		lune run tests/live_ui_check
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance

-- @lune/roblox has real classes and properties but no events: a thin proxy answers events
-- (Activated, MouseEnter...) with a stub signal and passes everything else to the real instance
local signalStub = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
local REAL = setmetatable({}, { __mode = "k" })
local function unwrap(v)
	return REAL[v] or v
end
local EVENTS = { Activated = true, MouseEnter = true, MouseLeave = true, MouseButton1Click = true, Changed = true, Triggered = true, Died = true, DescendantAdded = true, Running = true, StateChanged = true, ChildAdded = true, ChildRemoved = true, FocusLost = true, InputBegan = true, InputChanged = true, InputEnded = true, SelectionGained = true, SelectionLost = true, Destroying = true, MouseButton1Down = true, MouseButton1Up = true }
local function wrap(real)
	local proxy = {}
	REAL[proxy] = real
	return setmetatable(proxy, {
		__index = function(_, k)
			if EVENTS[k] then
				return signalStub
			end
			if k == "GetPropertyChangedSignal" then
				return function()
					return signalStub
				end
			end
			local v = real[k]
			if type(v) == "function" then
				return function(_, ...)
					local args = table.pack(...)
					for i = 1, args.n do
						args[i] = unwrap(args[i])
					end
					return v(real, table.unpack(args, 1, args.n))
				end
			end
			return v
		end,
		__newindex = function(_, k, v)
			real[k] = unwrap(v)
		end,
	})
end
local ProxyInstance = { new = function(className, parent)
	local r = roblox.Instance.new(className)
	if parent then
		r.Parent = unwrap(parent)
	end
	return wrap(r)
end }

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local hairCache = I.new("Folder")
hairCache.Name = "HunterHairCache"
local signal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
Loader.globals = {
	Instance = ProxyInstance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, TweenInfo = { new = function(...)
		return { ... }
	end },
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, wait = function()
		return 0
	end, defer = function(f, ...)
		f(...)
	end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function(_, child)
				if child == "HunterHairCache" then
					return hairCache
				end
				return shared
			end, FindFirstChild = function(_, child)
				return if child == "LifeSim" then shared else nil
			end }
		elseif name == "RunService" then
			return { RenderStepped = signal, Heartbeat = signal }
		elseif name == "TweenService" then
			return { Create = function()
				return { Play = function() end }
			end }
		end
		return {}
	end },
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Board = Loader.require(client.UI.HunterBoard)
local Creator = Loader.require(client.UI.R6Creator)
local MarketUI = Loader.require(client.UI.MarketUI)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Looks = Loader.require(shared.Hunter.Looks)

local fails = 0
local function check(ok, msg, err)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok then "" else ": " .. tostring(err)))
	if not ok then
		fails += 1
	end
end

local gui = ProxyInstance.new("ScreenGui")
local sampleBoard = {
	modeName = "Normal World", gateYear = 10, beforeGates = false, city = "Seoul", country = "Korea", rank = "C", rewritten = false,
	news = { { year = 10, tag = "canon", tone = "strange", text = "The Association confirms Korea's 10th S-rank Hunter." }, { year = 10, tag = "local", tone = "danger", text = "DUNGEON BREAK at Hongdae's main street." } },
	recent = { { n = 1, year = 10, rank = 3, kind = "gate", place = "Hongdae", city = "Seoul", outcome = "break_contained", dead = 4, broke = true, player = { role = "fought", won = true } } },
	history = { { kind = "awakened", age = 17, rank = 3, class = "fighter" }, { kind = "break", age = 24, rank = 3, place = "Hongdae", role = "fought" } },
	counts = { witnessed = 3, survived = 3, raids = 1, red = 0, double = 0, saved = 2 },
}
local okB, eB = pcall(Board.open, gui, function(action)
	if action == "hwBoard" then
		return { ok = true, board = sampleBoard }
	end
	return nil
end, { { id = 1, rank = 3, stage = "escalated", label = "the plaza", headline = "DUNGEON BREAK at the plaza", broke = true } })
check(okB, "the Hunter news board opens and fills", eB)
local okC, eC = pcall(Creator.open, gui, function(action)
	if action == "r6Get" then
		return { ok = true, look = Looks.DEFAULT }
	end
	return { ok = true }
end, R6Rig)
check(okC, "the R6 creator opens, builds its preview and every option tab", eC)
-- the Auction House (client/UI/AuctionUI under the market's name): a view the way the server
-- sends it (server/AuctionHouse), and every tab, the bid box and the sell form
local saber = { kind = "weapon", gear = "w_frostbite_saber_2+keen3", name = "★★ Frostbite Saber (Keen III)", label = "★★ Frostbite Saber", base = "frostbite_saber", stars = 2, shiny = false, grade = "B", family = "Sword", class = "fighter", element = "frost", power = 9.5, effect = "+9 base (strength).", rarity = "rare", value = 630, enchants = { { key = "keen", id = "keen", lv = 3, name = "Keen III", color = { 225, 235, 255 } } } }
local function listing(base: any, extra: any): any
	local v = table.clone(base)
	for k, x in extra do
		v[k] = x
	end
	return v
end
local rows = {
	listing(saber, { id = "L1", mode = "auction", price = 300, minBid = 315, buyout = 900, left = 3600 * 5, bids = 2, seller = "Someone" }),
	listing(saber, { id = "L2", mode = "fixed", price = 800, buyout = 800, left = 600, bids = 0, seller = "Someone" }),
	{ id = "L3", kind = "crystals", name = "250 mana crystals", qty = 250, unit = 2, grade = "E", enchants = {}, rarity = "rare", mode = "fixed", price = 480, buyout = 480, left = 400, bids = 0, seller = "Someone" },
	listing(saber, { id = "L4", mode = "auction", price = 120, minBid = 120, left = 90, bids = 0, seller = "You", mine = true }),
}
local sampleMarket = {
	mode = "worldwide", worldwide = true, alive = true, money = 1200, wallet = 0, held = 315, fee = 0.1, deposit = 0.01, hours = { 12, 24, 48 },
	limits = { listings = 8, bids = 20, listed = 1, bidding = 1 },
	browse = { rows = rows, page = 1, pages = 2, total = 24, sort = "ending" },
	listings = rows,
	sellables = { weapons = { listing(saber, { equipped = true, suggest = { worth = 630, recent = 700, sales = 4, prefill = 700 } }) }, crystals = 40, cores = { 2, 0, 1, 0, 0, 0 }, crystalSuggest = { worth = 2 }, coreSuggest = { { worth = 10 }, { worth = 21 }, { worth = 48 }, { worth = 123 }, { worth = 383 }, { worth = 3018 } } },
	myListings = { listing(rows[4], { status = "live", deposit = 13, canCancel = true }) },
	myBids = { listing(rows[1], { status = "live", myBid = 300, leading = true }), listing(rows[2], { status = "live", myBid = 200, outbid = true, mode = "auction" }) },
	history = { { why = "won", ago = 30, text = "You won a saber for 300 million won.", item = saber }, { why = "outbid", ago = 4000, text = "Outbid: your 200 came back." } },
	locker = { listing(saber, {}) },
	catalog = { classes = { { id = "fighter", name = "Fighter" } }, families = { fighter = { { id = "sword", name = "Sword" } } }, elements = { { id = "frost", name = "Frost" } }, enchants = { { id = "keen", name = "Keen" } }, grades = { "E", "D", "C", "B", "A", "S" } },
}
local okM, eM = pcall(function()
	local handle = MarketUI.open(gui, function(action)
		if action == "mkOpen" or action == "mkSearch" then
			return { ok = true, market = sampleMarket }
		end
		return { ok = true }
	end, function() end)
	handle.bid()
	handle.sell(1, "auction")
	handle.filter("class", "fighter")
	for _, t in { "listings", "bids", "history", "sell", "browse" } do
		handle.tab(t)
	end
	local closed = table.clone(sampleMarket)
	closed.closed, closed.mode = true, "closed"
	MarketUI.close()
	MarketUI.open(gui, function()
		return { ok = true, market = closed }
	end, function() end)
	MarketUI.close()
end)
check(okM, "the Auction House opens: browse, a bid, sell (an auction), filters, my listings, my bids, history, and closed", eM)
-- (v0.20) the Forge: a weapon in hand with an Infusion and Keen, a stash, materials
local ForgeUI = Loader.require(client.UI.ForgeUI)
local Forge = Loader.require(shared.Hunter.Forge)
local forgeLife = { alive = true, money = 50000, gear = { weapon = "w_frostbite_saber_3_s+infuse_fire2+keen3" }, stash = { "w_shortsword_1", "w_twin_comets_2" }, mats = { crystals = 400, cores = { 2, 2, 2, 2, 1, 0 } } }
local okF, eF = pcall(function()
	local handle = ForgeUI.open(gui, function()
		return { ok = true, forge = Forge.view(forgeLife) }
	end, function() end)
	handle.pick("bane_beasts")
	handle.tab("list")
	handle.tab("rules")
	handle.tab("weapon")
end)
check(okF, "the Forge opens: a weapon's numbers, stars, enchants, costs, the catalog, every tab", eF)
local count = 0
for _, d in unwrap(gui):GetDescendants() do
	if d:IsA("GuiObject") then
		count += 1
	end
end
print(string.format("        %d GUI objects", count))
if fails > 0 then
	process.exit(1)
end
