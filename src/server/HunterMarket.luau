--[[
	THE HUNTERS' MARKET (BitLeveling) is now THE AUCTION HOUSE: weapons and materials bought and
	sold on every server, by fixed price or by auction (server/AuctionHouse: the rules, the
	stores and how a sale stays whole through a crash; client/UI/AuctionUI: the screen).

	This module keeps the market's old entry point: the server installs it (HunterMarket.install)
	and it installs the Auction House, with the market's handlers (mkOpen, mkSell, mkCancel,
	mkBuy) and the new ones (mkBid, mkSearch, mkClaim). A per-server listing's escrow from the
	old market (data.marketEscrow) comes home on the player's next join; data.marketWallet is
	still where a sale's money waits for a life.

		HunterMarket.install(S)           -> the Auction House (S.AuctionHouse)
		HunterMarket.value(W, base, stars, shiny, gearId)   what a weapon is worth, about
]]

local HunterMarket = {}

function HunterMarket.install(S)
	local AuctionHouse = require(script.Parent:WaitForChild("AuctionHouse"))
	return AuctionHouse.install(S)
end

-- what a weapon is worth, about (the house's suggested price: Hunter/Forge worth, enchants and all)
function HunterMarket.value(W: any, base: string, stars: number, shiny: boolean?, gearId: string?): number
	local Forge = W and W.Forge
	if Forge and Forge.worth then
		return Forge.worth(gearId or W.gearId(base, stars, shiny))
	end
	local p = W.power(base, stars, shiny)
	return math.max(1, math.floor(p ^ 1.7 * 3 + 0.5))
end

return HunterMarket
