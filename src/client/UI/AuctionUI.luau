--[[
	THE AUCTION HOUSE SCREEN (BitLeveling): weapons, wearables and materials bought and sold on
	every server,
	laid out like a shop window: you see what you'd get before you read about it.
	Other players sell here, and so do THE CITY'S PEOPLE (server/AuctionHouse/City): each with a face,
	a name, what they do, why they sell it, and a small CITY tag; so it is never empty.
		BROWSE       a storefront. Category tabs across the top (everything, weapons, wearables,
		             crystals, cores), who sells (everyone, the city, players), the sort (FOR YOU
		             first: what helps you most), and the rest under FILTERS (class, grade, family,
		             stars, shine, element, enchant, a price range). On the first page THE BEST FOR
		             YOU TODAY, large, with one button, then a row or two to catch the eye: ENDING
		             SOON, HOT (the most bids), THE BEST ON SALE. Then every listing as a card in a
		             grid (GRID) or a row (LIST): a live 3D model of the item (UI/ItemPreview) in its
		             rarity's frame, its name, grade and stars, what it does for you against what you
		             wear, who sells it, its price or high bid and its timer. A card opens its DETAIL.
		             (A look every now and then keeps the cards that are still there: only what
		             changed moves, nothing blinks.)
		DETAIL       the item large, turning (drag it), every number it has, COMPARED with the
		             weapon in your hand (green better, red worse), its enchants explained, who
		             sells it, its bids as a little chart, and what it's worth against its price.
		             A WEARABLE (ring, mask, mantle...) turns on a small stand in its rarity's
		             colour, with its slot, grade, rarity, stats, set (and which pieces of it you
		             own) and its build synergy, COMPARED with what you wear in that slot.
		             Who sells it stands beside it with their reason; OFFER LESS talks about the
		             price (once a listing: they say yes, meet you in the middle, or no).
		             PLACE BID and BUY NOW ask first: a confirmation that shows exactly what you
		             get and what you pay (the house's fee is the seller's; yours is the price),
		             and your money after. A buy, or a win, is a moment: the item flies into your
		             stash.
		SELL         SELLS WELL TODAY: what you own and would never miss, who wants it and what it
		             brings. Then your weapons, wearables (a worn piece says so: selling it takes it
		             off) and materials: SELL NOW, or GET MORE (its model large) in one of two ways. THE CITY
		             BIDS: its people bid on it, one against the other, for about five minutes, never
		             under your lowest price. PLAYERS BUY: FIXED PRICE or AUCTION (a start, an optional
		             buyout, 12/24/48 hours), the suggested price (its worth, and recent sales), the
		             deposit, and the fee and what you'd get, before listing.
		MY LISTINGS  what you have up (TAKE BACK while nobody has bid; WATCH the city bid), what
		             somebody of the city offers for it (SELL or no thanks), and what waits for you
		MY BIDS      your bids: leading or outbid, and the time left (RAISE to bid again)
		HISTORY      what you won, sold, got back
	The top line says whether the house is WORLDWIDE (every server) or THIS SERVER ONLY (the
	stand-in when Roblox's stores can't be reached: Studio without API access). The server does
	every check (server/AuctionHouse); this only asks. Nothing here is left to chance: what a card
	shows is exactly what you get. Drawn in the Hunter style (UI/HunterUi); buttons move with
	UI/Motion (no double submit, a spinner while it waits).
		AuctionUI.open(gui, call, toast?) -> handle   AuctionUI.close()   AuctionUI.isOpen()
		AuctionUI.refresh()                 (a push said something changed)
	client/UI/MarketUI is this screen under the old market's name.
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local HunterUi = require(script.Parent:WaitForChild("HunterUi"))
local WeaponCard = require(script.Parent:WaitForChild("WeaponCard"))
local ItemPreview = require(script.Parent:WaitForChild("ItemPreview"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Pieces = require(script.Parent:WaitForChild("MarketPieces"))
local PutOn = require(script.Parent:WaitForChild("PutOn")) :: any
local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local AuctionUI = {}
local open: Frame? = nil
local refreshHook: (() -> ())? = nil

local GOLD = Theme.tint.gold
local MANA = Theme.tint.blue
local GOOD = Theme.tint.green
local BAD = Theme.tint.red
local RARITY = Theme.rarity
local WHY = {
	won = { "WON", GOOD },
	bought = { "BOUGHT", GOOD },
	sold = { "SOLD", GOLD },
	outbid = { "OUTBID", Theme.tint.blue },
	expired = { "UNSOLD", Theme.tint.sub },
	cancelled = { "TAKEN BACK", Theme.tint.sub },
	returned = { "RETURNED", Theme.tint.sub },
	refunded = { "REFUNDED", Theme.tint.blue },
	unsold = { "NOBODY WANTED IT", Theme.tint.sub },
	gift = { "GIVEN", GOOD },
	quick = { "SOLD", GOLD },
	migrated = { "OLD MARKET", Theme.tint.sub },
}
local SORTS = { { "you", "FOR YOU" }, { "ending", "ENDING SOON" }, { "price", "PRICE: LOW FIRST" }, { "price_desc", "PRICE: HIGH FIRST" }, { "newest", "NEWEST" } }
local CATEGORIES = { { nil, "EVERYTHING", "all" }, { "weapon", "WEAPONS", "weapon" }, { "accessory", "WEARABLES", "accessory" }, { "crystals", "CRYSTALS", "crystals" }, { "cores", "CORES", "cores" } }
local WEAR_COLOR = Theme.rarity.epic
local CLASS_ORDER = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
local LETTERS = { "E", "D", "C", "B", "A", "S" }

local function num(n: number?): string
	local s = tostring(math.floor(n or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
-- money in words (Engine/Money: past a thousand million it's billions), and as a tight tag
local Money = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Engine"):WaitForChild("Money"))
local function cash(n: number?): string
	return Money.say(n or 0)
end
local function short(n: number?): string
	return Money.short(n or 0)
end
local function left(s: number?): string
	s = math.max(0, math.floor(s or 0))
	if s <= 0 then
		return "ending"
	elseif s >= 3600 then
		return string.format("%dh %02dm", s // 3600, (s % 3600) // 60)
	elseif s >= 60 then
		return string.format("%dm %02ds", s // 60, s % 60)
	end
	return string.format("%ds", s)
end
local function ago(s: number?): string
	s = math.max(0, math.floor(s or 0))
	if s < 60 then
		return "just now"
	elseif s < 3600 then
		return string.format("%dm ago", s // 60)
	elseif s < 86400 then
		return string.format("%dh ago", s // 3600)
	end
	return string.format("%dd ago", s // 86400)
end
local function hex(c: Color3): string
	return string.format("%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function pct(x: number?): string
	return tostring(math.floor((x or 0) * 100 + 0.5)) .. "%"
end
local function gradeIndex(g: any): number
	if type(g) == "number" then
		return math.clamp(g, 1, 6)
	end
	return table.find(LETTERS, tostring(g or "E")) or (if g == "SYSTEM" then 7 else 1) -- (above S: Hunter/Weapons.OVER)
end
-- what a listing's item looks like to ItemPreview
local function previewItem(v: any): any
	if v.kind == "weapon" then
		return { kind = "weapon", id = v.gear or v.base or "" }
	elseif v.kind == "accessory" then
		return { kind = "accessory", id = v.gear or "" }
	elseif v.kind == "crystals" then
		return { kind = "crystal", grade = 3 }
	end
	return { kind = "core", grade = v.coreGrade or gradeIndex(v.grade) }
end
-- a weapon's own name, without its stars, shine and enchants (a card's facts line and chips
-- say those, so a small card's name stays short enough to read whole)
local function plainName(v: any): string
	if v.kind == "weapon" and v.base then
		local W = WeaponCard.weapons()
		local w = W and W.byId and W.byId[v.base]
		if w and w.name then
			return w.name
		end
	end
	return v.name or v.label or "?"
end
-- the name a card shows: an enchanted weapon's without its "(enchants)" (its chips show them)
local function cardName(v: any): string
	if v.kind == "weapon" and type(v.enchants) == "table" and #v.enchants > 0 and v.label then
		return v.label
	end
	return v.name or v.label or "?"
end
-- a listing's weapon buff (Hunter/WeaponBuffs), from its gear id
local function buffOf(v: any): any?
	if type(v) ~= "table" or v.kind ~= "weapon" then
		return nil
	end
	return v.buff or WeaponCard.buffOf(v.gear)
end
local function colorOf(v: any): Color3
	if v.kind == "weapon" then
		return ItemPreview.rarity(v.stars, v.shiny).color
	elseif v.kind == "accessory" then
		return ItemPreview.rarityColor(v.rarity)
	elseif v.kind == "crystals" then
		return MANA
	end
	return ItemPreview.gradeColor(v.coreGrade or gradeIndex(v.grade))
end

-- ── (builds) a wearable's own numbers, from Hunter/Wearables (shared with the client) ──
local function wearMod(): any?
	local M = ItemPreview.wearHunter()
	return M and M.Wearables or nil
end
local function wearDef(v: any): any?
	local W = wearMod()
	return W and W.find(v and v.gear) or nil
end
local function slotName(v: any): string
	local W = wearMod()
	local k = v.slot or (wearDef(v) and wearDef(v).slot) or ""
	return (W and W.KIND_NAMES[k]) or (if k ~= "" then string.upper(string.sub(k, 1, 1)) .. string.sub(k, 2) else "Wearable")
end
local function rarityName(r: string?): string
	local W = wearMod()
	return (W and W.RARITY_NAMES[r or "common"]) or string.upper(string.sub(r or "common", 1, 1)) .. string.sub(r or "common", 2)
end
-- a set's name with the word set after it, once ("Stormchaser's Travelling Set" has it already)
local function setWord(name: string): string
	return if string.find(string.lower(name), "set$") then name else name .. " set"
end
-- its numbers as rows the compare can line up: { key = n }, and how each reads
local WEAR_ROWS = {
	{ "strength", "Strength", "+%d" },
	{ "agility", "Agility", "+%d" },
	{ "intelligence", "Intelligence", "+%d" },
	{ "willpower", "Mana", "+%d" },
	{ "charisma", "Charisma", "+%d" },
	{ "luck", "Luck", "+%d" },
	{ "maxHealth", "Max Vitality", "+%d" },
	{ "hit", "Hit chance", "+%d%%" },
	{ "guard", "Damage taken", "-%d%%" },
	{ "mana", "Max MP", "+%d" },
	{ "regen", "MP comes back", "+%d%%" },
	{ "critDmg", "Crit damage", "+%d%%" },
	{ "r_fire", "Fire damage taken", "-%d%%" },
	{ "r_frost", "Frost damage taken", "-%d%%" },
	{ "r_lightning", "Lightning damage taken", "-%d%%" },
	{ "r_venom", "Venom damage taken", "-%d%%" },
	{ "r_void", "Void damage taken", "-%d%%" },
}
local function wearNumbers(w: any?): { [string]: number }
	local out: { [string]: number } = {}
	local W = wearMod()
	if not (W and w) then
		return out
	end
	local ok, s = pcall(W.stats, w)
	if not ok or type(s) ~= "table" then
		return out
	end
	for stat, n in s.wear or {} do
		out[stat] = n
	end
	if (s.maxHealth or 0) > 0 then
		out.maxHealth = s.maxHealth
	end
	if (s.wearHeads or 0) > 0 then
		out.hit = s.wearHeads
	end
	if s.wearGuard and s.wearGuard < 1 then
		out.guard = math.floor((1 - s.wearGuard) * 100 + 0.5)
	end
	if (s.mana or 0) > 0 then
		out.mana = s.mana
	end
	if (s.manaRegen or 0) > 0 then
		out.regen = math.floor(s.manaRegen * 100 + 0.5)
	end
	if s.live and (s.live.critMult or 0) > 0 then
		out.critDmg = math.floor(s.live.critMult * 100 + 0.5)
	end
	for el, v in s.resistLive or {} do
		out["r_" .. el] = math.floor(v * 100 + 0.5)
	end
	return out
end
-- its three first numbers, for a row in a list
local function wearTop(v: any): { any }
	local n = wearNumbers(wearDef(v))
	local out = {}
	for _, r in WEAR_ROWS do
		if n[r[1]] and n[r[1]] ~= 0 and #out < 3 then
			table.insert(out, { r[2], string.format(r[3], n[r[1]]) })
		end
	end
	return out
end
-- its stats in words, and its synergy (the build it's cut for) apart
local function wearWords(w: any?): (string?, string?, string?)
	local W = wearMod()
	if not (W and w) then
		return nil, nil, nil
	end
	local stats, synergy, archName = nil, nil, nil
	pcall(function()
		stats = W.bonusText(W.stats(w))
		local a = w.synergy and W.Builds and W.Builds.byId[w.synergy]
		local b = W.synergyBonus(w)
		if a and b then
			archName = a.name
			synergy = W.bonusText(b)
		end
	end)
	return stats, synergy, archName
end
-- what you just got, as it lies in your bag now (nil: it went on by itself, or waits in the locker)
local function inBag(market: any, gear: any): any?
	local mine = market and market.sellables
	for _, list in { mine and mine.weapons or {}, mine and mine.accessories or {} } do
		for _, w in list do
			if w.gear == gear and not w.equipped then
				return w
			end
		end
	end
	return nil
end
-- the weapon in your hand, from what you could sell (the compare's other side)
local function equippedOf(market: any): any?
	for _, w in (market and market.sellables and market.sellables.weapons) or {} do
		if w.equipped then
			return w
		end
	end
	return market and market.sellables and market.sellables.held -- (one that can't be sold: THE SYSTEM's)
end
-- (builds) what you wear in a wearable's slot, from what you could sell (the compare's other
-- side); of two (rings, earrings), the one it would take the place of: the weaker
local function wornOf(market: any, kind: string?): (any?, number)
	local W = wearMod()
	local best, bestScore, n = nil, math.huge, 0
	for _, v in (market and market.sellables and market.sellables.accessories) or {} do
		local w = if v.equipped then wearDef(v) else nil
		if w and w.slot == kind then
			n += 1
			local s = if W then W.score(w) else 0
			if s < bestScore then
				best, bestScore = v, s
			end
		end
	end
	return best, n
end

function AuctionUI.close()
	if open then
		open:Destroy()
		open = nil
	end
	refreshHook = nil
end
function AuctionUI.isOpen(): boolean
	return open ~= nil and open.Parent ~= nil
end
function AuctionUI.refresh()
	if refreshHook and AuctionUI.isOpen() then
		refreshHook()
	end
end

function AuctionUI.open(gui: ScreenGui, call: (string, any?) -> any, toast: ((string, Color3?) -> ())?)
	AuctionUI.close()
	local m = HunterUi.modal(gui, { name = "Market", title = "Auction House", color = GOLD, maxSize = Vector2.new(1000, 760), zIndex = 25, onClose = AuctionUI.close })
	local sub, body = m.sub, m.body
	local frame = m.frame
	open = frame
	local guiW = 1280
	pcall(function()
		if (gui :: any).AbsoluteSize.X > 1 then
			guiW = (gui :: any).AbsoluteSize.X
		end
	end)
	local narrow = guiW < 700
	local Z = 27

	local market: any = nil
	local tab = "browse"
	local q: any = { sort = "you", page = 1 }
	local view = if narrow then "grid" else "grid" -- "grid" | "list"
	local detail: any = nil -- the listing the DETAIL view shows
	local selling: any = nil -- what the SELL tab is putting up: { kind, gear?, grade?, view }
	local showFilters = false -- (the finer filters stay folded under FILTERS until asked for)
	local form: any = { way = "city", mode = "fixed", price = nil, buyout = nil, hours = 48, qty = nil, low = nil }
	local confirmFrame: Frame? = nil
	local timers: { any } = {}
	-- (what stays on the page from one look to the next: the grid with its cards, the pick, and what
	-- the page showed last, so a look that brings nothing new leaves it be)
	local kept: any = { cards = {} }
	local fetchedAt = os.clock()
	local seenWins: { [string]: boolean }? = nil -- (the wins already in the history when it opened)
	local render: () -> ()
	local showBought: (v: any, words: string?) -> ()
	local showSold: (h: any) -> ()

	local function say(text: string?, good: boolean?)
		if text and toast then
			toast(text, if good then C.good else C.crimsonHi)
		end
	end
	local function closeConfirm()
		if confirmFrame then
			confirmFrame:Destroy()
			confirmFrame = nil
		end
	end
	-- a win or a sale that came in since the screen opened is a moment too
	local function newWins()
		local hist = market and market.history or {}
		local first = seenWins == nil
		seenWins = seenWins or {}
		local fresh = nil
		for _, h in hist do
			if h.why == "won" or h.why == "sold" then
				local key = h.why .. tostring(h.id or h.text or "") .. ":" .. tostring(h.price or "") .. ":" .. tostring(h.t or "")
				if not (seenWins :: any)[key] then
					(seenWins :: any)[key] = true
					if not first and (h.ago or 0) < 600 and h.item then
						fresh = fresh or h
					end
				end
			end
		end
		return fresh
	end
	local asked = false -- (it has answered, or it has not)
	local function act(action: string, payload: any, quiet: boolean?)
		payload = payload or {}
		if type(payload) == "table" and payload.query == nil and (action == "mkBid" or action == "mkBuy" or action == "mkCancel" or action == "mkSell" or action == "mkQuick" or action == "mkClaim" or action == "mkHaggle" or action == "mkCity" or action == "mkAnswer" or action == "mkTell") then
			payload.query = q
		end
		local res = call(action, payload)
		asked = true
		if res and res.market then
			market = res.market
			fetchedAt = os.clock()
		end
		if res and not quiet then
			say(res.toast or res.error, res.ok)
		end
		if res and res.ok and (action == "mkSell" or action == "mkCity") then
			selling = nil
		end
		-- (the page of a sale that is over: back to what else is up)
		if detail and detail.sale then
			local still = false
			for _, r in (market and market.myListings) or {} do
				still = still or r.id == detail.id
			end
			if not still then
				detail = nil
			end
		end
		if action ~= "mkHaggle" and not quiet then -- (they are still talking: the window stays; so it does through a look)
			closeConfirm()
		end
		if not (quiet and kept.same and kept.same()) then
			render()
		end
		local won = newWins()
		if won and won.why == "sold" then
			showSold(won)
		elseif won and action ~= "mkBuy" then
			showBought(won.item, "YOU WON IT")
		end
		return res
	end
	local function search()
		local payload = table.clone(q)
		act("mkSearch", payload, true)
	end
	refreshHook = function()
		local payload = table.clone(q)
		act("mkOpen", payload, true)
	end

	-- ── pieces ──
	local orderN = 0
	local function nextOrder(): number
		orderN += 1
		return orderN
	end
	local toTab: (string) -> () = nil :: any -- (an empty page's button: another tab)
	local function heading(text: string, color: Color3?, parent: Instance?)
		return Kit.text({ Name = "Heading", Text = text, FontFace = F.display, TextSize = 14, TextColor3 = C.text, LayoutOrder = nextOrder(), Parent = parent or body })
	end
	local function note(text: string, color: Color3?, parent: Instance?)
		return Kit.text({ Name = "Note", Text = text, RichText = true, FontFace = F.uiMedium, TextSize = 13, TextColor3 = color or C.sub, LayoutOrder = nextOrder(), Parent = parent or body })
	end
	local function button(parent: Instance, text: string, color: Color3, enabled: boolean, onClick: () -> (), order: number?, name: string?, sound: string?): TextButton
		local light = color.R * 0.3 + color.G * 0.59 + color.B * 0.11 > 0.42
		local ink = C.faint
		if enabled then
			ink = if light then C.onAccent else C.text
		end
		local b = new("TextButton", {
			Name = name or "Act",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, 36),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = (Kit.face(color, enabled)),
			Text = text,
			TextColor3 = select(2, Kit.face(color, enabled)),
			FontFace = F.display,
			TextSize = 12,
			LayoutOrder = order or 2,
			ZIndex = Z,
			Parent = parent,
		}, { Kit.corner(8), Kit.padding(0, 12, 0, 12) })
		Motion.attach(b, { sound = sound or "confirm" })
		Motion.setEnabled(b, enabled)
		local function pressed()
			if enabled then
				Motion.run(b, onClick)
			end
		end
		b.Activated:Connect(pressed)
		Kit.reach(b, 36, pressed)
		return b
	end
	-- a chip that toggles or cycles (the filters, the sell form)
	local function chip(parent: Instance, text: string, on: boolean, onClick: () -> (), order: number, name: string?): TextButton
		local b = new("TextButton", {
			Name = name or "Chip",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, 28),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = (Kit.pickFace(on)),
			Text = text,
			TextColor3 = select(2, Kit.pickFace(on)),
			FontFace = F.displayMed or F.display,
			TextSize = 12,
			LayoutOrder = order,
			ZIndex = Z,
			Parent = parent,
		}, { Kit.round(), Kit.padding(0, 10, 0, 10), Kit.stroke(C.accent, 1, if on then 0.3 else 1) })
		Motion.attach(b, { sound = "confirm" })
		local function pressed()
			Motion.run(b, onClick)
		end
		b.Activated:Connect(pressed)
		Kit.reach(b, 28, pressed)
		return b
	end
	local function chipRow(height: number?, parent: Instance?): Frame
		local row = new("Frame", {
			Name = "Chips",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, height or 0),
			AutomaticSize = if height then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
			LayoutOrder = nextOrder(),
			ZIndex = Z,
			Parent = parent or body,
		})
		local layout = new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = row })
		pcall(function()
			(layout :: any).Wraps = true
		end)
		return row
	end
	local function box(parent: Instance, text: string, placeholder: string, width: number, order: number, name: string?): TextBox
		return new("TextBox", {
			Name = name or "Box",
			Size = UDim2.fromOffset(width, 30),
			BackgroundColor3 = C.panelLo,
			Text = text,
			PlaceholderText = placeholder,
			PlaceholderColor3 = C.faint,
			TextColor3 = C.text,
			FontFace = F.uiBold,
			TextSize = 13,
			ClearTextOnFocus = false,
			LayoutOrder = order,
			ZIndex = Z,
			Parent = parent,
		}, { Kit.corner(8), Kit.stroke(C.strokeHi, 1, 0.75) }) :: TextBox
	end
	local function numberIn(b: TextBox): number?
		return tonumber((string.gsub(b.Text, "[^%d]", "")))
	end
	local function timer(label: TextLabel, secondsLeft: number?, fmt: string): any
		if not secondsLeft then
			return nil
		end
		local t = { label = label, left = secondsLeft, at = fetchedAt, fmt = fmt }
		table.insert(timers, t)
		return t
	end
	-- a part of the page that stays while it says the same thing (`sig`): it isn't drawn again
	local function part(name: string, sig: string, build: () -> (GuiObject?, { any }))
		local had = kept.parts and kept.parts[name]
		if had and had.sig == sig and had.f and had.f.Parent == body then
			had.f.Visible = true
			had.f.LayoutOrder = nextOrder()
			for _, t in had.clocks do
				table.insert(timers, t)
			end
			return
		end
		if had and had.f then
			had.f:Destroy()
		end
		local f, clocks = build()
		kept.parts = kept.parts or {}
		kept.parts[name] = { f = f, sig = sig, clocks = clocks }
	end
	local function label(parent: Instance, name: string, text: string, size: number, color: Color3, font: any, order: number?, props: any?): TextLabel
		local l = new("TextLabel", {
			Name = name,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			RichText = true,
			TextWrapped = true,
			Text = text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = color,
			FontFace = font,
			TextSize = size,
			LayoutOrder = order or 0,
			ZIndex = Z,
			Parent = parent,
		})
		for k, v in props or {} do
			(l :: any)[k] = v
		end
		return l
	end
	local function vlist(parent: Instance, name: string, pad: number?, order: number?, size: UDim2?): Frame
		return new("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			Size = size or UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order or 0,
			ZIndex = Z,
			Parent = parent,
		}, { new("UIListLayout", { Padding = UDim.new(0, pad or 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
	end
	local function hlist(parent: Instance, name: string, height: number, pad: number?, order: number?): Frame
		return new("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, height),
			LayoutOrder = order or 0,
			ZIndex = Z,
			Parent = parent,
		}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, pad or 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
	end
	-- the facts line of an item: its stars, grade and family (or a material's count)
	local function factsOf(v: any): string
		if v.kind == "weapon" then
			return string.format('<font color="' .. Kit.tone.money .. '">%s</font>%s %s-grade %s', string.rep("★", v.stars or 1), if v.shiny then ' <font color="' .. Kit.tone.gold .. '"><b>SHINY</b></font>' else "", v.grade or "?", string.lower(v.family or ""))
		elseif v.kind == "accessory" then
			local w = wearDef(v)
			local setName = v.setName or (w and w.set and wearMod() and wearMod().setById[w.set] and wearMod().setById[w.set].name)
			return string.format('<font color="#%s">%s</font> %s-grade %s%s', hex(colorOf(v)), rarityName(v.rarity), v.grade or (w and w.gradeLetter) or "?", string.lower(slotName(v)), if setName then " · " .. setWord(setName) else "")
		elseif v.kind == "crystals" then
			return string.format("%s mana crystals · about %s each", num(v.qty), cash(v.unit))
		end
		return string.format("%s %s-rank cores · about %s each", num(v.qty), v.grade or "?", cash(v.unit))
	end
	local function priceWord(v: any): string
		if v.mode == "auction" then
			return if (v.bids or 0) > 0 then "HIGH BID" else "STARTS AT"
		end
		return "BUY NOW"
	end

	-- ── confirmations: a panel over the screen that shows the item, what you get and pay ──
	local function confirm(opts: any)
		closeConfirm()
		local scrim = new("TextButton", { Name = "Confirm", AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.3, Size = UDim2.fromScale(1, 1), ZIndex = Z + 5, Parent = frame }, { Kit.corner(12) })
		confirmFrame = scrim :: any
		local color = opts.color or GOLD
		local panel = new("Frame", {
			Name = "Panel",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.94, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = C.panel,
			ZIndex = Z + 6,
			Parent = scrim,
		}, {
			new("UISizeConstraint", { MaxSize = Vector2.new(560, 680) }),
			Kit.corner(12),
			Kit.stroke(color, 1.5, 0.25),
			Kit.padding(16, 18, 16, 18),
			new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Theme.tint.sub) }),
		})
		Motion.enter(panel)
		local n = 0
		local function o(): number
			n += 1
			return n
		end
		label(panel, "Title", opts.title, 20, color, F.display, o()).ZIndex = Z + 7
		-- the item: its model, its name, its stars and enchants
		local v = opts.item
		if v then
			-- (it grows with its words: a long name wraps rather than being cut)
			local head = new("Frame", { Name = "YouGet", BackgroundColor3 = C.panelLo, Size = UDim2.new(1, 0, 0, 104), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o(), ZIndex = Z + 7, Parent = panel }, { Kit.corner(10), Kit.stroke(colorOf(v), 1, 0.5), Kit.padding(0, 0, 8, 0) })
			local pv = ItemPreview.item(head, previewItem(v), { size = UDim2.fromOffset(92, 92), position = UDim2.fromOffset(6, 6), zIndex = Z + 8, corner = 8, tag = false })
			local _ = pv
			local words = vlist(head, "Words", 4, 1, UDim2.new(1, -112, 0, 0))
			words.Position = UDim2.fromOffset(106, 8)
			label(words, "GetWord", opts.itemWord or "YOU GET", 12, C.faint, F.display, 1).ZIndex = Z + 8
			label(words, "ItemName", cardName(v), 15, colorOf(v):Lerp(Color3.new(1, 1, 1), 0.2), F.uiBold, 2, { TextYAlignment = Enum.TextYAlignment.Top }).ZIndex = Z + 8
			label(words, "Facts", factsOf(v), 12, C.sub, F.ui, 3).ZIndex = Z + 8
			if type(v.enchants) == "table" and #v.enchants > 0 then
				local ch = WeaponCard.chips(words, v.enchants, { order = 4, size = UDim2.new(1, 0, 0, 18) })
				if ch then
					Kit.raise(ch, Z + 8)
				end
			end
			local bl = WeaponCard.buffLine(words, buffOf(v), { order = 5, zIndex = Z + 8 })
			if bl then
				Kit.raise(bl, Z + 8)
			end
		end
		-- what you pay, big
		if opts.pay then
			local payBox = new("Frame", { Name = "YouPay", BackgroundColor3 = C.panelHi, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o(), ZIndex = Z + 7, Parent = panel }, {
				Kit.corner(10),
				Kit.padding(10, 12, 10, 12),
				new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			label(payBox, "PayWord", opts.pay.word or "YOU PAY", 12, C.faint, F.display, 1).ZIndex = Z + 8
			label(payBox, "PayAmount", string.format('<font color="#%s">%s</font>', hex(color), cash(opts.pay.amount)), 26, color, F.display, 2).ZIndex = Z + 8
			for i, l in opts.pay.lines or {} do
				label(payBox, "PayLine", l, 12, C.sub, F.uiMedium, 2 + i).ZIndex = Z + 8
			end
		end
		for _, l in opts.lines or {} do
			label(panel, "Line", l, 13, C.text, F.uiMedium, o()).ZIndex = Z + 7
		end
		local input: TextBox? = nil
		if opts.input then
			local row = new("Frame", { Name = "InputRow", Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = o(), ZIndex = Z + 7, Parent = panel }, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
			})
			local boxW = if narrow then 120 else 150
			local b = box(row, tostring(opts.input.value or ""), opts.input.placeholder or "", boxW, 1, "BidBox")
			b.ZIndex = Z + 8
			input = b
			-- (the unit beside the box wraps in what's left of the row, never past the panel)
			new("TextLabel", { Name = "Unit", Size = UDim2.new(1, -(boxW + 8), 0, 32), BackgroundTransparency = 1, Text = opts.input.unit or "million won", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 12, LayoutOrder = 2, ZIndex = Z + 8, Parent = row })
		end
		if opts.input and opts.input.quick then
			-- (a press instead of typing: the least, a little more, a lot more)
			local quick = chipRow(32, panel)
			quick.LayoutOrder = o()
			quick.ZIndex = Z + 7
			for i, s in opts.input.quick do
				local qb = chip(quick, s[1], false, function()
					if input then
						input.Text = tostring(s[2])
					end
				end, i, "Quick" .. i)
				qb.ZIndex = Z + 8
			end
		end
		local buttons = new("Frame", { Name = "Buttons", Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, LayoutOrder = o(), ZIndex = Z + 7, Parent = panel }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
		})
		local back = button(buttons, "BACK", C.sub, true, closeConfirm, 1, "Back", "back")
		back.ZIndex = Z + 8
		local go = button(buttons, opts.button or "CONFIRM", color, opts.enabled ~= false, function()
			opts.onConfirm(input)
		end, 2, "ConfirmButton")
		go.ZIndex = Z + 8
		go.TextSize = 14
		return scrim
	end

	local function askBid(v: any)
		local least = v.minBid or v.price or 1
		local money = market and market.money or 0
		local quick = { { "LEAST · " .. short(least), least } }
		for _, k in { 1.12, 1.3 } do
			local n = math.floor(least * k + 0.5)
			if n > quick[#quick][2] and n <= money and not (v.buyout and n >= v.buyout) then
				table.insert(quick, { short(n), n })
			end
		end
		confirm({
			title = "Place a bid",
			item = v,
			color = MANA,
			pay = {
				word = "THE LEAST YOU CAN BID",
				amount = least,
				lines = {
					string.format("It stands at %s with %d bid%s, %s left. A bid beats the high bid by 5%%.", cash(v.price), v.bids or 0, if v.bids == 1 then "" else "s", left(v.left)),
					if v.city then string.format("Your bid is held from your money (%s now). If someone bids more, it comes straight back.", cash(money)) else string.format("Your bid is held from your money (%s now). If someone bids more, it comes straight back. No fee for you: the seller pays the house %s.", cash(money), pct(market and market.fee)),
				},
			},
			lines = if v.buyout then { string.format("Or buy it out now for %s.", cash(v.buyout)) } else nil,
			input = { value = least, placeholder = "your bid", unit = "million won (at least " .. cash(least) .. ")", quick = if #quick > 1 then quick else nil },
			button = "PLACE BID",
			onConfirm = function(input: TextBox?)
				local amount = input and numberIn(input)
				if not amount then
					say("Type a bid in million won.", false)
					return
				end
				act("mkBid", { id = v.id, amount = amount })
			end,
		})
	end
	local function buyIt(v: any, price: number)
		local res = act("mkBuy", { id = v.id, price = if v.city then price else nil })
		if res and res.ok then
			showBought(v, "IT'S YOURS")
		end
	end
	local function askBuy(v: any)
		local price = v.buyout or v.price
		local money = market and market.money or 0
		local after = money - price
		confirm({
			title = "Buy it now",
			item = v,
			color = C.good,
			pay = {
				amount = price,
				lines = {
					string.format("Your money: %s → <b>%s</b>%s", cash(money), cash(math.max(0, after)), if after < 0 then ' <font color="' .. Kit.tone.bad .. '">(not enough)</font>' else ""),
					if v.city then "The price is all you pay." else string.format("The price is all you pay. The seller pays the house %s.", pct(market and market.fee)),
				},
			},
			lines = { if (v.kind == "weapon" or v.kind == "accessory") and not (type(v.fit) == "table" and v.fit.no) then "It's yours at once, and you can put it on right here." else "It's yours at once, in your bag (or as soon as you have room for it)." },
			button = "BUY FOR " .. string.upper(cash(price)),
			enabled = after >= 0,
			onConfirm = function()
				buyIt(v, price)
			end,
		})
	end
	-- OFFER LESS: a talk with whoever sells it, once a listing
	local function askLess(v: any)
		closeConfirm()
		confirmFrame = Pieces.offer(frame, v, {
			z = Z + 5,
			narrow = narrow,
			money = market and market.money or 0,
			ask = function(amount: number)
				local res = act("mkHaggle", { id = v.id, amount = amount }, true)
				local h = res and res.haggle
				return if h then { ok = true, r = h.r, line = h.line, price = h.price } else { ok = false, error = res and res.error }
			end,
			onBuy = function(price: number)
				buyIt(v, price)
			end,
			onClose = function()
				closeConfirm()
				render()
			end,
		}) :: any
	end
	local function askCancel(v: any)
		confirm({
			title = "TAKE IT BACK?",
			item = v,
			color = C.crimsonHi,
			lines = {
				"It comes off the Auction House and back to you.",
				string.format("The house keeps the %s deposit (it's only given back when something sells).", cash(v.deposit or 0)),
			},
			button = "TAKE IT BACK",
			onConfirm = function()
				act("mkCancel", { id = v.id })
			end,
		})
	end

	-- ── the moment: what you bought (or won) flies into your stash ──
	showBought = function(v: any, words: string?)
		if not v then
			return
		end
		local old = frame:FindFirstChild("Bought")
		if old then
			old:Destroy()
		end
		-- (near black: the moment is the item, and the shop's words don't show through it)
		local scrim = new("TextButton", { Name = "Bought", AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.06, Size = UDim2.fromScale(1, 1), ZIndex = Z + 20, Parent = frame }, { Kit.corner(12) })
		local color = colorOf(v)
		-- (a phone on its side: all of it smaller, so the button under it stays on the screen)
		local tall = Kit.sizeOf(frame).Y
		local low = tall > 0 and tall < 470
		-- a soft round light behind it: discs over each other, so it is brightest at the item and gone at
		-- its rim (one disc with a gradient was a half moon: a gradient runs across, not outward)
		local rays = new("Frame", { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = if low then UDim2.fromOffset(280, 280) elseif narrow then UDim2.fromOffset(350, 350) else UDim2.fromOffset(440, 440), BackgroundTransparency = 1, ZIndex = Z + 21, Parent = scrim })
		for i = 1, 16 do
			new("Frame", { Name = "Light", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.52 + i * 0.03, 0.52 + i * 0.03), BackgroundColor3 = color, BackgroundTransparency = 0.965, BorderSizePixel = 0, ZIndex = Z + 21, Parent = rays }, { Kit.round() })
		end
		local title = new("TextLabel", { Name = "Words", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, if low then -114 else -152), Size = UDim2.new(0.9, 0, 0, 44), BackgroundTransparency = 1, Text = words or "IT'S YOURS", TextColor3 = GOLD, FontFace = F.display, TextSize = 34, ZIndex = Z + 23, Parent = scrim })
		local holder = new("Frame", { Name = "Flying", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = if low then UDim2.fromOffset(132, 132) else UDim2.fromOffset(200, 200), BackgroundTransparency = 1, ZIndex = Z + 22, Parent = scrim })
		ItemPreview.item(holder, previewItem(v), { size = UDim2.fromScale(1, 1), zIndex = Z + 22, corner = 14, speed = 1.6 })
		local wearing = v.kind == "accessory"
		local nameLine = v.name or v.label or "?"
		if wearing then
			-- (a wearable: its grade, rarity and slot under its name)
			nameLine ..= string.format('\n<font size="13" color="' .. Kit.tone.sub .. '">%s-grade %s %s</font>', v.grade or "?", string.lower(rarityName(v.rarity)), string.lower(slotName(v)))
		end
		-- (a long name, an enchanted weapon's, wraps under the model rather than running off a phone)
		local name = new("TextLabel", { Name = "ItemName", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, if low then 72 else 112), Size = UDim2.new(0.9, 0, 0, if wearing then 40 else 22), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, BackgroundTransparency = 1, RichText = true, Text = nameLine, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3), FontFace = F.uiBold, TextSize = 17, ZIndex = Z + 23, Parent = scrim })
		-- (it is in your bag, and it's for you: EQUIP, right here. The moment waits for the press)
		local bag = inBag(market, v.gear)
		local offer = bag ~= nil and PutOn.go ~= nil and not (type(bag.fit) == "table" and bag.fit.no)
		-- the stash it goes into (a wearable: the wardrobe; with nothing in your hand, your hand)
		local held = bag == nil and v.kind == "weapon" and (equippedOf(market) or {} :: any).gear == v.gear
		local stash = new("Frame", { Name = "Stash", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24), Size = UDim2.fromOffset(if wearing then 140 else 110, 46), BackgroundColor3 = C.panelHi, ZIndex = Z + 21, Parent = scrim }, {
			Kit.corner(10),
			Kit.stroke(GOLD, 1.5, 0.2),
			new("TextLabel", { Name = "StashWord", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = if wearing then "WARDROBE" elseif held then "YOUR HAND" else "STASH", TextColor3 = GOLD, FontFace = F.display, TextSize = 17, ZIndex = Z + 22 }),
		})
		Motion.pop(holder, 0.4)
		Motion.sound("confirm")
		Motion.haptic("success")
		local done = false
		local function finish()
			if done then
				return
			end
			done = true
			if scrim.Parent then
				scrim:Destroy()
			end
		end
		Kit.tapOut(scrim, finish)
		local on = false
		local words2: any, put: any = nil, nil
		if offer then
			local fit, fitColor, up = Pieces.fit(if v.fit then v else bag)
			if fit and not low then
				words2 = new("TextLabel", { Name = "Fit", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 160), Size = UDim2.new(0.9, 0, 0, 18), BackgroundTransparency = 1, Text = fit, TextColor3 = fitColor, FontFace = F.uiBold, TextSize = 14, ZIndex = Z + 23, Parent = scrim })
			end
			put = PutOn.button({
				it = { id = v.gear, wear = wearing or nil }, better = up ~= false, anchor = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0.42, if low then 122 else 186),
				size = UDim2.fromOffset(210, if low then 42 else 48), zIndex = Z + 24,
				pressed = function()
					on = true
				end,
				after = function(ok: boolean)
					on = ok
					if not scrim.Parent then
						return
					end
					if ok then
						-- (the page under it knows it is on you now)
						Motion.bump(holder)
						stash.Visible = false
						if words2 then
							words2.Visible = false
						end
						task.delay(0.9, finish)
						act("mkOpen", table.clone(q), true)
					else
						task.delay(2.5, finish)
					end
				end,
			})
			put.Parent = scrim
		end
		task.delay(if offer then 6 else 1.3, function()
			if done or on or not scrim.Parent then
				return
			end
			if put then
				put.Visible = false
			end
			if words2 then
				words2.Visible = false
			end
			-- into the stash: it shrinks and flies to the corner, and the stash answers
			Motion.tween(holder, 0.55, { Position = UDim2.new(1, if wearing then -94 else -79, 1, -47), Size = UDim2.fromOffset(34, 34) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Motion.tween(title, 0.4, { TextTransparency = 1 })
			Motion.tween(name, 0.4, { TextTransparency = 1 })
			task.delay(0.55, function()
				if scrim.Parent then
					Motion.bump(stash)
					local w = stash:FindFirstChild("StashWord") :: TextLabel?
					if w then
						w.Text = if wearing then "IN YOUR WARDROBE" elseif held then "IN YOUR HAND" else "IN YOUR STASH"
						w.TextSize = 12
					end
				end
			end)
			task.delay(1.6, finish)
		end)
	end

	showSold = function(h: any)
		local old = frame:FindFirstChild("Sold")
		if old then
			old:Destroy()
		end
		closeConfirm()
		local scrim: Frame
		scrim = Pieces.sold(frame, h, {
			z = Z + 20,
			item = previewItem(h.item),
			name = cardName(h.item),
			color = colorOf(h.item),
			narrow = narrow,
			onClose = function()
				if scrim.Parent then
					scrim:Destroy()
				end
			end,
		})
	end

	-- ── a listing as a CARD (the grid) ──
	local function openDetail(v: any)
		detail = v
		closeConfirm()
		render()
		pcall(function()
			body.CanvasPosition = Vector2.new()
		end)
	end
	-- (what a listing says besides its price and its clock: while that's the same its card stays)
	local function rowSig(v: any): string
		local f, h = v.fit or {}, v.haggle
		local said = if v.sale and type(v.history) == "table" then #v.history .. tostring(v.last) else ""
		return table.concat({ v.id, tostring(v.status), tostring(v.mine), tostring(v.leading), tostring(v.outbid), tostring(f.no or f.up), if h then tostring(h.r or h.can) else "", tostring((v.left or 1e9) < 900), said, if v.tale then "tale" .. tostring(v.tale.c) else "", if v.ask then tostring(v.ask.a) .. tostring(v.ask.yes) else "" }, "/")
	end
	local function gridCard(parent: Instance, v: any, order: number, cellW: number, rich: boolean): any
		local color = colorOf(v)
		local sig = rowSig(v)
		local had = kept.cards[v.id]
		if had and had.sig == sig and had.w == cellW and had.f.Parent == parent then
			had.v, had.used = v, true
			had.f.LayoutOrder = order
			had.fresh(v)
			return had.f
		elseif had then
			had.f:Destroy()
		end
		local entry: any = { sig = sig, w = cellW, v = v, used = true }
		local cardF = new("TextButton", {
			Name = "Listing",
			AutoButtonColor = false,
			Text = "",
			BackgroundColor3 = C.panelHi,
			LayoutOrder = order,
			ZIndex = Z,
			Parent = parent,
		}, {
			Kit.corner(10),
			Kit.stroke(if v.shiny then color else C.strokeHi, 1, if v.shiny then 0.3 else Kit.KEYLINE),
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Theme.tint.sub) }),
		})
		entry.f = cardF
		kept.cards[v.id] = entry
		Motion.attach(cardF :: any, { sound = "confirm" })
		cardF.Activated:Connect(function()
			Motion.run(cardF, function()
				openDetail(entry.v)
			end)
		end)
		if v.shiny then
			HunterUi.glow(cardF, GOLD, 0.12)
		end
		local pvH = math.floor(cellW * 0.6)
		ItemPreview.item(cardF, previewItem(v), { size = UDim2.new(1, -12, 0, pvH), position = UDim2.fromOffset(6, 6), zIndex = Z + 1, corner = 8 })
		-- (the words: its own name on up to two lines, what it is, what it does for you, its enchants
		-- and its buff; the grid's cells leave room for all of them, so nothing is cut. Its effect is on
		-- its page.)
		local words = vlist(cardF, "Words", 3, 0, UDim2.new(1, -16, 0, 0))
		words.Position = UDim2.fromOffset(8, pvH + 10)
		label(words, "ItemName", plainName(v), 13, color:Lerp(Color3.new(1, 1, 1), 0.25), F.uiBold, 1, { TextYAlignment = Enum.TextYAlignment.Top })
		label(words, "Facts", factsOf(v), 12, C.sub, F.ui, 2)
		local fit, fitColor = Pieces.fit(v)
		if fit and not v.mine then
			label(words, "Fit", fit, 12, fitColor, F.uiBold, 3)
		end
		if rich then
			if type(v.enchants) == "table" and #v.enchants > 0 then
				WeaponCard.chips(words, v.enchants, { order = 4, size = UDim2.new(1, 0, 0, 18), textSize = 12, room = cellW - 16 })
			end
			WeaponCard.buffLine(words, buffOf(v), { order = 5, textSize = 12, nameOnly = true, zIndex = Z })
			-- (a wearable or a material has room under it for why they sell)
			local why = v.kind ~= "weapon" and v.who and v.who.line
			if why and why ~= "" and cellW >= 190 then
				label(words, "Why", "“" .. why .. "”", 12, C.sub, F.uiMedium, 6)
			end
		end
		-- who sells it, then the price and the clock, along the bottom
		Pieces.seller(cardF, v, { px = 28, z = Z + 1, anchor = Vector2.new(0, 1), position = UDim2.new(0, 8, 1, -44), size = UDim2.new(1, -16, 0, 28), tight = cellW < 190 })
		local foot = new("Frame", { Name = "Foot", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -6), Size = UDim2.new(1, -16, 0, 34), BackgroundTransparency = 1, ZIndex = Z + 1, Parent = cardF })
		local word = label(foot, "PriceWord", priceWord(v), 12, C.faint, F.display, 0, { AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(0.55, 0, 0, 13), TextWrapped = false })
		local price = label(foot, "Price", short(v.price), 17, GOLD, F.display, 0, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(0, 13), Size = UDim2.new(0.6, 0, 0, 20), TextWrapped = false })
		local clock = label(foot, "Timer", "", 12, C.sub, F.uiMedium, 0, { AutomaticSize = Enum.AutomaticSize.None, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.42, 0, 1, 0), TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Bottom })
		-- (its price and clock, as this look found them; a price that went up says so with a bump)
		local was = v.price
		function entry.fresh(n: any)
			local bids = if n.mode == "auction" then string.format("%d bid%s\n", n.bids or 0, if n.bids == 1 then "" else "s") else ""
			word.Text = priceWord(n)
			price.Text = short(n.price)
			clock.Text = bids .. left(n.left)
			clock.TextColor3 = if (n.left or 0) < 900 then BAD else C.sub
			timer(clock, n.left, bids .. "%s")
			if n.price ~= was then
				was = n.price
				Motion.bump(price)
			end
		end
		entry.fresh(v)
		-- a ribbon: yours, or you lead, or it's about to end
		local ribbon = if v.tale then { "STORY", Pieces.kindColor(v) } elseif v.mine then { "YOURS", GOLD } elseif v.leading then { "YOU LEAD", GOOD } elseif v.mode == "auction" and (v.left or 99999) < 900 then { "ENDING", BAD } else nil
		if ribbon then
			new("TextLabel", { Name = "Ribbon", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = ribbon[2], Text = ribbon[1], TextColor3 = C.onAccent, FontFace = F.display, TextSize = 12, ZIndex = Z + 4, Parent = cardF }, { Kit.corner(5), Kit.padding(0, 6, 0, 6) })
		end
		return cardF :: any
	end

	-- ── a listing as a ROW (the list, your listings, your bids): `right` fills its side ──
	local function card(order: number, v: any, right: (Frame) -> (), extraLine: string?, wide: boolean?)
		local color = if v.kind == "weapon" then (RARITY[v.rarity or "common"] or C.text) else colorOf(v)
		local enchanted = type(v.enchants) == "table" and #v.enchants > 0
		if v.kind == "accessory" and v.equipped and not extraLine then
			-- (what you wear says so: selling it takes it off)
			extraLine = '<font color="' .. Kit.tone.money .. '">WORN</font> · selling it takes it off'
		end
		local sideW = if wide then 330 else 224
		-- (the row grows with its words, which wrap: nothing is cut off)
		local r = HunterUi.row(body, order, if v.shiny then GOLD else color)
		r.Name = "Listing"
		new("UISizeConstraint", { MinSize = Vector2.new(0, 78), Parent = r })
		if v.shiny then
			HunterUi.glow(r, GOLD, 0.1)
		end
		ItemPreview.item(r, previewItem(v), { size = UDim2.fromOffset(62, 62), position = UDim2.fromOffset(8, 8), zIndex = Z, corner = 8, tag = false, spin = false })
		local words = new("Frame", {
			Name = "Words",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(78, 0),
			Size = if narrow then UDim2.new(1, -88, 0, 0) else UDim2.new(1, -78 - sideW - 14, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ZIndex = Z,
			Parent = r,
		}, {
			new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
			new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 9) }),
		})
		local title = cardName(v)
		if v.kind == "weapon" and v.equipped then
			title ..= ' <font color="' .. Kit.tone.sub .. '">(in hand)</font>'
		elseif v.kind == "accessory" and v.equipped then
			title ..= ' <font color="' .. Kit.tone.sub .. '">(worn)</font>'
		end
		-- (a phone: room for the arrow at its end)
		label(words, "ItemName", title, 14, color, F.uiBold, 1, if narrow then { Size = UDim2.new(1, -16, 0, 0) } else nil)
		label(words, "Facts", factsOf(v) .. (if v.seller and not v.city and not v.mine then " · from " .. v.seller else ""), 12, C.sub, F.ui, 2)
		local fit, fitColor = Pieces.fit(v)
		if fit and not v.mine then
			label(words, "Fit", fit, 12, fitColor, F.uiBold, 2)
		end
		local buff = buffOf(v)
		local effect = WeaponCard.withoutBuff(v.effect, buff)
		-- three numbers and the passive; the whole paragraph is behind a press on the row
		local numbers = if v.kind == "weapon" then WeaponCard.numbers(v.gear) elseif v.kind == "accessory" then wearTop(v) else {}
		if #numbers == 0 then
			if effect ~= "" then
				label(words, "Effect", effect, 12, C.sub, F.ui, 3)
			end
		else
			local bits = {}
			for _, n in numbers do
				table.insert(bits, string.format('%s <font color="#%s"><b>%s</b></font>', n[1], hex(C.text), n[2]))
			end
			label(words, "Numbers", table.concat(bits, "   "), 13, C.sub, F.uiMedium, 3)
			local more: TextLabel? = nil
			local hit = new("TextButton", { Name = "ReadMore", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = Z - 1, Parent = r })
			local arrow = Kit.chevron(r, 12, C.faint, "down", Z + 1)
			arrow.AnchorPoint = Vector2.new(1, 0)
			arrow.Position = UDim2.new(1, -8, 0, 8)
			hit.Activated:Connect(function()
				if more then
					more:Destroy()
					more = nil
				elseif effect ~= "" then
					more = label(words, "Effect", effect, 13, C.sub, F.ui, 6)
				end
				arrow.Rotation = if more then 180 else 0
			end)
		end
		if enchanted then
			WeaponCard.chips(words, v.enchants, { order = 4, size = UDim2.new(1, 0, 0, 18) })
		end
		WeaponCard.buffLine(words, buff, { order = 5, zIndex = Z })
		if extraLine then
			label(words, "Status", extraLine, 12, C.sub, F.uiMedium, 6)
		end
		if v.city and not v.sale then
			Pieces.seller(words, v, { px = 28, order = 7, z = Z, size = if narrow then UDim2.new(1, 0, 0, 28) else UDim2.fromOffset(250, 28) })
			if v.who and v.who.line then
				label(words, "SellerLine", "“" .. v.who.line .. "”", 12, C.sub, F.uiMedium, 8)
			end
		end
		-- its side (price, buttons): at the right on a wide screen; under the words on a phone
		local side = new("Frame", {
			Name = "Side",
			AnchorPoint = if narrow then Vector2.new(0, 0) else Vector2.new(1, 0.5),
			Position = if narrow then UDim2.new() else UDim2.new(1, -10, 0.5, 0),
			Size = if narrow then UDim2.new(1, 0, 0, 34) else UDim2.fromOffset(sideW, 60),
			LayoutOrder = 9,
			BackgroundTransparency = 1,
			ZIndex = Z,
			Parent = if narrow then words else r,
		}, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		right(side)
		return r
	end
	-- the price block on a row's side: what it stands at, and its timer under it
	local function priceBlock(side: Frame, v: any)
		local holder = new("Frame", { Name = "PriceBlock", Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, LayoutOrder = 1, ZIndex = Z, Parent = side }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local word = if v.mode == "auction" then (if (v.bids or 0) > 0 then "BID " else "START ") else ""
		new("TextLabel", { Name = "Price", Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = word .. short(v.price), TextColor3 = GOLD, FontFace = F.display, TextSize = 14, LayoutOrder = 1, ZIndex = Z, Parent = holder })
		local meta = new("TextLabel", { Name = "Timer", Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "", TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 12, LayoutOrder = 2, ZIndex = Z, Parent = holder }) :: TextLabel
		local bidsText = if v.mode == "auction" then string.format("%d bid%s · ", v.bids or 0, if v.bids == 1 then "" else "s") else ""
		meta.Text = bidsText .. left(v.left)
		timer(meta, v.left, bidsText .. "%s")
	end
	-- a browse row's buttons (BID, BUY, TAKE BACK, VIEW)
	local function rowButtons(side: Frame, v: any)
		priceBlock(side, v)
		if v.mine then
			if (v.bids or 0) == 0 then
				button(side, "TAKE BACK", C.sub, true, function()
					local mine = nil
					for _, l in market.myListings or {} do
						if l.id == v.id then
							mine = l
						end
					end
					askCancel(mine or v)
				end, 2, "Cancel", "danger")
			end
		else
			if v.mode == "auction" and not v.leading then
				button(side, "BID", MANA, true, function()
					askBid(v)
				end, 2, "Bid")
			end
			if v.buyout then
				button(side, "BUY " .. short(v.buyout), C.good, (market.money or 0) >= v.buyout, function()
					askBuy(v)
				end, 3, "Buy")
			end
		end
		button(side, "VIEW", C.stroke, true, function()
			openDetail(v)
		end, 4, "View")
	end

	-- ── BROWSE: the storefront ──
	local function cycle(list: { any }, current: any): any
		for i, e in list do
			if e[1] == current then
				return list[i % #list + 1][1]
			end
		end
		return list[1][1]
	end
	local function labelOf(list: { any }, current: any): string
		for _, e in list do
			if e[1] == current then
				return e[2]
			end
		end
		return list[1][2]
	end
	local function filterLists(): any
		local cat = market and market.catalog or {}
		local families = { { nil, "ANY FAMILY" } }
		for _, f in (cat.families and q.class and cat.families[q.class]) or {} do
			table.insert(families, { f.id, string.upper(f.name) })
		end
		local elements = { { nil, "ANY ELEMENT" } }
		for _, e in cat.elements or {} do
			table.insert(elements, { e.id, string.upper(e.name) })
		end
		local enchants = { { nil, "ANY ENCHANT" } }
		for _, e in cat.enchants or {} do
			table.insert(enchants, { e.id, string.upper(e.name) })
		end
		local grades = { { nil, "ANY GRADE" } }
		for g = 1, 6 do
			table.insert(grades, { g, LETTERS[g] .. "-GRADE" })
		end
		return {
			families = families,
			elements = elements,
			enchants = enchants,
			grades = grades,
			stars = { { nil, "ANY STARS" }, { 1, "★" }, { 2, "★★" }, { 3, "★★★" } },
			shiny = { { nil, "SHINY OR NOT" }, { true, "SHINY ONLY" }, { false, "NOT SHINY" } },
		}
	end
	local function setQ(key: string, value: any)
		q[key] = value
		q.page = 1
		if key == "class" then
			q.family = nil
		end
		if key == "kind" and value ~= "weapon" and value ~= nil then
			q.family, q.stars, q.shiny, q.enchant, q.element = nil, nil, nil, nil, nil
			-- (a wearable is cut for a class too: the class stays)
			if value ~= "accessory" then
				q.class = nil
			end
		end
		search()
	end
	-- a category tab: a drawn mark and its word
	local function catIcon(kind: string, size: number, color: Color3): Frame
		if kind == "weapon" then
			return HunterUi.classIcon("fighter", size, color)
		end
		local f = new("Frame", { Name = "CatIcon", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size) })
		if kind == "crystals" then
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.floor(size * 0.55), math.floor(size * 0.55)), Rotation = 45, BackgroundColor3 = color, BorderSizePixel = 0, Parent = f }, { Kit.corner(3) })
		elseif kind == "cores" then
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.floor(size * 0.6), math.floor(size * 0.6)), BackgroundColor3 = color, BorderSizePixel = 0, Parent = f }, { Kit.round(), Kit.stroke(color:Lerp(Color3.new(1, 1, 1), 0.4), 1.5, 0.2) })
		elseif kind == "accessory" then
			-- a ring: a band with its stone on top
			local band = math.floor(size * 0.7)
			new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -1), Size = UDim2.fromOffset(band, band), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = f }, { Kit.round(), Kit.stroke(color, 2, 0) })
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, math.floor(size * 0.3)), Size = UDim2.fromOffset(math.floor(size * 0.36), math.floor(size * 0.36)), Rotation = 45, BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3), BorderSizePixel = 0, Parent = f }, { Kit.corner(3) })
		else
			for i = 0, 3 do
				local x, y = i % 2, i // 2
				new("Frame", { Position = UDim2.fromOffset(x * math.floor(size / 2) + 1, y * math.floor(size / 2) + 1), Size = UDim2.fromOffset(math.floor(size / 2) - 3, math.floor(size / 2) - 3), BackgroundColor3 = color, BorderSizePixel = 0, Parent = f }, { Kit.corner(3) })
			end
		end
		return f
	end
	local function iconTab(parent: Instance, name: string, text: string, on: boolean, icon: Frame, order: number, onClick: () -> ())
		local b = new("TextButton", {
			Name = name,
			AutoButtonColor = false,
			Text = "",
			Size = UDim2.fromOffset(0, 36),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = (Kit.pickFace(on)),
			BackgroundTransparency = if on then 0 else 1,
			LayoutOrder = order,
			ZIndex = Z,
			Parent = parent,
		}, {
			Kit.corner(8),
			Kit.padding(0, 12, 0, 10),
			Kit.stroke(C.accent, 1, if on then 0.3 else 1), -- (the one you are on is blue like every chosen chip; only the icon has the kind's colour)
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
		})
		icon.LayoutOrder = 1
		icon.Parent = b
		Kit.raise(icon, Z + 1)
		new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = text, TextColor3 = select(2, Kit.pickFace(on)), FontFace = F.display, TextSize = 13, LayoutOrder = 2, ZIndex = Z + 1, Parent = b })
		Motion.attach(b, { sound = "confirm" })
		local function pressed()
			Motion.run(b, onClick)
		end
		b.Activated:Connect(pressed)
		Kit.reach(b, 36, pressed)
		return b
	end
	local function gridOf(parent: Instance, name: string, cols: number, cellW: number, cellH: number, order: number?): Frame
		return new("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order or nextOrder(),
			ZIndex = Z,
			Parent = parent,
		}, {
			-- (a share of the page's real width: the last card ends where the page does. Half a pixel less,
			-- so the last one of a row always fits)
			new("UIGridLayout", { CellSize = UDim2.new(1 / cols, -(cols - 1) * 10 / cols - 0.5, 0, cellH), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = cols }),
		})
	end
	-- (the page's own width, less its padding and its bar: counted from 1000 the fourth card didn't
	-- fit, and every row ended in a hole)
	local function pageWidth(): number
		return math.min(guiW * 0.94, Kit.FRAME.page.X) - 48
	end
	-- the grid's measure: how many cards fit across
	local function gridMeasure(): (number, number, number)
		local W = pageWidth()
		local cols = if narrow then 2 else math.clamp(math.floor((W + 10) / 212), 3, 4)
		local cellW = math.floor((W - (cols - 1) * 10) / cols)
		local cellH = math.floor(cellW * 0.6) + 164
		return cols, cellW, cellH
	end
	-- a spotlight row: a few listings side by side under a heading (HOT, ENDING SOON, THE BEST)
	local function spotlight(name: string, title: string, color: Color3, list: { any })
		if #list == 0 then
			return
		end
		heading(title, color)
		-- (they share the whole width: two on a phone, where the rest slide in; all of them on a PC)
		local across = if narrow then 2 else #list
		local tileW = math.floor((pageWidth() - (across - 1) * 8) / across)
		local sig = { tostring(tileW) }
		for _, v in list do
			table.insert(sig, v.id .. ":" .. tostring(v.price) .. ":" .. tostring(v.bids))
		end
		part(name, table.concat(sig, " "), function(): (GuiObject?, { any })
			local clocks = {}
			-- (a phone slides it; on a PC all of them are there, each a share of the page's real width)
			local slides = #list > across
			local row = new(if slides then "ScrollingFrame" else "Frame", {
				Name = name,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, if slides then 150 else 144),
				LayoutOrder = nextOrder(),
				ZIndex = Z,
				Parent = body,
			}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
			if slides then
				local r = row :: any
				r.CanvasSize = UDim2.new()
				r.AutomaticCanvasSize = Enum.AutomaticSize.X
				r.ScrollingDirection = Enum.ScrollingDirection.X
				r.ScrollBarThickness = 3
				r.ScrollBarImageColor3 = color
			end
			for i, v in list do
				local spot = new("TextButton", { Name = "Spot", AutoButtonColor = false, Text = "", Size = if slides then UDim2.fromOffset(tileW, 144) else UDim2.new(1 / across, -(across - 1) * 8 / across, 0, 144), BackgroundColor3 = C.panelHi, LayoutOrder = i, ZIndex = Z, Parent = row }, {
					Kit.corner(10),
					Kit.stroke(C.strokeHi, 1, Kit.KEYLINE),
				})
				Motion.attach(spot :: any, { sound = "confirm" })
				spot.Activated:Connect(function()
					Motion.run(spot, function()
						openDetail(v)
					end)
				end)
				-- (its own name, on up to two lines, under a shorter model)
				ItemPreview.item(spot, previewItem(v), { size = UDim2.new(1, -10, 0, 74), position = UDim2.fromOffset(5, 5), zIndex = Z + 1, corner = 7 })
				label(spot, "ItemName", plainName(v), 12, colorOf(v):Lerp(Color3.new(1, 1, 1), 0.25), F.uiBold, 0, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(8, 83), Size = UDim2.new(1, -16, 0, 30), TextYAlignment = Enum.TextYAlignment.Top })
				local fmt = nil
				local line = if name == "Featured_hot" then string.format("%d bid%s · %s", v.bids or 0, if v.bids == 1 then "" else "s", short(v.price)) else string.format('<font color="' .. Kit.tone.money .. '">%s</font> · %s', if v.kind == "weapon" then string.format("power %d", math.floor((v.power or 0) + 0.5)) elseif v.kind == "accessory" then (v.grade or "?") .. "-grade " .. string.lower(slotName(v)) else (v.grade or "") .. "-rank", short(v.price))
				if name == "Featured_ending" then
					fmt = string.format('<font color="#%s">%%s</font> · %s', hex(BAD), short(v.price))
					line = string.format(fmt, left(v.left))
				end
				local l = label(spot, "Line", line, 12, C.sub, F.uiMedium, 0, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromOffset(8, 118), Size = UDim2.new(1, -16, 0, 18), TextWrapped = false })
				if fmt then
					local t = timer(l, v.left, fmt)
					if t then
						table.insert(clocks, t)
					end
				end
			end
			return row, clocks
		end)
	end
	-- THE BEST FOR YOU TODAY: large, with one button
	local function pickOf(v: any)
		local canPay = (market.money or 0) >= (if v.mode == "auction" and not v.buyout then v.minBid or v.price else v.buyout or v.price)
		part("Pick", rowSig(v) .. ":" .. tostring(v.price) .. ":" .. tostring(canPay), function(): (GuiObject?, { any })
			local clocks = {}
			local f = Pieces.pick(body, v, {
				order = nextOrder(),
				narrow = narrow,
				name = plainName(v),
				facts = factsOf(v),
				color = colorOf(v),
				item = previewItem(v),
				left = left(v.left) .. " left",
				canPay = canPay,
				timer = function(l: TextLabel)
					local t = timer(l, v.left, "%s left")
					if t then
						table.insert(clocks, t)
					end
				end,
				onOpen = function()
					openDetail(v)
				end,
				onGo = function()
					if v.mode == "auction" and not v.buyout then
						askBid(v)
					else
						askBuy(v)
					end
				end,
			})
			return f, clocks
		end)
	end
	local function taleOf(v: any)
		part("Tale", rowSig(v), function(): (GuiObject?, { any })
			return Pieces.tale(body, v, {
				order = nextOrder(),
				narrow = narrow,
				item = previewItem(v),
				onOpen = function()
					openDetail(v)
				end,
			}), {}
		end)
	end
	local function anyFilter(): boolean
		return q.kind ~= nil or q.class ~= nil or q.grade ~= nil or q.stars ~= nil or q.shiny ~= nil or q.enchant ~= nil or q.element ~= nil or q.min ~= nil or q.max ~= nil or q.family ~= nil or q.from ~= nil
	end

	local function renderBrowse()
		-- (on a phone this line stands lower, over the list: the first thing there is what's for sale)
		local HOW = "Buy it, or bid on it. If somebody bids more than you, your money comes straight back."
		if not narrow then
			note(HOW)
		end
		local lists = filterLists()
		local weaponsOnly = q.kind == "weapon" or q.kind == nil
		-- the categories, with their marks
		local cats = new("ScrollingFrame", {
			Name = "FilterKind",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 40),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ScrollBarThickness = 0,
			LayoutOrder = nextOrder(),
			ZIndex = Z,
			Parent = body,
		}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
		local catOn: GuiObject? = nil
		for i, c in CATEGORIES do
			local on = q.kind == c[1]
			local color = if c[3] == "crystals" then MANA elseif c[3] == "cores" then Theme.tint.red elseif c[3] == "weapon" then Theme.tint.orange elseif c[3] == "accessory" then WEAR_COLOR else GOLD
			local t = iconTab(cats, "Cat_" .. c[3], c[2], on, catIcon(c[3], 16, color), i, function()
				if q.kind ~= c[1] then
					setQ("kind", c[1])
				end
			end)
			if on then
				catOn = t
			end
		end
		-- (a phone's strip runs past the edge: the category you're in, WEARABLES, in view)
		if catOn then
			Kit.showInRow(cats, catOn)
		end
		-- the classes (weapons, and the class a wearable is cut for): under FILTERS, or while one is on
		if (showFilters or q.class ~= nil) and (weaponsOnly or q.kind == "accessory") then
			local classes = new("ScrollingFrame", {
				Name = "FilterClass",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 38),
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.X,
				ScrollingDirection = Enum.ScrollingDirection.X,
				ScrollBarThickness = 0,
				LayoutOrder = nextOrder(),
				ZIndex = Z,
				Parent = body,
			}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) })
			iconTab(classes, "Class_any", "ANY CLASS", q.class == nil, catIcon("all", 14, C.sub), 0, function()
				if q.class ~= nil then
					setQ("class", nil)
				end
			end)
			local classOn: GuiObject? = nil
			for i, cls in CLASS_ORDER do
				local color = Theme.classColor(cls)
				local nameC = (Theme.classes[cls] and Theme.classes[cls].name) or cls
				local t = iconTab(classes, "Class_" .. cls, string.upper(nameC), q.class == cls, HunterUi.classIcon(cls, 18, color), i, function()
					setQ("class", if q.class == cls then nil else cls)
				end)
				if q.class == cls then
					classOn = t
				end
			end
			if classOn then
				Kit.showInRow(classes, classOn)
			end
		end
		-- the sort, the view, and the rest of the filters
		local row1 = chipRow()
		local o = 0
		local function c(text: string, on: boolean, fn: () -> (), name: string?)
			o += 1
			chip(row1, text, on, fn, o, name)
		end
		-- (who sells: everyone, the city's people, players; with how many each has)
		do
			local n = (market.browse and market.browse.counts) or {}
			if market.city then
				for _, w in { { nil, "EVERYONE", n.all }, { "city", "THE CITY", n.city }, { "players", "PLAYERS", n.players } } do
					c(if w[3] then string.format("%s %d", w[2] :: string, w[3] :: number) else w[2] :: string, q.from == w[1], function()
						if q.from ~= w[1] then
							setQ("from", w[1])
						end
					end, "From_" .. ((w[1] or "all") :: string))
				end
			end
		end
		c("SORT: " .. labelOf(SORTS, q.sort), false, function()
			q.sort = cycle(SORTS, q.sort)
			q.page = 1
			search()
		end, "FilterSort")
		c("GRID", view == "grid", function()
			view = "grid"
			render()
		end, "ViewGrid")
		c("LIST", view == "list", function()
			view = "list"
			render()
		end, "ViewList")
		do
			local on = 0
			for _, k in { "class", "grade", "family", "stars", "shiny", "element", "enchant", "min", "max" } do
				if q[k] ~= nil then
					on += 1
				end
			end
			c(if showFilters then "HIDE FILTERS" elseif on > 0 then string.format("FILTERS (%d)", on) else "FILTERS", on > 0, function()
				showFilters = not showFilters
				render()
			end, "FilterToggle")
		end
		if showFilters then
			local row2 = chipRow()
			local function c2(text: string, on: boolean, fn: () -> (), name: string?)
				o += 1
				chip(row2, text, on, fn, o, name)
			end
			c2(labelOf(lists.grades, q.grade), q.grade ~= nil, function()
				setQ("grade", cycle(lists.grades, q.grade))
			end, "FilterGrade")
			if weaponsOnly then
				if q.class then
					c2(labelOf(lists.families, q.family), q.family ~= nil, function()
						setQ("family", cycle(lists.families, q.family))
					end, "FilterFamily")
				end
				c2(labelOf(lists.stars, q.stars), q.stars ~= nil, function()
					setQ("stars", cycle(lists.stars, q.stars))
				end, "FilterStars")
				c2(labelOf(lists.shiny, q.shiny), q.shiny ~= nil, function()
					setQ("shiny", cycle(lists.shiny, q.shiny))
				end, "FilterShiny")
				c2(labelOf(lists.elements, q.element), q.element ~= nil, function()
					setQ("element", cycle(lists.elements, q.element))
				end, "FilterElement")
				c2(labelOf(lists.enchants, q.enchant), q.enchant ~= nil, function()
					setQ("enchant", cycle(lists.enchants, q.enchant))
				end, "FilterEnchant")
			end
			o += 1
			local minBox = box(row2, if q.min then tostring(q.min) else "", "min price", 78, o, "MinPrice")
			o += 1
			local maxBox = box(row2, if q.max then tostring(q.max) else "", "max price", 78, o, "MaxPrice")
			local function priceChanged()
				local mn, mx = numberIn(minBox), numberIn(maxBox)
				if mn ~= q.min or mx ~= q.max then
					q.min, q.max, q.page = mn, mx, 1
					search()
				end
			end
			minBox.FocusLost:Connect(priceChanged)
			maxBox.FocusLost:Connect(priceChanged)
			c2("CLEAR", false, function()
				q = { sort = q.sort, page = 1 }
				search()
			end, "FilterClear")
		end

		local b = market.browse or { rows = market.listings or {}, page = 1, pages = 1, total = #(market.listings or {}) }
		if market.closed then
			note("Other players' things are away for a moment (yours are safe). The city's people are still selling.", Theme.tint.orange)
		elseif market.searchable == false then
			note("Search is down for a moment (the index didn't answer). Your listings and bids are safe: MY LISTINGS and MY BIDS still work.", C.crimsonHi)
		end
		local rows = b.rows or {}
		if (b.total or 0) == 0 then
			if anyFilter() then
				Kit.empty(body, if q.from == "players" and market.browse and market.browse.counts and market.browse.counts.city > 0 then "No player is selling that right now. The city's people are." else "Nothing for sale matches that.", nextOrder(), { "Show everything", function()
					q = { sort = q.sort, page = 1 }
					search()
				end })
			else
				-- (what is traded here, and a way on that is any use: to sell, once there is something to)
				local s = market.sellables or {}
				local own = #(s.weapons or {}) > 0 or #(s.accessories or {}) > 0
				Kit.empty(body, "Nobody is selling right now. This is what Hunters trade here.", nextOrder(), if own then { "Sell something", function()
					toTab("sell")
				end } else "buy", "browse")
			end
		end
		-- the best for you today (the server's pick: server/AuctionHouse browse)
		local first = (b.page or 1) == 1 and not anyFilter()
		if first and b.tale then
			taleOf(b.tale)
		end
		local pick = if first then b.pick else nil
		if pick then
			pickOf(pick)
		end
		-- the spotlights (the first page, nothing filtered, a grid): one row on a phone, two at most
		if (b.page or 1) == 1 and not anyFilter() and view == "grid" and #rows >= 4 then
			local shown = {}
			if pick then
				shown[pick.id] = true
			end
			if b.tale then
				shown[b.tale.id] = true
			end
			local function top(list: { any }, score: (any) -> number?, n: number): { any }
				local scored = {}
				for _, v in list do
					local s = if shown[v.id] then nil else score(v)
					if s then
						table.insert(scored, { v = v, s = s })
					end
				end
				table.sort(scored, function(x, y)
					return x.s > y.s
				end)
				local out = {}
				for i = 1, math.min(n, #scored) do
					table.insert(out, scored[i].v)
					shown[scored[i].v.id] = true
				end
				return out
			end
			-- (b.ending: the auctions that end first, of everything there is, not only this page)
			local ending = top(b.ending or rows, function(v)
				return if v.mode == "auction" and (v.left or 1e9) < 6 * 3600 then -(v.left or 0) else nil
			end, 4)
			local hot = top(rows, function(v)
				return if (v.bids or 0) > 0 and not v.city then v.bids else nil
			end, 4)
			local best = top(rows, function(v)
				if v.kind ~= "weapon" then
					return nil
				end
				return (v.power or 0) + (if v.shiny then 100 else 0) + (v.stars or 1) * 10
			end, 4)
			local most, up = if narrow then 1 else 2, 0
			for _, s in { { "Featured_ending", "ENDING SOON · BID NOW", Theme.tint.orange, ending, 2 }, { "Featured_hot", "HOT · THE MOST BIDS", BAD, hot, 2 }, { "Featured_top", "THE BEST ON SALE", GOLD, best, 3 } } :: { any } do
				if up < most and #s[4] >= (if narrow then s[5] else 3) then -- (two alone would be stretched right across a PC's page)
					up += 1
					spotlight(s[1], s[2], s[3], s[4])
				end
			end
		end
		if narrow then
			note(HOW)
		end
		if (b.total or 0) > 0 then
			heading(string.format("%s FOR SALE%s", num(b.total), if (b.pages or 1) > 1 then string.format(" · PAGE %d OF %d", b.page or 1, b.pages or 1) else ""), C.sub)
		end
		if view == "grid" then
			local cols, cellW, cellH = gridMeasure()
			-- (room for enchants and buffs only where something on the page has them)
			local rich = false
			for _, v in rows do
				rich = rich or (type(v.enchants) == "table" and #v.enchants > 0) or buffOf(v) ~= nil
			end
			cellH += if rich then 40 else 0
			local grid = kept.grid
			if not (grid and grid.Parent == body and kept.rich == rich) then
				if grid then
					grid:Destroy()
				end
				kept.cards = {}
				grid = gridOf(body, "Grid", cols, cellW, cellH)
				kept.grid, kept.rich = grid, rich
			end
			grid.Visible = true
			grid.LayoutOrder = nextOrder()
			for _, e in kept.cards do
				e.used = false
			end
			local n = 0
			for i, v in rows do
				-- (the pick stands at the top already)
				if not (pick and pick.id == v.id) then
					gridCard(grid, v, i, cellW, rich)
					n += 1
				end
			end
			for id, e in table.clone(kept.cards) do
				if not e.used then
					e.f:Destroy()
					kept.cards[id] = nil
				end
			end
			grid.Visible = n > 0
		else
			for _, v in rows do
				local status = nil
				if v.mine then
					status = '<font color="' .. Kit.tone.money .. '">YOUR LISTING</font>'
				elseif v.leading then
					status = '<font color="' .. Kit.tone.good .. '">YOU HAVE THE HIGH BID</font>'
				end
				card(nextOrder(), v, function(side)
					rowButtons(side, v)
				end, status, true)
			end
		end
		-- (what comes out of a Gate is rolled there, not here: its odds are shown, as the market
		-- always has; nothing in the house is left to chance)
		local odds = market.odds
		if type(odds) == "table" and type(odds.stars) == "table" then
			local sw = odds.stars
			local total = math.max(1, (sw[1] or 0) + (sw[2] or 0) + (sw[3] or 0))
			note(string.format("What you see is what you get. (Drops in a Gate: ★ %d%%, ★★ %d%%, ★★★ %d%%, Shiny 1 in %d; nothing here changes them.)", math.floor((sw[1] or 0) / total * 100 + 0.5), math.floor((sw[2] or 0) / total * 100 + 0.5), math.floor((sw[3] or 0) / total * 100 + 0.5), math.floor(1 / (odds.shiny or (1 / 60)) + 0.5)), C.faint)
		end
		if (b.pages or 1) > 1 then
			local pager = chipRow(34)
			chip(pager, "< PREV", false, function()
				q.page = math.max(1, (b.page or 1) - 1)
				search()
			end, 1, "PrevPage")
			chip(pager, string.format("%d / %d", b.page or 1, b.pages or 1), true, function() end, 2, "PageNo")
			chip(pager, "NEXT >", false, function()
				q.page = math.min(b.pages or 1, (b.page or 1) + 1)
				search()
			end, 3, "NextPage")
		end
	end

	-- ── DETAIL: one listing, large ──
	-- (the compare's columns: where THIS ONE, IN YOUR HAND and the difference start)
	local COLS = if narrow then { 0.24, 0.52, 0.75 } else { 0.3, 0.58, 0.8 }
	local function statRow(parent: Instance, name: string, k: string, a: string, b: string?, delta: number?, order: number)
		-- (each cell wraps, and the row grows to its tallest: a long grade or number is never cut)
		local r = new("Frame", { Name = name, BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.2, Size = UDim2.new(1, 0, 0, 26), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = Z, Parent = parent }, { Kit.corner(5), Kit.padding(0, 10, 0, 10) })
		label(r, "Key", k, 12, C.sub, F.uiMedium, 0, { Size = UDim2.new(COLS[1], -4, 0, 26), TextYAlignment = Enum.TextYAlignment.Center })
		label(r, "This", a, 13, C.text, F.uiBold, 0, { Position = UDim2.fromScale(COLS[1], 0), Size = UDim2.new(COLS[2] - COLS[1], -4, 0, 26), TextYAlignment = Enum.TextYAlignment.Center })
		if b then
			label(r, "Yours", b, 12, C.faint, F.uiMedium, 0, { Position = UDim2.fromScale(COLS[2], 0), Size = UDim2.new(COLS[3] - COLS[2], -4, 0, 26), TextYAlignment = Enum.TextYAlignment.Center })
		end
		if delta and delta ~= 0 then
			local up = delta > 0
			local mag = math.abs(delta)
			local word = num(mag)
			if mag < 10 and math.floor(mag) ~= mag then
				word = string.format("%.1f", mag)
			end
			label(r, "Delta", (if up then "+" else "-") .. word, 12, if up then GOOD else BAD, F.display, 0, { AutomaticSize = Enum.AutomaticSize.None, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1 - COLS[3], 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = false })
		elseif b then
			label(r, "Delta", "=", 12, C.faint, F.display, 0, { AutomaticSize = Enum.AutomaticSize.None, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1 - COLS[3], 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = false })
		end
		return r
	end
	-- the bids as bars, the start as a line under them
	local function bidChart(parent: Instance, v: any, order: number)
		local hist = if type(v.history) == "table" then v.history else {}
		local wrap = new("Frame", { Name = "BidChart", BackgroundColor3 = C.panelLo, Size = UDim2.new(1, 0, 0, 120), LayoutOrder = order, ZIndex = Z, Parent = parent }, { Kit.corner(8), Kit.stroke(MANA, 1, 0.6) })
		if #hist == 0 then
			label(wrap, "Empty", if v.mode == "auction" then string.format("It starts at <b>%s</b>: yours could be the first bid.", cash(v.start or v.price)) else string.format("A fixed price: <b>%s</b>, no bidding. The first to buy it has it.", cash(v.price)), 12, C.sub, F.uiMedium, 0, { Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 0) })
			return wrap
		end
		local start = v.start or hist[1]
		local hi = math.max(start, hist[#hist])
		for _, a in hist do
			hi = math.max(hi, a)
		end
		local lo = math.min(start, hist[1]) * 0.8
		local n = #hist
		local slots = math.max(n, 8)
		local plot = new("Frame", { Name = "Plot", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 24), Size = UDim2.new(1, -24, 1, -50), ZIndex = Z, Parent = wrap })
		for i, a in hist do
			local h = math.clamp((a - lo) / math.max(1, hi - lo), 0.06, 1)
			local last = i == n
			new("Frame", {
				Name = "Bar",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new((i - 1) / slots, 2, 1, 0),
				Size = UDim2.new(1 / slots, -4, h, 0),
				BackgroundColor3 = if last then GOLD else MANA,
				BackgroundTransparency = if last then 0 else 0.25,
				BorderSizePixel = 0,
				ZIndex = Z + 1,
				Parent = plot,
			}, { Kit.corner(3) })
		end
		-- the start price, as a line
		local sh = math.clamp((start - lo) / math.max(1, hi - lo), 0, 1)
		new("Frame", { Name = "StartLine", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 1 - sh, 0), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.faint, BorderSizePixel = 0, ZIndex = Z + 2, Parent = plot })
		label(wrap, "Top", string.format("LAST %d BIDS · HIGH %s", n, cash(hist[n])), 12, C.sub, F.display, 0, { Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 14), AutomaticSize = Enum.AutomaticSize.None })
		label(wrap, "Bottom", string.format("started at %s · %s over the start", cash(start), pct((hist[n] - start) / math.max(1, start))), 12, C.faint, F.uiMedium, 0, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -5), Size = UDim2.new(1, -24, 0, 14), AutomaticSize = Enum.AutomaticSize.None })
		return wrap
	end
	-- SOMEBODY WITH A STORY: what they tell you, what they ask, what you say to it (server: Tales)
	local heard: { [string]: boolean } = {} -- (whose sound was heard: once each)
	local answered: string? = nil -- (the one you answered just now: their words land with a bump)
	local function talkOf(v: any)
		local def = Pieces.kindOf(v)
		if not heard[v.id] then
			heard[v.id] = true
			Motion.sound(def.sound)
		end
		local function tell(c: any)
			local res = act("mkTell", { id = v.id, choice = c.id }, true)
			local t = res and res.tale
			if not t then
				say((res and res.error) or "No answer. Try again in a moment.", false)
				return
			end
			if t.gift or t.wait then
				-- (nothing to buy any more: they say it, and go home)
				detail = nil
				render()
				confirmFrame = Pieces.said(frame, {
					z = Z + 5,
					narrow = narrow,
					v = v,
					say = t.say,
					line = if t.gift then string.format("You paid %s.", cash(t.price)) else "They will ask you again.",
					onClose = function()
						closeConfirm()
						render()
					end,
				}) :: any
			end
		end
		Pieces.talk(body, v, {
			order = nextOrder(),
			narrow = narrow,
			cash = cash,
			money = market.money or 0,
			fresh = answered == v.id,
			onAnswer = function(c: any)
				answered = v.id
				if c.pay then
					-- (money for nothing in your bag: said once more, plainly)
					confirm({
						title = "Give them the money?",
						color = C.good,
						pay = { amount = c.pay, lines = { string.format("Your money: %s → <b>%s</b>", cash(market.money or 0), cash(math.max(0, (market.money or 0) - c.pay))) } },
						lines = { string.format("You take nothing home. %s keeps it.", (v.who and v.who.first) or "The seller") },
						button = "GIVE IT",
						enabled = (market.money or 0) >= c.pay,
						onConfirm = function()
							closeConfirm()
							tell(c)
						end,
					})
				else
					tell(c)
				end
			end,
			onBuy = function()
				askBuy(v)
			end,
		})
		answered = nil
	end
	local function renderDetail()
		local v = detail
		-- the newest view of it (a refresh may have moved its price)
		for _, list in { (market.browse and market.browse.rows) or {}, { market.browse and market.browse.tale }, if v.sale then market.myListings or {} else {} } do
			for _, r in list do
				if r.id == v.id then
					v = r
					detail = r
				end
			end
		end
		local color = colorOf(v)
		local top = chipRow(34)
		chip(top, if tab == "listings" then "< BACK TO MY LISTINGS" else "< BACK TO THE SHOP", false, function()
			detail = nil
			render()
		end, 1, "DetailBack")
		-- (it comes with a story: who brings it, what they ask you, and the price stand first)
		if v.tale then
			talkOf(v)
		end
		local wrap = new("Frame", { Name = "Detail", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = Z, Parent = body })
		-- (a phone: a lower model, so the price and its button are in sight without scrolling)
		local stageH = if narrow then 168 else 340
		local pvSize = if narrow then UDim2.new(1, 0, 0, stageH) else UDim2.fromOffset(340, stageH)
		local stage = new("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = pvSize, ZIndex = Z, Parent = wrap })
		ItemPreview.item(stage, previewItem(v), { size = UDim2.fromScale(1, 1), zIndex = Z + 1, corner = 12, drag = true, speed = 0.4 })
		label(stage, "DragHint", "drag to turn it", 12, C.faint, F.uiMedium, 0, { AutomaticSize = Enum.AutomaticSize.None, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, 0, 0, 14), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = Z + 3 })
		local info = vlist(wrap, "Info", 6, 0, if narrow then UDim2.new(1, 0, 0, 0) else UDim2.new(1, -356, 0, 0))
		if narrow then
			info.Position = UDim2.fromOffset(0, stageH + 10)
		else
			info.Position = UDim2.fromOffset(356, 0)
		end
		-- (the wrap's height follows the taller side)
		local fit, fitColor = Pieces.fit(v)
		local spacer = new("Frame", { Name = "Spacer", BackgroundTransparency = 1, Size = UDim2.new(0, 1, 0, stageH + 8), ZIndex = Z, Parent = wrap })
		local _ = spacer
		local io = 0
		local function o(): number
			io += 1
			return io
		end
		-- (on a phone what it says of itself stands under the price)
		local function later(): number
			return o() + (if narrow then 100 else 0)
		end
		-- (what it does: each thing on a line of its own, the page's own gap between them)
		local function effects(text: string, desc: string?)
			local list = vlist(info, "Effects", 6, later())
			local n = 0
			for _, l in string.split(text, "\n") do
				if l ~= "" then
					n += 1
					-- (a named one starts with its name in color: a block of white lines was hard to read)
					local head, rest = string.match(l, "^([%a][^:<]*): (.+)$")
					label(list, "Effect", if head and #head <= 30 then string.format('<font color="#%s"><b>%s</b></font>  %s', hex(C.accentHi), head, rest) else l, 13, C.text, F.uiMedium, n)
				end
			end
			if desc then
				label(list, "Desc", desc, 13, C.sub, F.uiMedium, n + 1)
			end
		end
		-- (its stars and enchants stand right under it: the name is only the name here)
		label(info, "ItemName", if v.kind == "weapon" then plainName(v) else v.name or v.label or "?", 22, color:Lerp(Color3.new(1, 1, 1), 0.2), F.title, o())
		local badges = hlist(info, "Badges", 30, 8, o())
		local badge = HunterUi.rankBadge(v.grade or "E", 28)
		badge.LayoutOrder = 1
		badge.Parent = badges
		local wearing = v.kind == "accessory"
		local wdef = if wearing then wearDef(v) else nil
		label(badges, "Rarity", if v.kind == "weapon" then ItemPreview.rarity(v.stars, v.shiny).label elseif wearing then string.upper(rarityName(v.rarity)) else factsOf(v), 15, color, F.display, 2, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), TextWrapped = false })
		if v.kind == "weapon" and v.class then
			local cb = HunterUi.classBadge(v.class, 26)
			cb.LayoutOrder = 3
			cb.Parent = badges
			label(badges, "Family", string.upper(v.family or "") .. (if v.element and v.element ~= "none" then " · " .. string.upper(v.element) else ""), 12, C.sub, F.display, 4, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), TextWrapped = false })
		elseif wearing then
			-- its slot, and the class it's cut for
			new("TextLabel", { Name = "Slot", Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.panelHi, Text = string.upper(slotName(v)), TextColor3 = C.text, FontFace = F.display, TextSize = 12, LayoutOrder = 3, ZIndex = Z, Parent = badges }, { Kit.round(), Kit.padding(0, 9, 0, 9), Kit.stroke(color, 1, 0.45) })
			if v.class then
				local cb = HunterUi.classBadge(v.class, 26)
				cb.LayoutOrder = 4
				cb.Parent = badges
			else
				label(badges, "AnyClass", "ANY CLASS", 12, C.sub, F.display, 4, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), TextWrapped = false })
			end
		end
		if wearing then
			-- what it gives, its set, and the build it's cut for
			local stats, synergy, archName = wearWords(wdef)
			effects((stats or v.effect or "") .. ".", v.desc)
			local W = wearMod()
			local set = wdef and wdef.set and W and W.setById[wdef.set]
			if set or v.setName then
				label(info, "SetLine", string.format('<font color="#%s"><b>%s</b></font> · %d pieces · bonuses at %s worn', hex(WEAR_COLOR:Lerp(Color3.new(1, 1, 1), 0.3)), string.upper(setWord((set and set.name) or v.setName or "")), set and #set.pieces or 0, if set and #set.pieces >= 5 then "2, 3 and 5" else "2 and 3"), 12, C.sub, F.uiMedium, later())
			end
			if synergy and archName then
				label(info, "Synergy", string.format('<font color="' .. Kit.tone.money .. '"><b>%s SYNERGY</b></font> · worn by the %s build: %s', string.upper(archName), archName, synergy), 12, C.sub, F.uiMedium, later())
			end
		elseif v.desc or v.effect then
			local buff = buffOf(v)
			-- (a weapon's enchants have their own cards further down: they were read out here as well)
			local said = WeaponCard.withoutBuff(v.effect, buff)
			if v.kind == "weapon" and #(v.enchants or {}) > 0 then
				said = string.gsub(said or "", "%s*Enchanted: .*$", "")
			end
			effects(Kit.lines(said), v.desc)
			WeaponCard.buffLine(info, buff, { order = later(), textSize = 13, zIndex = Z })
		end
		if fit and not v.mine then
			label(info, "Fit", fit, 17, fitColor, F.uiBold, o())
		end
		-- who sells it, and why
		if v.city and not v.sale and not v.tale then
			Pieces.sellerBox(info, v, { px = if narrow then 60 else 68, order = o(), z = Z })
		end
		-- the price, the clock, the buttons
		if not v.tale then
			local priceBox = new("Frame", { Name = "PriceBox", BackgroundColor3 = C.panelHi, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o(), ZIndex = Z, Parent = info }, {
				Kit.corner(10),
				Kit.stroke(GOLD, 1, 0.5),
				Kit.padding(10, 12, 10, 12),
				new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			label(priceBox, "PriceWord", if v.sale and v.bids == 0 then "YOUR LOWEST PRICE" else priceWord(v), 12, C.faint, F.display, 1)
			label(priceBox, "Price", (if v.full and v.full > v.price then string.format('<font size="17" color="#%s">%s</font>  ', hex(C.faint), if narrow then short(v.full) else cash(v.full)) else "") .. cash(v.price), 28, GOLD, F.display, 2)
			local clock = label(priceBox, "Timer", "", 12, if (v.left or 0) < 3600 then BAD else C.sub, F.uiMedium, 3)
			local meta = (if v.mode == "auction" then string.format("%d bid%s · ", v.bids or 0, if v.bids == 1 then "" else "s") else "") .. "%s left" .. (if v.sale then "" elseif v.city then (if v.by and not v.leading then " · " .. string.gsub(v.by, "%%", "%%%%") .. " leads" else "") else " · sold by " .. string.gsub(v.seller or "a Hunter", "%%", "%%%%"))
			clock.Text = string.format(meta, left(v.left))
			timer(clock, v.left, meta)
			-- (the BID and BUY buttons say it themselves; without them it is said here)
			if v.mode == "auction" and v.minBid and (v.mine or v.leading) then
				label(priceBox, "MinBid", string.format("The next bid: at least %s.%s", cash(v.minBid), if v.buyout then string.format(" Buy it out: %s.", cash(v.buyout)) else ""), 12, C.sub, F.uiMedium, 4)
			end
			-- (one big button; what else can be done with it is smaller, under it)
			local acts = vlist(priceBox, "Actions", 8, 5)
			local function big(name: string, text: string, enabled: boolean, order: number, fn: () -> (), style: string?)
				Kit.button({ name = name, text = text, style = style or "primary", textSize = if style then 14 else 17, size = UDim2.new(1, 0, 0, if style then 40 else 50), order = order, enabled = enabled, zIndex = Z + 1, parent = acts, onClick = fn })
			end
			local money = market.money or 0
			if v.sale then
				-- (yours, and the city is bidding on it now)
				label(acts, "Gets", string.format('%s <font color="#%s"><b>%s</b></font> after the house\'s %s.', if v.bids == 0 then "At that price you get" else "You get", hex(GOLD), cash(v.gets), pct(market.fee)), 14, C.text, F.uiMedium, 1)
				label(acts, "Next", if v.last then (if v.bids > 0 then "Nobody goes higher. It is sold in a moment." else "Nobody wants it at that price. It comes back in a moment.") elseif v.bids == 0 then "People are looking at it." else "They are bidding. The highest gets it.", 13, C.sub, F.uiMedium, 2)
				if v.canCancel then
					big("Cancel", "TAKE IT BACK", true, 3, function()
						act("mkCancel", { id = v.id })
					end, "ghost")
				end
			elseif v.mine then
				label(acts, "Yours", "YOUR LISTING", 14, GOLD, F.display, 1)
			elseif v.leading then
				label(acts, "Leading", "YOU HAVE THE HIGH BID", 17, GOOD, F.display, 1)
			else
				if v.mode == "auction" then
					local least = v.minBid or v.price or 1
					big("Bid", "BID " .. cash(least), money >= least, 1, function()
						askBid(v)
					end)
				end
				if v.buyout then
					big("Buy", (if v.mode == "auction" then "OR BUY IT NOW · " else "BUY · ") .. cash(v.buyout), money >= v.buyout, 2, function()
						askBuy(v)
					end, if v.mode == "auction" then "secondary" else nil)
				end
				if v.haggle and v.haggle.can and #Pieces.offers(v.price) > 0 then
					big("Haggle", "OFFER LESS", true, 3, function()
						askLess(v)
					end, "ghost")
				elseif v.haggle and v.haggle.line then
					label(acts, "Said", string.format("%s: “%s”", (v.who and v.who.first) or "They", v.haggle.line), 13, C.sub, F.uiMedium, 3)
				end
				local need = if v.mode == "auction" then v.minBid or v.price else v.price
				if money < need then
					label(acts, "Short", string.format("You need %s more.", cash(need - money)), 13, BAD, F.uiMedium, 4)
				end
			end
		end
		if v.sale then
			-- (who wants it, right under the price: that is what this page is for)
			label(info, "BidsWord", if #(v.history or {}) > 0 then "WHO IS BIDDING" else "NOBODY HAS SPOKEN YET", 14, C.text, F.display, o())
			Pieces.bidders(info, v, { order = o(), z = Z, most = 5 })
			return
		end
		-- its worth against its price
		local worth = v.value or 0
		if worth > 0 then
			local ratio = (v.price or 0) / math.max(1, worth)
			local verdict = if ratio <= 0.85 then string.format('<font color="' .. Kit.tone.good .. '">%s under its worth</font>', pct(1 - ratio)) elseif ratio >= 1.2 then string.format('<font color="' .. Kit.tone.bad .. '">%s over its worth</font>', pct(ratio - 1)) else "about what it's worth"
			label(info, "Suggest", string.format("SUGGESTED PRICE: about <b>%s</b> (its worth%s). At %s it's %s.", cash(worth), if v.kind == "weapon" then ", enchants and all" else "", cash(v.price), verdict), 12, C.sub, F.uiMedium, later())
		end

		-- who bids against you (the city's people have names)
		if v.city and v.mode == "auction" and type(v.history) == "table" and #v.history > 0 then
			heading("WHO IS BIDDING", GOLD)
			Pieces.bidders(body, v, { order = nextOrder(), z = Z, most = 5 })
		end

		-- the rest, under both
		local wornV, wornN = nil, 0
		if wearing then
			wornV, wornN = wornOf(market, wdef and wdef.slot or v.slot)
		end
		heading("ITS NUMBERS" .. (if v.kind == "weapon" then " · AGAINST THE WEAPON IN YOUR HAND" elseif wearing then " · AGAINST WHAT YOU WEAR ON YOUR " .. string.upper(slotName(v)) else ""), GOLD)
		local cmp = vlist(body, "Compare", 4, nextOrder())
		if wearing then
			-- every number it has, against the piece you wear in that slot (of two, the weaker)
			local mine = wornV
			local mdef = if mine then wearDef(mine) else nil
			local head = new("Frame", { Name = "CompareHead", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 0, ZIndex = Z, Parent = cmp }, { Kit.padding(0, 10, 0, 10) })
			label(head, "This", "THIS ONE", 12, color, F.display, 0, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromScale(COLS[1], 0), Size = UDim2.new(COLS[2] - COLS[1], 0, 1, 0), TextWrapped = false })
			label(head, "Yours", if mine then "YOU WEAR" else "NOTHING WORN", 12, C.faint, F.display, 0, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromScale(COLS[2], 0), Size = UDim2.new(COLS[3] - COLS[2], 0, 1, 0), TextWrapped = false })
			local a, b = wearNumbers(wdef), wearNumbers(mdef)
			local n, better, worse = 0, 0, 0
			for _, row in WEAR_ROWS do
				local key = row[1]
				local x, y = a[key] or 0, b[key] or 0
				if x ~= 0 or y ~= 0 then
					n += 1
					local d = x - y
					if d > 0 then
						better += 1
					elseif d < 0 then
						worse += 1
					end
					statRow(cmp, "Stat_" .. key, row[2], if x ~= 0 then string.format(row[3], x) else "-", if mine then (if y ~= 0 then string.format(row[3], y) else "-") else nil, d, n)
				end
			end
			local gi, mgi = gradeIndex(v.grade), if mine then gradeIndex(mine.grade) else 0
			statRow(cmp, "Grade", "Grade", (v.grade or "?") .. "-grade " .. rarityName(v.rarity), if mine then (mine.grade or "?") .. "-grade " .. rarityName(mine.rarity) else nil, if mine then gi - mgi else nil, n + 1)
			local mw = if mine then (mine.suggest and mine.suggest.worth or mine.value or 0) else 0
			statRow(cmp, "Worth", "Worth", num(v.value), if mine then num(mw) else nil, if mine then (v.value or 0) - mw else nil, n + 2)
			local verdict
			if not mine then
				verdict = string.format("You wear nothing on your %s: everything here is added to you.", string.lower(slotName(v)))
			else
				local mineName = mine.name or mine.label or "your piece"
				local two = if wornN > 1 then string.format(" (the weaker of your two: it's the one this would take the place of)") else ""
				if better > 0 and worse == 0 then
					verdict = string.format('<font color="' .. Kit.tone.good .. '">Better than your %s</font>%s in every number that differs.', mineName, two)
				elseif worse > 0 and better == 0 then
					verdict = string.format('<font color="' .. Kit.tone.bad .. '">Weaker than your %s</font>%s: worth it for its set or its build, or to sell on.', mineName, two)
				elseif better == 0 and worse == 0 then
					verdict = string.format("Just like your %s%s.", mineName, two)
				else
					verdict = string.format("Against your %s%s: better in %d, weaker in %d.", mineName, two, better, worse)
				end
			end
			note(verdict, C.sub, cmp).LayoutOrder = n + 9
			-- its set: the pieces and what wearing them together gives
			local W = wearMod()
			local set = wdef and wdef.set and W and W.setById[wdef.set]
			if set then
				heading("THE " .. string.upper(setWord(set.name or "")), WEAR_COLOR:Lerp(Color3.new(1, 1, 1), 0.25))
				local setBox = vlist(body, "SetBox", 4, nextOrder())
				local owned: { [string]: string } = {}
				for _, s in (market.sellables and market.sellables.accessories) or {} do
					if s.gear then
						owned[s.gear] = if s.equipped then "worn" else "owned"
					end
				end
				local ns = {}
				for k in set.tiers or {} do
					table.insert(ns, k)
				end
				table.sort(ns)
				for i, k in ns do
					local text = ""
					pcall(function()
						text = W.bonusText(W.norm(set.tiers[k]))
					end)
					local tr = new("Frame", { Name = "SetTier", BackgroundColor3 = C.panelLo, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, ZIndex = Z, Parent = setBox }, { Kit.corner(5), Kit.padding(6, 10, 6, 10) })
					label(tr, "Tier", string.format('<font color="#%s"><b>%d WORN</b></font> · %s', hex(WEAR_COLOR:Lerp(Color3.new(1, 1, 1), 0.35)), k, text), 12, C.text, F.uiMedium, 0)
				end
				local pieces = {}
				for _, pid in set.pieces or {} do
					local p = W.find(pid)
					if p then
						local mark = if owned[pid] == "worn" then ' <font color="' .. Kit.tone.good .. '">(worn)</font>' elseif owned[pid] then ' <font color="' .. Kit.tone.good .. '">(yours)</font>' elseif pid == v.gear then ' <font color="' .. Kit.tone.money .. '">(this one)</font>' else ""
						table.insert(pieces, string.format("%s <font color=\"" .. Kit.tone.sub .. "\">%s</font>%s", p.name, string.lower(W.KIND_NAMES[p.slot] or p.slot), mark))
					end
				end
				label(setBox, "SetPieces", "THE PIECES: " .. table.concat(pieces, " · "), 12, C.sub, F.uiMedium, #ns + 1)
			end
		elseif v.kind == "weapon" then
			local mine = equippedOf(market)
			local mineLine = if mine then (mine.label or mine.name or "your weapon") else nil
			local head = new("Frame", { Name = "CompareHead", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 0, ZIndex = Z, Parent = cmp }, { Kit.padding(0, 10, 0, 10) })
			label(head, "This", "THIS ONE", 12, color, F.display, 0, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromScale(COLS[1], 0), Size = UDim2.new(COLS[2] - COLS[1], 0, 1, 0), TextWrapped = false })
			label(head, "Yours", if mine then "IN HAND" else "BARE HANDS", 12, C.faint, F.display, 0, { AutomaticSize = Enum.AutomaticSize.None, Position = UDim2.fromScale(COLS[2], 0), Size = UDim2.new(COLS[3] - COLS[2], 0, 1, 0), TextWrapped = false })
			local mp = if mine then (mine.power or 0) else 0
			statRow(cmp, "Power", "Power", string.format("%d", v.power or 0), string.format("%d", mp), (v.power or 0) - mp, 1)
			local gi, mgi = gradeIndex(v.grade), if mine then gradeIndex(mine.grade) else 0
			statRow(cmp, "Grade", "Grade", (v.grade or "?") .. "-grade", if mine then (mine.grade or "?") .. "-grade" else "-", gi - mgi, 2)
			local st, mst = v.stars or 1, if mine then (mine.stars or 1) else 0
			statRow(cmp, "StarsRow", "Stars", string.rep("★", st) .. (if v.shiny then " SHINY" else ""), if mine then string.rep("★", mst) .. (if mine.shiny then " SHINY" else "") else "-", st - mst, 3)
			local ne, mne = #(v.enchants or {}), if mine then #(mine.enchants or {}) else 0
			statRow(cmp, "EnchantCount", "Enchants", tostring(ne), if mine then tostring(mne) else "-", ne - mne, 4)
			statRow(cmp, "Element", "Element", string.upper(v.element or "none"), if mine then string.upper(mine.element or "none") else "-", nil, 5)
			statRow(cmp, "Worth", "Worth", num(v.value), if mine then num(mine.value or (mine.suggest and mine.suggest.worth) or 0) else "-", (v.value or 0) - (if mine then (mine.value or (mine.suggest and mine.suggest.worth) or 0) else 0), 6)
			local verdict
			if not mine then
				verdict = "You have no weapon in hand: anything here is a step up from bare hands."
			elseif (v.power or 0) > mp then
				verdict = string.format('<font color="' .. Kit.tone.good .. '">Stronger than your %s</font> by %d power.', mineLine, (v.power or 0) - mp)
			elseif (v.power or 0) < mp then
				verdict = string.format('<font color="' .. Kit.tone.bad .. '">Weaker than your %s</font> by %d power: worth it for its enchants or to sell on.', mineLine, mp - (v.power or 0))
			else
				verdict = string.format("As strong as your %s.", mineLine)
			end
			note(verdict, C.sub, cmp).LayoutOrder = 9
			-- the enchants, explained
			local list = v.enchants or {}
			if #list > 0 then
				heading("ITS ENCHANTS", MANA)
				local ench = vlist(body, "EnchantList", 4, nextOrder())
				for i, e in list do
					local col = WeaponCard.rgb(e.color)
					local er = new("Frame", { Name = "Enchant", BackgroundColor3 = col:Lerp(C.panel, 0.85), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, ZIndex = Z, Parent = ench }, {
						Kit.corner(8),
						Kit.stroke(col, 1, 0.5),
						Kit.padding(8, 10, 8, 10),
						new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
					})
					label(er, "Name", string.upper(e.name or e.id or "?"), 13, col:Lerp(Color3.new(1, 1, 1), 0.2), F.display, 1)
					label(er, "Desc", e.desc or "", 12, C.sub, F.uiMedium, 2)
				end
			end
		else
			statRow(cmp, "Qty", "How many", num(v.qty), nil, nil, 1)
			statRow(cmp, "Unit", "Worth each", num(v.unit), nil, nil, 2)
			statRow(cmp, "Each", "You pay each", num((v.price or 0) / math.max(1, v.qty or 1)), nil, nil, 3)
			note(v.effect or "", C.sub, cmp).LayoutOrder = 9
		end
		if not v.city then
			heading("ITS BIDS", MANA)
			bidChart(body, v, nextOrder())
		end
	end

	-- ── SELL ──
	local function pickToSell(kind: string, v: any, grade: number?)
		selling = { kind = kind, gear = v.gear, grade = grade, view = v }
		local suggestion = v.suggest and (v.suggest.prefill or v.suggest.worth) or v.value or 1
		-- (the city first: it takes minutes, and somebody is always there)
		form = { way = "city", mode = "fixed", price = nil, buyout = nil, hours = 48, qty = nil, low = nil, suggestion = suggestion }
		render()
	end
	-- (you said to somebody's face that you'd never sell this one: said before you do)
	local function promiseLine(v: any): string?
		return if v.promise then string.format('<font color="#%s">You promised %s you\'d never sell this.</font>', hex(Theme.tint.orange), v.promise) else nil
	end
	local function renderSellForm()
		local v = selling.view
		local isMat = selling.kind ~= "weapon" and selling.kind ~= "accessory"
		local isWear = selling.kind == "accessory"
		local have = if selling.kind == "crystals" then market.sellables.crystals elseif selling.kind == "cores" then market.sellables.cores[selling.grade] else 1
		local defaultQty = if selling.kind == "crystals" then 100 else 5
		local qty = if isMat then math.clamp(form.qty or math.min(have, defaultQty), 1, math.max(1, have)) else 1
		local unitSuggest = nil
		if isMat then
			local s = if selling.kind == "crystals" then market.sellables.crystalSuggest else market.sellables.coreSuggest[selling.grade]
			unitSuggest = s and (s.prefill or s.worth) or 1
		end
		local suggested = if isMat then math.max(1, math.floor((unitSuggest or 1) * qty + 0.5)) else form.suggestion
		local price = form.price or suggested
		local hours = form.hours
		-- (what the city's people pay: for this very thing, or worked out from a hundred crystals, ten cores)
		local town = v.town
		if isMat then
			local s = market.sellables
			local per = if selling.kind == "crystals" then 100 else 10
			local t = if selling.kind == "crystals" then s.crystalsTown else (s.coresTown and s.coresTown[selling.grade])
			town = nil
			if t then
				local function of(n: number): number
					return math.floor(n * qty / per)
				end
				town = { from = of(t.from), most = of(t.most), keep = of(t.keep), top = of(t.top), who = t.who, say = t.say }
				if town.from < 1 then
					town = nil
				end
			end
		end
		local toCity = town ~= nil and market.city == true and (form.way == "city" or market.closed == true)
		-- (a phone: the way back is the first line, as on a listing's page, and what you're selling says less
		-- about how it fights: what you get and the button are in sight without scrolling)
		local function another()
			selling = nil
			render()
		end
		if narrow then
			chip(chipRow(34), "< PICK ANOTHER", false, another, 1, "Unpick")
		else
			heading("PUT IT UP")
		end
		local shown = table.clone(v)
		if isMat then
			shown.qty = qty
			shown.name = if selling.kind == "crystals" then string.format("%s mana crystals", num(qty)) else string.format("%s %s-rank monster cores", num(qty), LETTERS[selling.grade])
		end
		-- the item, large, with its name and what it is
		-- (a phone: a small model beside its name and the rest under both)
		local head = new("Frame", { Name = "SellHead", BackgroundColor3 = C.panelHi, Size = UDim2.new(1, 0, 0, if narrow then 112 else 190), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = Z, Parent = body }, { Kit.corner(10), Kit.stroke(colorOf(shown), 1, 0.5), Kit.padding(0, 0, 10, 0) })
		local px = if narrow then 92 else 174
		local beside = head
		if narrow then
			new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = head })
			beside = new("Frame", { Name = "Thing", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, px + 8), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = Z, Parent = head })
		end
		ItemPreview.item(beside, previewItem(shown), { size = UDim2.fromOffset(px, px), position = UDim2.fromOffset(8, 8), zIndex = Z + 1, corner = 10, drag = true, tag = not narrow })
		local words = vlist(beside, "Words", 4, 0, UDim2.new(1, -(px + 32), 0, 0))
		words.Position = UDim2.fromOffset(px + 20, if narrow then 9 else 12)
		local under = if narrow then vlist(head, "Under", 4, 2, UDim2.new(1, -20, 0, 0)) else words
		label(words, "ItemName", cardName(shown), 18, colorOf(shown):Lerp(Color3.new(1, 1, 1), 0.2), F.title, 1)
		label(words, "Facts", factsOf(shown), 12, C.sub, F.ui, 2)
		if type(shown.enchants) == "table" and #shown.enchants > 0 then
			WeaponCard.chips(words, shown.enchants, { order = 3, size = UDim2.new(1, 0, 0, 18) })
		end
		local shownBuff = buffOf(shown)
		WeaponCard.buffLine(words, shownBuff, { order = 4, zIndex = Z })
		if not narrow then
			label(under, "Effect", WeaponCard.withoutBuff(shown.effect, shownBuff), 12, C.faint, F.uiMedium, 5)
		end
		if shown.equipped then
			label(under, "Worn", if isWear then '<font color="' .. Kit.tone.money .. '">YOU WEAR IT</font> · selling it takes it off' else '<font color="' .. Kit.tone.money .. '">IT IS IN YOUR HAND</font> · selling it leaves the hand empty', 12, C.sub, F.uiMedium, 6)
		end
		if v.promise then
			label(under, "Promise", promiseLine(v) :: string, 14, C.text, F.uiBold, 7)
		end
		local whoWants = town and town.who and market.sellables.people and market.sellables.people[town.who]
		if whoWants then
			new("Frame", { Name = "Gap", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 2), LayoutOrder = 7, ZIndex = Z, Parent = under })
			-- (a phone: as short as on its card in the list)
			Pieces.wants(under, whoWants, town.say, if narrow then { px = 34, order = 8, z = Z } else { px = 46, order = 8, z = Z, word = "MIGHT WANT IT" })
		end
		if not narrow then
			button(hlist(under, "UnpickRow", 34, 6, 9), "PICK ANOTHER", C.sub, true, another, 1, "Unpick", "back")
		end
		-- how many of them (it counts for both ways)
		local qtyBox: TextBox? = nil
		if isMat then
			local many = chipRow()
			new("TextLabel", { Name = "Label", Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "HOW MANY", TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 12, LayoutOrder = 1, ZIndex = Z, Parent = many })
			qtyBox = box(many, tostring(qty), "how many", 64, 2, "Qty")
			new("TextLabel", { Name = "Label", Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = string.format("(you have %s)", num(have)), TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 12, LayoutOrder = 3, ZIndex = Z, Parent = many })
		end
		-- who buys it: two ways, each a card that says what it brings and how long it takes
		if market.city then
			heading("WHO BUYS IT?")
			local ways = new("Frame", { Name = "Ways", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = Z, Parent = body }, {
				new("UIListLayout", { FillDirection = if narrow then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			local size = if narrow then UDim2.new(1, 0, 0, 60) else UDim2.new(0.5, -4, 0, 84) -- (at least: they grow)
			Pieces.way(ways, {
				name = "WayCity",
				title = "THE CITY BIDS",
				big = if town then string.format("%s to %s", short(town.keep), cash(town.top)) else "Nobody wants so little",
				line = "People bid on it for a few minutes. You can watch.",
				on = toCity,
				enabled = town ~= nil,
				order = 1,
				size = size,
				onPick = function()
					form.way = "city"
					render()
				end,
			})
			Pieces.way(ways, {
				name = "WayPlayers",
				title = "PLAYERS BUY",
				big = "You name the price",
				line = if market.closed then "Other servers can't be reached right now." else "It stays up for hours, on every server.",
				on = not toCity,
				enabled = market.closed ~= true,
				order = 2,
				size = size,
				onPick = function()
					form.way = "players"
					render()
				end,
			})
		end
		local itemPayload: any
		if selling.kind == "weapon" then
			itemPayload = { kind = "weapon", gear = selling.gear }
		elseif selling.kind == "accessory" then
			itemPayload = { kind = "accessory", gear = selling.gear }
		elseif selling.kind == "crystals" then
			itemPayload = { kind = "crystals", qty = qty }
		else
			itemPayload = { kind = "cores", grade = selling.grade, qty = qty }
		end
		if qtyBox and toCity then
			(qtyBox :: TextBox).FocusLost:Connect(function()
				local n = numberIn(qtyBox :: TextBox)
				if n and n ~= form.qty then
					form.qty, form.price, form.low = n, nil, nil
				end
				render()
			end)
		end
		if toCity and town then
			-- WITH THE CITY: the lowest price, what it brings, and one button
			local low = form.low or town.from
			local ask = chipRow()
			new("TextLabel", { Name = "Label", Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "NOT UNDER", TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 12, LayoutOrder = 1, ZIndex = Z, Parent = ask })
			local lowBox = box(ask, tostring(low), "lowest price", if narrow then 84 else 96, 2, "SellLow")
			new("TextLabel", { Name = "Label", Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "million won", TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 12, LayoutOrder = 3, ZIndex = Z, Parent = ask })
			lowBox.FocusLost:Connect(function()
				form.low = numberIn(lowBox) or form.low
				render()
			end)
			local function left10(n: number): number
				return n - math.floor(n * (market.fee or 0.1) + 0.5)
			end
			local tooHigh, full = low > town.most, (market.limits and market.limits.selling or 0) >= (market.limits and market.limits.city or 3)
			local slip = new("Frame", { Name = "Receipt", BackgroundColor3 = C.panelLo, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = Z, Parent = body }, {
				Kit.corner(10),
				Kit.stroke(GOLD, 1, 0.6),
				Kit.padding(10, 12, 10, 12),
				new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			label(slip, "YouGet", if tooHigh then "NOBODY PAYS THAT" else string.format('YOU GET <font color="' .. Kit.tone.money .. '">%s</font> OR MORE', cash(left10(low))), 18, if tooHigh then BAD else C.text, F.display, 1)
			label(slip, "Note", if tooHigh then string.format("The most anybody in the city pays for it is %s. Ask less, or sell it to players.", cash(town.most)) elseif narrow then string.format("The highest bid gets it. The house keeps %s.", pct(market.fee)) else string.format("They bid against each other, and the highest gets it. The house keeps %s of the price.", pct(market.fee)), 13, C.sub, F.uiMedium, 2)
			if not tooHigh then
				label(slip, "Note", if narrow then "If nobody buys it, it comes back for free." else string.format("Nobody wants it at %s? It comes straight back, and it costs you nothing.", cash(low)), 13, C.sub, F.uiMedium, 3)
			end
			if full then
				label(slip, "Note", "The city is bidding on three things of yours already. Wait for one to sell.", 13, BAD, F.uiMedium, 4)
			end
			Kit.button({ name = "LetThemBid", text = "LET THEM BID", style = "primary", textSize = 17, size = if narrow then UDim2.new(1, 0, 0, 50) else UDim2.fromOffset(300, 50), order = nextOrder(), enabled = not tooHigh and not full, zIndex = Z + 1, parent = body, onClick = function()
				local res = act("mkCity", { item = itemPayload, low = numberIn(lowBox) or low })
				if res and res.ok then
					-- (straight to its page: the first of them speaks up in a few seconds)
					for _, r in (market and market.myListings) or {} do
						if r.id == res.sale then
							tab = "listings"
							m.setTab("listings")
							openDetail(r)
							return
						end
					end
					toTab("listings")
				end
			end })
			return
		end
		-- FOR PLAYERS: how it's sold
		local modeRow = chipRow()
		chip(modeRow, "FIXED PRICE", form.mode == "fixed", function()
			form.mode = "fixed"
			form.hours = 48
			render()
		end, 1, "ModeFixed")
		chip(modeRow, "AUCTION", form.mode == "auction", function()
			form.mode = "auction"
			form.hours = 24
			render()
		end, 2, "ModeAuction")
		for i, h in market.hours or { 12, 24, 48 } do
			chip(modeRow, tostring(h) .. "H", hours == h, function()
				form.hours = h
				render()
			end, 2 + i, "Hours" .. h)
		end
		-- the numbers
		local inputs = chipRow()
		local o = 0
		local function lab(text: string)
			o += 1
			new("TextLabel", { Name = "Label", Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = text, TextColor3 = C.sub, FontFace = F.uiMedium, TextSize = 12, LayoutOrder = o, ZIndex = Z, Parent = inputs })
		end
		lab(if form.mode ~= "auction" then "PRICE" elseif narrow then "FIRST BID" else "STARTING BID")
		o += 1
		local priceBox = box(inputs, tostring(price), "price", if narrow then 84 else 96, o, "SellPrice")
		local buyoutBox: TextBox? = nil
		if form.mode == "auction" then
			-- (on a phone both boxes stand on one line, each beside its own word)
			lab(if narrow then "BUYOUT" else "BUYOUT (optional)")
			o += 1
			buyoutBox = box(inputs, if form.buyout then tostring(form.buyout) else "", "none", if narrow then 84 else 96, o, "SellBuyout")
		end
		local function read()
			if qtyBox then
				local n = numberIn(qtyBox)
				if n and n ~= form.qty then
					form.qty = n
					form.price = nil
				end
			end
			form.price = numberIn(priceBox) or form.price
			if buyoutBox then
				form.buyout = numberIn(buyoutBox)
			end
		end
		priceBox.FocusLost:Connect(function()
			read()
			render()
		end)
		if qtyBox then
			qtyBox.FocusLost:Connect(function()
				read()
				render()
			end)
		end
		if buyoutBox then
			buyoutBox.FocusLost:Connect(function()
				read()
				render()
			end)
		end
		-- what it costs and what it brings, as a little receipt
		local worth = if isMat then (v.unit or 1) * qty else (v.suggest and v.suggest.worth or v.value or 1)
		local recent = if isMat then nil else (v.suggest and v.suggest.recent)
		local deposit = math.max(1, math.floor(worth * (market.deposit or 0.01) * (hours / 12) + 0.5))
		local fee = math.floor(price * (market.fee or 0.1) + 0.5)
		local receipt = new("Frame", { Name = "Receipt", BackgroundColor3 = C.panelLo, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = Z, Parent = body }, {
			Kit.corner(10),
			Kit.stroke(GOLD, 1, 0.6),
			Kit.padding(10, 12, 10, 12),
			new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local lines = {}
		if isMat then
			local s = if selling.kind == "crystals" then market.sellables.crystalSuggest else market.sellables.coreSuggest[selling.grade]
			table.insert(lines, string.format("Suggested: %s each (%s for %s)%s.", cash(unitSuggest), cash(suggested), num(qty), if s and s.recent then string.format(", from %d recent sale%s", s.sales or 0, if s.sales == 1 then "" else "s") else " (what an hour of play brings)"))
		elseif isWear then
			table.insert(lines, string.format("Suggested: %s (its worth, by its grade and rarity)%s.", cash(worth), if recent then string.format("; recent sales of this piece point to %s", cash(recent)) else ""))
		else
			table.insert(lines, string.format("Suggested: %s (its worth, enchants and all)%s.", cash(worth), if recent then string.format("; recent sales of this weapon point to %s", cash(recent)) else ""))
		end
		table.insert(lines, string.format('Deposit now: <font color="' .. Kit.tone.money .. '">%s</font>, given back when it sells (kept if it doesn\'t, or if you take it back).', cash(deposit)))
		if form.mode == "auction" then
			table.insert(lines, string.format("Sold at %s: the house keeps %s (%s), you get %s and your deposit back. A bid in the last minute adds a minute.", cash(price), cash(fee), pct(market.fee), cash(price - fee)))
		else
			table.insert(lines, string.format("When it sells: the house keeps %s (%s), you get %s and the deposit back.", cash(fee), pct(market.fee), cash(price - fee)))
		end
		for i, l in lines do
			label(receipt, "Note", l, 13, C.sub, F.uiMedium, i)
		end
		label(receipt, "YouGet", string.format('YOU GET <font color="' .. Kit.tone.money .. '">%s</font>', cash(price - fee)), 18, C.text, F.display, 10)
		local go = chipRow(36)
		button(go, "REVIEW AND LIST", GOLD, market.alive == true, function()
			read()
			local p = form.price or suggested
			if isMat then
				itemPayload.qty = form.qty or qty
			end
			local fee2 = math.floor(p * (market.fee or 0.1) + 0.5)
			confirm({
				title = "LIST IT?",
				item = shown,
				itemWord = "YOU PUT UP",
				pay = {
					word = "DEPOSIT NOW",
					amount = deposit,
					lines = {
						if form.mode == "auction" then string.format("An auction for %d hours, starting at %s%s.", hours, cash(p), if form.buyout then string.format(", buyout %s", cash(form.buyout)) else ", no buyout") else string.format("A fixed price of %s, for %d hours.", cash(p), hours),
						string.format("Sold at %s: the house keeps %s, you get %s and the deposit back. Unsold: it comes back to you.", cash(p), cash(fee2), cash(p - fee2)),
					},
				},
				lines = { if isWear and shown.equipped then "You wear it: it comes off, leaves your life now and is held by the house." else "It leaves your life now and is held by the house." },
				button = "LIST IT",
				onConfirm = function()
					act("mkSell", { item = itemPayload, mode = form.mode, price = p, buyout = if form.mode == "auction" then form.buyout else nil, hours = hours })
				end,
			})
		end, 1, "Review")
	end
	-- SELL NOW: the house buys it on the spot (half its worth), no listing and no wait
	local function quickSell(itemPayload: any, shown: any, price: number)
		confirm({
			title = "SELL NOW?",
			item = shown,
			itemWord = "YOU SELL",
			pay = { word = "THE HOUSE PAYS YOU NOW", amount = price, lines = { "No waiting, no fee. GET MORE brings more: people bid on it for a few minutes." } },
			lines = { if shown and shown.promise then promiseLine(shown) :: string elseif shown and shown.equipped then "You have it on: it comes off and is gone." else "It is gone once you sell it." },
			button = "SELL NOW",
			onConfirm = function()
				act("mkQuick", { item = itemPayload })
			end,
		})
	end
	-- a card's two ways to sell: SELL NOW (on the spot) and GET MORE (the city bids, or players buy)
	local function sellButtons(side: Instance, v: any, quick: number?, itemPayload: any, onList: () -> (), key: string)
		if quick and quick > 0 then
			button(side, "SELL NOW · " .. short(quick), C.sub, true, function()
				quickSell(itemPayload, v, quick)
			end, 2, "Quick" .. key)
		end
		button(side, "GET MORE", GOLD, true, onList, 3, "Sell" .. key)
	end
	local function renderSell()
		if not market.alive then
			Kit.empty(body, "Start a life to sell what it carries. What the house owes you waits for it.", nextOrder())
			return
		end
		local lim = market.limits or {}
		if selling then
			renderSellForm()
			return
		end
		note(if market.city then "SELL NOW: the house pays you on the spot. GET MORE: people bid on it, or players buy it." else string.format("SELL NOW: the house pays you on the spot. GET MORE: other players buy it. (%d of %d listings up.)", lim.listed or 0, lim.listings or 8))
		local s = market.sellables or { weapons = {} }
		local has = #(s.weapons or {}) > 0 or #(s.accessories or {}) > 0 or (s.crystals or 0) > 0
		for g = 1, 6 do
			has = has or (s.cores and s.cores[g] or 0) > 0
		end
		if not has then
			Kit.empty(body, "This is what you can sell, once you have it:", nextOrder(), { "See what's for sale", function()
				toTab("browse")
			end }, "sell")
			return
		end
		-- SELLS WELL TODAY: what you own and would never miss, the dearest first: who wants it, what it
		-- brings, one press
		local spare = {}
		local seen: { [string]: boolean } = {}
		for _, list in { s.weapons or {}, s.accessories or {} } do
			for _, v in list do
				if market.city and v.spare and v.town and not v.equipped and not v.promise and not seen[v.gear or ""] then
					seen[v.gear or ""] = true
					table.insert(spare, v)
				end
			end
		end
		table.sort(spare, function(x, y)
			if x.town.keep ~= y.town.keep then
				return x.town.keep > y.town.keep
			end
			return tostring(x.gear) < tostring(y.gear)
		end)
		if #spare > 0 then
			heading("SELLS WELL TODAY")
			local n = math.min(#spare, if narrow then 2 else 3)
			local row = new("Frame", { Name = "SellsWellRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), ZIndex = Z, Parent = body }, {
				new("UIListLayout", { FillDirection = if narrow then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			for i = 1, n do
				local v = spare[i]
				-- (one or two on a PC stay as wide as three: a card isn't a banner)
				Pieces.sells(row, v, {
					order = i,
					size = if narrow then UDim2.new(1, 0, 0, 0) else UDim2.new(1 / 3, -6, 0, 0),
					narrow = narrow,
					name = cardName(v),
					color = colorOf(v),
					item = previewItem(v),
					who = s.people and s.people[v.town.who or ""],
					price = if v.town.keep >= v.town.top then cash(v.town.top) else string.format("%s to %s", short(v.town.keep), cash(v.town.top)),
					onGo = function()
						pickToSell(if v.kind == "accessory" then "accessory" else "weapon", v)
					end,
				})
			end
		end
		heading("WEAPONS")
		if #(s.weapons or {}) == 0 then
			note("Weapons you could sell go here. Shops sell plain ones, Gates drop the rest.")
		end
		for _, v in s.weapons or {} do
			card(nextOrder(), v, function(side)
				local worth = v.suggest and v.suggest.worth or v.value
				new("TextLabel", { Name = "Worth", Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "≈ " .. short(worth), TextColor3 = C.sub, FontFace = F.uiBold, TextSize = 12, LayoutOrder = 1, ZIndex = Z, Parent = side })
				sellButtons(side, v, v.quick, { kind = "weapon", gear = v.gear }, function()
					pickToSell("weapon", v)
				end, "")
			end, promiseLine(v))
		end
		-- (builds) wearables: the wardrobe's, then what's worn (selling a worn one takes it off)
		heading("WEARABLES").Name = "WearHeading"
		local wears = s.accessories or {}
		if #wears == 0 then
			note("Pieces you could sell go here. Gates drop them, and the Jeweler sells a few each year.")
		end
		for i, v in wears do
			card(nextOrder(), v, function(side)
				local worth = v.suggest and v.suggest.worth or v.value
				new("TextLabel", { Name = "Worth", Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "≈ " .. short(worth), TextColor3 = C.sub, FontFace = F.uiBold, TextSize = 12, LayoutOrder = 1, ZIndex = Z, Parent = side })
				sellButtons(side, v, v.quick, { kind = "accessory", gear = v.gear }, function()
					pickToSell("accessory", v)
				end, "Wear" .. i)
			end, promiseLine(v))
		end
		heading("MATERIALS")
		local any = false
		if (s.crystals or 0) > 0 then
			any = true
			local v = { kind = "crystals", name = string.format("Mana Crystals (you have %s)", num(s.crystals)), qty = s.crystals, unit = s.crystalSuggest and s.crystalSuggest.worth or 2, rarity = "rare", effect = "Shards of the crystals monsters carry. The Forge takes them.", enchants = {} }
			card(nextOrder(), v, function(side)
				sellButtons(side, v, s.crystalsQuick, { kind = "crystals", qty = math.min(s.crystals, 9999) }, function()
					pickToSell("crystals", v)
				end, "Crystals")
			end)
		end
		for g = 1, 6 do
			local n = s.cores and s.cores[g] or 0
			if n > 0 then
				any = true
				local v = { kind = "cores", grade = LETTERS[g], coreGrade = g, name = string.format("%s-rank Monster Cores (you have %s)", LETTERS[g], num(n)), qty = n, unit = s.coreSuggest and s.coreSuggest[g] and s.coreSuggest[g].worth or 1, rarity = "epic", effect = "A Gate boss's core. The Forge takes them for weapons of this grade or lower.", enchants = {} }
				card(nextOrder(), v, function(side)
					sellButtons(side, v, s.coresQuick and s.coresQuick[g], { kind = "cores", grade = g, qty = math.min(n, 99) }, function()
						pickToSell("cores", v, g)
					end, "Cores" .. g)
				end)
			end
		end
		if not any then
			note("Crystals and cores go here. Every Gate has crystals, and its boss carries a core.")
		end
	end

	-- ── MY LISTINGS ──
	local function renderListings()
		if detail then
			renderDetail()
			return
		end
		local lim = market.limits or {}
		if #(market.myListings or {}) > 0 then
			note(string.format("%d of %d up for players%s. A deposit comes back with its sale.", lim.listed or 0, lim.listings or 8, if market.city then string.format(", %d of %d with the city", lim.selling or 0, lim.city or 3) else ""))
		end
		if #(market.myListings or {}) == 0 then
			Kit.empty(body, "What you have up for sale goes here.", nextOrder(), { "Sell something", function()
				toTab("sell")
			end }, "listings")
		end
		for _, v in market.myListings or {} do
			local status
			if v.status == "pending" then
				status = '<font color="' .. Kit.tone.sub .. '">BEING LISTED...</font>'
			elseif v.status == "ending" then
				status = '<font color="' .. Kit.tone.sub .. '">ENDED: SETTLING</font>'
			elseif v.mode == "auction" then
				status = if (v.bids or 0) > 0 then string.format('<font color="' .. Kit.tone.good .. '">%d BID%s</font> · high bid %s', v.bids, if v.bids == 1 then "" else "S", cash(v.price)) else "NO BIDS YET"
			else
				status = "FIXED PRICE"
			end
			if v.sale then
				status = if v.last then (if v.bids > 0 then "SOLD IN A MOMENT" else "NOBODY WANTS IT AT THAT PRICE") else string.format('<font color="#%s"><b>THE CITY IS BIDDING</b></font> · you get %s', hex(Theme.tint.teal), cash(v.gets))
			else
				status ..= string.format(" · deposit %s", cash(v.deposit))
			end
			local r = card(nextOrder(), v, function(side)
				priceBlock(side, v)
				if v.sale then
					button(side, "WATCH", GOLD, true, function()
						openDetail(v)
					end, 3, "Watch")
				elseif v.canCancel then
					button(side, "TAKE BACK", C.sub, true, function()
						askCancel(v)
					end, 2, "Cancel", "danger")
				end
			end, status)
			-- (somebody of the city wants it: who, how much, and one press)
			local words = r:FindFirstChild("Words")
			if v.ask and words then
				Pieces.ask(words, v.ask, {
					order = 8,
					z = Z,
					canSell = market.closed ~= true,
					onYes = function()
						act("mkAnswer", { id = v.id, yes = true })
					end,
					onNo = function()
						act("mkAnswer", { id = v.id, yes = false })
					end,
				})
			end
		end
		if #(market.locker or {}) > 0 or (market.wallet or 0) > 0 then
			heading("WAITING FOR YOU")
			if (market.wallet or 0) > 0 then
				note(string.format("%s waits for your next life.", cash(market.wallet)))
			end
			for _, v in market.locker or {} do
				card(nextOrder(), v, function(side)
					button(side, "CLAIM", C.good, market.alive == true, function()
						act("mkClaim", {})
					end, 2, "Claim")
				end, "Make room in your stash, or start a life, and it's yours.")
			end
		end
	end

	-- ── MY BIDS ──
	local function renderBids()
		local lim = market.limits or {}
		if #(market.myBids or {}) > 0 or (market.held or 0) > 0 then
			note(string.format("%d of %d bids out. Held from your money: %s (bids and deposits).", lim.bidding or 0, lim.bids or 20, cash(market.held)))
		end
		if #(market.myBids or {}) == 0 then
			Kit.empty(body, "Your bids go here. If someone beats you, the money comes straight back.", nextOrder(), { "See what's for sale", function()
				toTab("browse")
			end }, "bids")
		end
		for _, v in market.myBids or {} do
			local status
			if v.status == "pending" then
				status = '<font color="' .. Kit.tone.sub .. '">BEING PLACED...</font>'
			elseif v.status == "ending" then
				status = '<font color="' .. Kit.tone.sub .. '">ENDED: SETTLING</font>'
			elseif v.leading then
				status = string.format('<font color="' .. Kit.tone.good .. '">YOU LEAD</font> with %s', cash(v.myBid))
			elseif v.outbid then
				status = string.format('<font color="' .. Kit.tone.bad .. '">OUTBID</font> · your %s came back · high bid %s', cash(v.myBid), cash(v.price))
			else
				status = string.format('<font color="' .. Kit.tone.bad .. '">OUTBID</font> (your %s is on its way back) · high bid %s', cash(v.myBid), cash(v.price))
			end
			card(nextOrder(), v, function(side)
				priceBlock(side, v)
				if v.status == "live" and v.mode == "auction" and not v.leading then
					button(side, "RAISE", MANA, true, function()
						askBid(v)
					end, 2, "Raise")
				end
			end, status)
		end
	end

	-- ── HISTORY ──
	local function renderHistory()
		if #(market.history or {}) == 0 then
			Kit.empty(body, "What you buy, win and sell is kept here.", nextOrder(), { "See what's for sale", function()
				toTab("browse")
			end }, "trades")
		end
		for _, h in market.history or {} do
			local tag = WHY[h.why] or { string.upper(h.why or "?"), C.sub }
			local r = HunterUi.row(body, nextOrder(), tag[2])
			r.Name = "HistoryRow"
			new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, if h.item then 66 else 10), PaddingRight = UDim.new(0, 10), Parent = r })
			new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
			if h.item then
				-- (a small, still model of what it was about, in a folder so the list leaves it be)
				local fold = new("Folder", { Name = "Mark", Parent = r })
				ItemPreview.item(fold, previewItem(h.item), { size = UDim2.fromOffset(48, 48), position = UDim2.fromOffset(-58, 0), zIndex = Z, corner = 6, tag = false, spin = false, frame = true })
			end
			new("TextLabel", { Name = "Tag", Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, RichText = true, Text = string.format('<font color="#%s"><b>%s</b></font> · <font color="' .. Kit.tone.sub .. '">%s</font>', hex(tag[2]), tag[1], ago(h.ago)), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.sub, FontFace = F.display, TextSize = 12, LayoutOrder = 1, ZIndex = Z, Parent = r })
			new("TextLabel", { Name = "Text", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, TextWrapped = true, Text = h.text or "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.text, FontFace = F.uiMedium, TextSize = 13, LayoutOrder = 2, ZIndex = Z, Parent = r })
			if h.item and type(h.item.enchants) == "table" and #h.item.enchants > 0 then
				WeaponCard.chips(r, h.item.enchants, { order = 3, size = UDim2.new(1, 0, 0, 18) })
			end
			if h.item then
				WeaponCard.buffLine(r, buffOf(h.item), { order = 4, zIndex = Z })
			end
		end
	end

	-- what the page says now, in a line: a look that brings the same leaves the page alone
	local function pageSig(): string
		if not market then
			return ""
		end
		local out = { tab, view, tostring(showFilters), tostring(market.closed), tostring(market.alive), tostring(market.searchable) }
		local keys = {}
		for k in q do
			table.insert(keys, k)
		end
		table.sort(keys)
		for _, k in keys do
			table.insert(out, k .. "=" .. tostring(q[k]))
		end
		local function add(v: any)
			table.insert(out, rowSig(v) .. ":" .. tostring(v.price) .. ":" .. tostring(v.bids) .. ":" .. tostring(v.status) .. ":" .. tostring(v.myBid))
		end
		if tab == "browse" and detail then
			table.insert(out, tostring((market.money or 0) >= (detail.minBid or detail.price or 0)))
			local still = false
			for _, r in (market.browse and market.browse.rows) or {} do
				if r.id == detail.id then
					still = true
					add(r)
				end
			end
			if not still then
				add(detail)
			end
		elseif tab == "listings" and detail then
			table.insert(out, "page")
			for _, r in market.myListings or {} do
				if r.id == detail.id then
					add(r)
				end
			end
		elseif tab == "browse" then
			local b = market.browse or {}
			table.insert(out, tostring(b.total) .. "/" .. tostring(b.pages) .. "/" .. tostring(b.counts and b.counts.players))
			if b.tale then
				add(b.tale)
			end
			if b.pick then
				add(b.pick)
				table.insert(out, tostring((market.money or 0) >= (b.pick.minBid or b.pick.price or 0)))
			end
			for _, v in b.rows or {} do
				add(v)
			end
			for _, v in b.ending or {} do
				add(v)
			end
		elseif tab == "sell" then
			local s = market.sellables or {}
			table.insert(out, string.format("%d/%d/%d", #(s.weapons or {}), #(s.accessories or {}), s.crystals or 0))
			for _, n in s.cores or {} do
				table.insert(out, tostring(n))
			end
			table.insert(out, tostring(selling and (selling.gear or selling.kind)) .. "/" .. tostring(market.limits and market.limits.selling))
		elseif tab == "listings" then
			for _, v in market.myListings or {} do
				add(v)
			end
			table.insert(out, #(market.locker or {}) .. "/" .. tostring(market.wallet))
		elseif tab == "bids" then
			for _, v in market.myBids or {} do
				add(v)
			end
		else
			local h = market.history and market.history[1]
			table.insert(out, tostring(#(market.history or {})) .. "/" .. tostring(h and h.t))
		end
		return table.concat(out, "|")
	end
	local function headline()
		local where
		if market.closed and market.city then
			where = '<font color="' .. Kit.tone.warn .. '"><b>City sellers only</b></font>'
		elseif market.closed then
			where = '<font color="' .. Kit.tone.bad .. '"><b>Closed for a moment</b></font>'
		elseif market.worldwide then
			where = '<font color="' .. Kit.tone.good .. '"><b>Every server</b></font>'
		else
			where = '<font color="' .. Kit.tone.warn .. '"><b>This server only</b></font>'
		end
		-- (where it is, your money, who pays the fee; on a phone two lines of their own, so nothing breaks in
		-- the middle: your money is the second)
		local mine = string.format('You have <font color="' .. Kit.tone.money .. '"><b>%s</b></font>%s', cash(market.money), if (market.held or 0) > 0 then string.format(" (%s held)", (if narrow then short else cash)(market.held)) else "")
		local fee = pct(market.fee) .. " fee to sell"
		sub.Text = if narrow then where .. "  ·  " .. fee .. "\n" .. mine else where .. "  ·  " .. mine .. "  ·  " .. fee
		local lim = market.limits or {}
		local tabs = m.tabsBar
		pcall(function()
			-- (somebody wants one of them: the tab says so)
			(tabs:FindFirstChild("Tab_listings") :: TextButton).Text = string.format("MY LISTINGS (%d)", (lim.listed or 0) + (lim.selling or 0)) .. (if (market.asks or 0) > 0 then string.format(" · %d OFFER%s", market.asks, if market.asks == 1 then "" else "S") else "");
			(tabs:FindFirstChild("Tab_bids") :: TextButton).Text = string.format("MY BIDS (%d)", lim.bidding or 0)
		end)
	end
	kept.same = function(): boolean
		if not market or kept.sig ~= pageSig() then
			return false
		end
		headline()
		return true
	end

	render = function()
		for _, c in body:GetChildren() do
			local stays = c == kept.grid
			for _, p in kept.parts or {} do
				stays = stays or c == p.f
			end
			if stays then
				(c :: any).Visible = false
			elseif not (c:IsA("UIListLayout") or c:IsA("UIPadding")) then
				c:Destroy()
			end
		end
		timers = {}
		orderN = 0
		kept.sig = pageSig()
		if not market then
			if asked then
				Kit.again(body, "The Auction House didn't answer.", nextOrder(), function()
					asked = false
					render()
					if refreshHook then
						refreshHook()
					end
				end)
			else
				note("Opening the Auction House...")
			end
			return
		end
		headline()
		if market.closed and not market.city then
			Kit.again(body, "The Auction House is closed for a moment. Everything of yours in it is safe.", nextOrder(), function()
				local payload = table.clone(q)
				act("mkOpen", payload, true)
			end)
			return
		end
		if tab == "browse" then
			if detail then
				renderDetail()
			else
				renderBrowse()
			end
		elseif tab == "sell" then
			renderSell()
		elseif tab == "listings" then
			renderListings()
		elseif tab == "bids" then
			renderBids()
		else
			renderHistory()
		end
	end

	local function goTab(id: string)
		tab = id
		detail = nil
		closeConfirm()
		render()
	end
	m.tab("browse", "BROWSE", function()
		goTab("browse")
	end)
	m.tab("sell", "SELL", function()
		goTab("sell")
	end)
	m.tab("listings", "MY LISTINGS", function()
		goTab("listings")
	end)
	m.tab("bids", "MY BIDS", function()
		goTab("bids")
	end)
	m.tab("history", "HISTORY", function()
		goTab("history")
	end)
	m.tab("refresh", "REFRESH", function()
		m.setTab(tab)
		local payload = table.clone(q)
		act("mkOpen", payload, true)
	end)
	m.setTab("browse")
	render()
	toTab = function(id: string)
		m.setTab(id)
		goTab(id)
	end
	-- the timers count down between fetches; a fetch now and then keeps the list fresh
	task.spawn(function()
		local ticks, idle = 0, 0
		while open == frame and frame.Parent and idle < 3 do
			local t0 = os.clock()
			task.wait(1)
			-- (a test's task.wait that doesn't wait would spin this forever)
			idle = if os.clock() - t0 < 0.25 then idle + 1 else 0
			ticks += 1
			for _, t in timers do
				if t.label.Parent then
					local l = t.left - (os.clock() - t.at)
					t.label.Text = string.format(t.fmt, left(l))
				end
			end
			if ticks % 30 == 0 and confirmFrame == nil and open == frame and frame:FindFirstChild("Bought") == nil then
				search()
			end
		end
	end)
	task.spawn(function()
		local payload = table.clone(q)
		payload.catalog = true
		act("mkOpen", payload, true)
	end)
	-- (for the screen rig and the tests: drive it like a player)
	local function rowAt(index: number?, want: ((any) -> boolean)?): any?
		local rows = market and market.browse and market.browse.rows or {}
		if index then
			return rows[index]
		end
		-- (no index: the first that fits, a weapon with enchants before a plain one)
		local plain = nil
		for _, v in rows do
			if want == nil or want(v) then
				if v.kind == "weapon" and type(v.enchants) == "table" and #v.enchants > 0 then
					return v
				end
				plain = plain or v
			end
		end
		return plain
	end
	return {
		tab = function(id: string)
			m.setTab(id)
			goTab(id)
		end,
		bid = function(index: number?)
			local v = rowAt(index, function(r)
				return r.mode == "auction" and not r.mine
			end)
			if v then
				askBid(v)
			end
		end,
		buy = function(index: number?)
			local money = market and market.money or 0
			local v = rowAt(index, function(r)
				return r.buyout ~= nil and not r.mine and r.buyout <= money
			end) or rowAt(index, function(r)
				return r.buyout ~= nil and not r.mine
			end)
			if v then
				askBuy(v)
			end
		end,
		-- (kind: "weapon" (the default), "accessory", or one item's gear id)
		detail = function(index: number?, kind: string?)
			local v = rowAt(index, function(r)
				return (r.kind == (kind or "weapon") or (kind ~= nil and r.gear == kind)) and not r.mine
			end)
			if v then
				tab = "browse"
				m.setTab("browse")
				openDetail(v)
			end
		end,
		bought = function(index: number?, words: string?, kind: string?)
			local v = rowAt(index, function(r)
				return r.kind == (kind or "weapon") or (kind ~= nil and r.gear == kind)
			end)
			if v then
				showBought(v, words)
			end
		end,
		view = function(mode: string)
			view = mode
			render()
		end,
		-- (OFFER LESS on the first that can be talked about; answer: press one of the three offers)
		offer = function(index: number?)
			local v = rowAt(index, function(r)
				return r.haggle ~= nil and r.haggle.can == true and r.price > 20 and r.price <= (market and market.money or 0)
			end)
			if v then
				tab = "browse"
				m.setTab("browse")
				openDetail(v)
				askLess(v)
			end
			return v
		end,
		market = function(): any
			return market
		end,
		-- (a fresh look at the server, as a push brings one)
		fresh = function()
			(refreshHook :: () -> ())()
		end,
		-- (one listing's page, by its id)
		show = function(id: string)
			(refreshHook :: () -> ())()
			for _, r in market.myListings or {} do
				if r.id == id then
					tab = "listings"
					m.setTab("listings")
					openDetail(r)
					return
				end
			end
			for _, list in { market.browse.rows, market.browse.ending or {}, market.myBids or {} } do
				for _, r in list do
					if r.id == id then
						tab = "browse"
						m.setTab("browse")
						openDetail(r)
						return
					end
				end
			end
		end,
		-- (the moment something is sold: the newest sale in the history)
		sold = function()
			for _, h in (market and market.history) or {} do
				if h.why == "sold" then
					showSold(h)
					return
				end
			end
		end,
		-- (mode: "city" (the default), "fixed" or "auction"; kind: "weapon" (the default), "accessory", or
		-- a wearable's gear id; index 0: just the list)
		sell = function(index: number?, mode: string?, kind: string?)
			tab = "sell"
			detail = nil
			m.setTab("sell")
			local s = market and market.sellables
			local list = if kind == nil or kind == "weapon" then (s and s.weapons) else (s and s.accessories)
			local v = list and list[index or 1]
			if kind and kind ~= "weapon" and kind ~= "accessory" then
				v = nil
				for _, a in list or {} do
					if a.gear == kind then
						v = a
						break
					end
				end
				kind = "accessory"
			end
			if index == 0 then
				-- (the list, nothing picked)
				selling = nil
				render()
				return
			end
			if v then
				pickToSell(kind or "weapon", v)
				if mode == "city" then
					form.way = "city"
					render()
				elseif mode then
					form.way = "players"
					form.mode = mode
					form.hours = if mode == "auction" then 24 else 48
					render()
				end
			end
		end,
		filter = function(key: string, value: any)
			setQ(key, value)
		end,
	}
end

return AuctionUI
