--[[
	THE HUNTERS' MARKET SCREEN is now the AUCTION HOUSE (client/UI/AuctionUI): weapons and
	materials on every server, by fixed price or auction. This module keeps the market's name, so
	every way in that knew it (the MARKET button, the menu, the walked city's dock) opens the
	Auction House.
		MarketUI.open(gui, call, toast?)   MarketUI.close()   MarketUI.isOpen()   MarketUI.refresh()
]]

return require(script.Parent:WaitForChild("AuctionUI"))
