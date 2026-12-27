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
			if k == "GetPropertyChangedSignal" or k == "GetAttributeChangedSignal" then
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
-- (the two model calls Lune hasn't got, as tests/outfits_check makes them)
roblox.implementMethod("Model", "GetPivot", function(self)
	local p = self.PrimaryPart or self:FindFirstChildWhichIsA("BasePart", true)
	return if p then p.CFrame else roblox.CFrame.new()
end)
roblox.implementMethod("Model", "PivotTo", function(self, to)
	local by = to * self:GetPivot():Inverse()
	for _, d in self:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = by * d.CFrame
		end
	end
end)
local hairCache = I.new("Folder")
hairCache.Name = "HunterHairCache"
local SPAWNED = setmetatable({}, { __mode = "k" })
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
	-- (a spawned thread that waits is left standing there: a wait that came back at once turned every
	-- "look again next frame" loop, the option pictures' for one, into one that never ended)
	task = { spawn = function(f, ...)
		local t = coroutine.create(f)
		SPAWNED[t] = true
		local fine, e = coroutine.resume(t, ...)
		if not fine then
			error(e, 0)
		end
		return t
	end, delay = function() end, wait = function()
		if SPAWNED[coroutine.running()] then
			coroutine.yield()
		end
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
	modeName = "Medium", gateYear = 10, beforeGates = false, city = "Seoul", country = "Korea", rank = "C", rewritten = false,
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
-- (builds) wearables in the Auction House: a listing's card under WEARABLES, its detail (slot,
-- grade, rarity, stats, set, synergy, against what's worn), the bought moment, the SELL tab's
-- WEARABLES and a worn piece's sell form and confirm; no {token} and no "nil" in any word
local Wearables = Loader.require(shared.Hunter.Wearables)
local function wearView(id: string, extra: any?): any
	local w = assert(Wearables.find(id), id)
	local set = w.set and Wearables.setById[w.set]
	local v = { kind = "accessory", gear = id, name = w.name, label = w.name, grade = w.gradeLetter, stars = 0, enchants = {}, slot = w.slot, class = if w.class ~= "any" then w.class else nil, setName = set and set.name, visual = Wearables.visualOf(w), rarity = w.rarity, effect = Wearables.effect(w), desc = w.desc, value = Wearables.worth(id) }
	for k, x in extra or {} do
		v[k] = x
	end
	return v
end
local wearRows = {
	wearView("wr_starlit_signet", { id = "W1", mode = "auction", price = 300, minBid = 315, buyout = 720, left = 3600 * 5, bids = 2, seller = "Someone" }),
	wearView("wr_lich_s_tattered_mantle", { id = "W2", mode = "fixed", price = 24000, buyout = 24000, left = 3600 * 40, bids = 0, seller = "Someone" }),
	wearView("wr_nightveil_mask", { id = "W3", mode = "auction", price = 70, minBid = 74, left = 900, bids = 1, seller = "Someone" }),
}
local wearMarket = table.clone(sampleMarket)
wearMarket.browse = { rows = wearRows, page = 1, pages = 1, total = #wearRows, sort = "ending" }
wearMarket.sellables = table.clone(sampleMarket.sellables)
wearMarket.sellables.accessories = {
	wearView("wr_wildwind_feathered_band", { equipped = false, suggest = { worth = 78, prefill = 78 } }),
	wearView("wr_recruit_s_steel_band", { equipped = true, suggest = { worth = 2, prefill = 2 } }),
	wearView("wr_nightveil_ring", { equipped = true, suggest = { worth = 78, recent = 90, sales = 2, prefill = 90 } }),
}
local function marketRoot(): any
	return assert(unwrap(gui):FindFirstChild("Market", true), "no Market screen")
end
local function wordsOf(root: any, what: string): (number, string?)
	local n, bad = 0, nil
	for _, d in unwrap(root):GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			n += 1
			if bad == nil and (string.match(d.Text, "{%a%w*}") or string.find(d.Text, "%f[%w]nil%f[%W]")) then
				bad = what .. ": " .. d.Name .. " = " .. string.sub(d.Text, 1, 90)
			end
		end
	end
	return n, bad
end
local function hasText(root: any, word: string): boolean
	for _, d in unwrap(root):GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and string.find(d.Text, word, 1, true) then
			return true
		end
	end
	return false
end
local okW, eW = pcall(function()
	local handle = MarketUI.open(gui, function(action)
		if action == "mkOpen" or action == "mkSearch" then
			return { ok = true, market = wearMarket }
		end
		return { ok = true }
	end, function() end)
	handle.filter("kind", "accessory")
	assert(hasText(marketRoot(), "Starlit Signet"), "no wearable card")
	local _, bad = wordsOf(marketRoot(), "browse")
	assert(bad == nil, bad)
	handle.detail(nil, "wr_starlit_signet")
	assert(unwrap(gui):FindFirstChild("Detail", true), "no detail")
	assert(unwrap(gui):FindFirstChild("Slot", true), "no slot chip")
	assert(unwrap(gui):FindFirstChild("SetBox", true), "no set box")
	assert(unwrap(gui):FindFirstChild("Synergy", true), "no synergy line")
	assert(unwrap(gui):FindFirstChild("Stat_intelligence", true) or unwrap(gui):FindFirstChild("Compare", true), "no compare")
	assert(hasText(marketRoot(), "YOU WEAR"), "no compare with the ring worn")
	_, bad = wordsOf(marketRoot(), "detail")
	assert(bad == nil, bad)
	handle.bought(nil, nil, "wr_lich_s_tattered_mantle")
	assert(hasText(marketRoot(), "WARDROBE"), "no wardrobe in the bought moment")
	_, bad = wordsOf(marketRoot(), "bought")
	assert(bad == nil, bad)
	local b = unwrap(gui):FindFirstChild("Bought", true)
	if b then
		b:Destroy()
	end
	handle.sell(0)
	assert(unwrap(gui):FindFirstChild("WearHeading", true) and unwrap(gui):FindFirstChild("SellWear3", true), "no WEARABLES on the SELL tab")
	assert(hasText(marketRoot(), "WORN"), "a worn piece doesn't say so")
	_, bad = wordsOf(marketRoot(), "sell list")
	assert(bad == nil, bad)
	handle.sell(1, "fixed", "wr_nightveil_ring")
	assert(unwrap(gui):FindFirstChild("SellHead", true), "no sell form")
	_, bad = wordsOf(marketRoot(), "sell form")
	assert(bad == nil, bad)
	MarketUI.close()
end)
check(okW, "the Auction House's wearables: a card under WEARABLES, its detail (slot, set, synergy, against what's worn), the bought moment, the SELL tab's WEARABLES and a worn ring's sell form, with no {token} or nil", eW)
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
-- the BUY and SELL tabs, a weapon's level, and away from a forge: every waiting button says why
local okFB, eFB = pcall(function()
	local poorLife = { alive = true, money = 1, age = 20, gear = { weapon = "w_frostbite_saber_2+keen1" }, stash = { "w_shortsword_1" }, mats = { crystals = 0, cores = { 0, 0, 0, 0, 0, 0 } }, weaponXp = { ["w_frostbite_saber_2+keen1"] = 400 } }
	local function forgeView(away: boolean): any
		local v = Forge.view(poorLife)
		v.away = if away then "Walk to a forge to work here." else nil
		v.at = if away then nil else "city"
		v.shop = {
			{ id = "w_shortsword_1", name = "Shortsword", price = 3, enabled = false, reason = "Needs 3 million won", grade = "E", rank = 1, class = "fighter", stars = 1, power = 1.2, family = "Sword" },
			{ id = "w_twin_comets_2", name = "Twin Comets", price = 5000, enabled = true, grade = "S", rank = 6, class = "mage", stars = 2, power = 40, family = "Orb", shelf = true },
		}
		v.sell = {
			{ id = "w_frostbite_saber_2+keen1", name = "Frostbite Saber", stars = 2, pay = 40, inHand = true, enabled = false, reason = "It's in your hand." },
			{ id = "w_shortsword_1", name = "Shortsword", stars = 1, pay = 1, inHand = false, enabled = true },
		}
		v.class = "fighter"
		return v
	end
	for _, away in { false, true } do
		local handle = ForgeUI.open(gui, function()
			return { ok = true, forge = forgeView(away) }
		end, function() end, forgeView(away))
		local root = unwrap(gui):FindFirstChild("Forge", true)
		assert(root, "no Forge")
		assert(hasText(root, "Level ") and hasText(root, "weapon power"), "no weapon level on the card")
		assert(root:FindFirstChild(if away then "Away" else "Why", true), "a FORGE button that waits doesn't say why")
		assert(not hasText(root, " M won"), "money said as 'M won', not the game's own way")
		local _, bad = wordsOf(root, "forge weapon")
		assert(bad == nil, bad)
		if away then
			assert(root:FindFirstChild("Away", true), "away from a forge: no word on where to go")
		end
		handle.tab("buy")
		assert(root:FindFirstChild("Item_w_shortsword_1", true), "BUY: no picture of the weapon for sale")
		assert(not root:FindFirstChild("Item_w_twin_comets_2", true), "BUY shows the life's own class first")
		handle.pick("buy", "w_shortsword_1")
		assert(hasText(root, "Shortsword") and hasText(root, "yours") and root:FindFirstChild(if away then "Away" else "Why", true), "BUY: the picked weapon isn't named, compared with yours, or waits without a why")
		_, bad = wordsOf(root, "forge buy")
		assert(bad == nil, bad)
		handle.tab("sell")
		handle.pick("sell", "w_frostbite_saber_2+keen1")
		assert(hasText(root, "Frostbite Saber") and hasText(root, "workshop pays") and root:FindFirstChild(if away then "Away" else "Why", true), "SELL: nothing to pick, or the one in hand without a why")
		_, bad = wordsOf(root, "forge sell")
		assert(bad == nil, bad)
		ForgeUI.close()
	end
end)
check(okFB, "the Forge's BUY and SELL tabs, a weapon's level, money in words, and a why under every waiting button (at a forge and away)", eFB)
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
