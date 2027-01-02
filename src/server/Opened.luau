--[[
	OPENED (server): every chest, weapon box, crate, prize and gift says what was in it the same way: one
	pop-up (client/UI/ChestPop), sent in the moment it's opened. What it names is counted, not told: what the
	life has after, less what it had before (shared/Hunter/Opened).

		local had = S.opened.have(life)            before anything is given
		... give it ...
		S.opened.tell(player, life, had, { title, what?, rank?, report?, shards?, potions?, chest?, case? })
		    report: the sim's report of it (what was sold on the spot is in there: entry.soldId)
		S.opened.gift(title, list) -> card         a gift that isn't in the life: list = { { name, n } }; it goes
		                                           on the answer as `opened`
	Used by: HunterLive/Dungeon.openChest (hall chests, the boss's hoard, the Hollow Cache and the other rare
	ones), HunterLive/init (weapon boxes, a find in a crystal, the test chest), Dungeon's recordings,
	IslandOps (hidden chests, what an island gave), WorkKit.topLoot (first pick after the Big Hunt and the
	city's defence), RogueHunt, StreetWar, NightCrossing, OffDuty, Codes, Opening (the day's three goals), Admin.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Out = {}
function Out.install(S: any)
	local Shared = (_G.LifeSimTree or (ReplicatedStorage :: any):WaitForChild("LifeSim"))
	local Opened = require(Shared.Hunter.Opened) :: any
	pcall(function()
		local Craft = require(Shared.Games.BitLeveling.Crafting) :: any
		for id, def in Craft.PARTS do
			Opened.PARTS[id] = def.name
		end
		for id, def in Craft.SCROLLS do
			Opened.PARTS["scroll:" .. id] = def.name
		end
	end)
	local O = { have = Opened.have }
	function O.card(life: any, had: any, o: any): any
		local sold = {}
		for _, e in (o.report and o.report.entries) or {} do
			if type(e.soldId) == "string" then
				table.insert(sold, e.soldId)
			end
		end
		local card = Opened.card(S.sim, life, had, { title = o.title, what = o.what, rank = o.rank, shards = o.shards, potions = o.potions, sold = sold, more = o.more })
		card.at = os.clock()
		card.chest = o.chest -- (the chest that stands there: client/ChestShow opens it first)
		card.case = o.case -- (or the weapon box that lay there: HunterLive/ChestStand.card)
		return card
	end
	function O.tell(player: any, life: any, had: any, o: any): any
		-- (never nothing: if the counting breaks, what is known is still said)
		local ok, card = pcall(O.card, life, had, o)
		if not ok then
			warn("[Opened] " .. tostring(card))
			card = { title = tostring(o.title or "CHEST OPENED"), what = "chest", rank = 1, money = 0, crystals = 0, shards = 0, potions = 0, n = 1, list = { { kind = "thing", name = "It's in your bag", n = 1 } } }
		end
		S.pushTo(player, { opened = card })
		return card
	end
	function O.gift(title: string, list: { any }): any
		local out = {}
		for _, it in list do
			table.insert(out, { kind = "thing", name = tostring(it.name), n = math.max(1, math.floor(tonumber(it.n) or 1)), icon = it.icon })
		end
		return { title = title, what = "gift", rank = 1, money = 0, crystals = 0, shards = 0, potions = 0, n = 1, list = out, at = os.clock() }
	end
	S.opened = O
end
return Out
