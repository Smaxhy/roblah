--!strict
--[[
	THE BAG: how much a life keeps that it isn't carrying (the stash of weapons and gear, the
	wardrobe of wearables), and the bigger bags that make room for more. The same numbers on the
	client and the server (the Gear page, Sim, the Auction House, Gate drops).

		Bag.cap(life)        the stash's room: BASE + STEP a level + the home's storage
		Bag.wearCap(life)    the wardrobe's room: WEAR_BASE + WEAR_STEP a level + the home's storage
		Bag.level(life)      0 .. #COST (life.bagLv)
		Bag.nextCost(life)   what the next bag costs (the pack's money), or nil at the top
		Bag.upgrade(life)    pays for the next bag: true, or false and why
		Bag.view(life)       what the Gear page shows

	A home's storage is life.home.room (Engine/Market moveIn copies the home's `storage`).
]]

local Bag = {}

Bag.BASE = 40
Bag.STEP = 10
Bag.WEAR_BASE = 60
Bag.WEAR_STEP = 10
-- the price of each next bag (million won), cheap to start and dear at the top
Bag.COST = { 5, 25, 120, 500, 2000, 8000 }
Bag.NAMES = { "Small Bag", "Hip Pack", "Field Pack", "Hunter's Pack", "Expedition Pack", "Guild Locker", "Private Vault" }

function Bag.level(life: any): number
	local lv = tonumber(life and life.bagLv) or 0
	return math.clamp(math.floor(lv), 0, #Bag.COST)
end

local function homeRoom(life: any): number
	local h = life and life.home
	-- (a warehouse, an island: Games/BitLeveling/Assets keeps life.estate.bag up to date)
	local e = life and life.estate
	local own = if type(e) == "table" then math.max(0, math.floor(tonumber(e.bag) or 0)) else 0
	return (if type(h) == "table" then math.max(0, math.floor(tonumber(h.room) or 0)) else 0) + own
end

function Bag.cap(life: any): number
	return Bag.BASE + Bag.STEP * Bag.level(life) + homeRoom(life)
end

function Bag.wearCap(life: any): number
	return Bag.WEAR_BASE + Bag.WEAR_STEP * Bag.level(life) + homeRoom(life)
end

function Bag.name(life: any): string
	return Bag.NAMES[Bag.level(life) + 1] or Bag.NAMES[1]
end

function Bag.nextCost(life: any): number?
	return Bag.COST[Bag.level(life) + 1]
end

-- stash room left (0 when full)
function Bag.room(life: any): number
	return math.max(0, Bag.cap(life) - #(life and life.stash or {}))
end

function Bag.upgrade(life: any): (boolean, string?)
	local cost = Bag.nextCost(life)
	if not cost then
		return false, "Your bag is as big as it gets."
	end
	if (tonumber(life.money) or 0) < cost then
		return false, "Not enough money."
	end
	life.money -= cost
	life.bagLv = Bag.level(life) + 1
	return true, nil
end

function Bag.view(life: any): any
	local lv = Bag.level(life)
	local cost = Bag.nextCost(life)
	return {
		level = lv,
		name = Bag.name(life),
		used = #(life and life.stash or {}),
		cap = Bag.cap(life),
		wearCap = Bag.wearCap(life),
		home = homeRoom(life),
		nextCost = cost,
		nextName = if cost then Bag.NAMES[lv + 2] else nil,
		nextCap = if cost then Bag.cap(life) + Bag.STEP else nil,
	}
end

return Bag
