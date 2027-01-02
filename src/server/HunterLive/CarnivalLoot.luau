--[[
	WHAT A CREATURE OF THE NIGHT CARNIVAL DROPS (Hunter/CarnivalItems DROPS): the thing it carried, now and then,
	to the Hunter who finished it. The chance is the creature's own: nobody's level, rank or luck moves it but the
	difficulty's own loot. Decided here, never by a client.

		CarnivalLoot.install(WL) -> { kill = fn(m, life), give = fn(life, item) -> its line? }
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local CarnivalLoot = {}

function CarnivalLoot.install(WL: any): any
	local S, sim = WL.S, WL.sim
	local Hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Items = (require(Hunter:WaitForChild("SkyItems")) :: any).beside(require(Hunter:WaitForChild("CarnivalItems"))) -- (the Shattered Sky's too)
	local Weapons = require(Hunter:WaitForChild("Weapons")) :: any
	local rng = Random.new()
	local L: any = { Items = Items }
	L.roll = function(): number
		return rng:NextNumber()
	end

	-- a weapon's stars and shine, by the odds every weapon has
	local function idOf(item: string): string
		if not Weapons.byId[item] then
			return item
		end
		local odds = Weapons.ODDS.stars
		local x = L.roll() * (odds[1] + odds[2] + odds[3])
		return Weapons.gearId(item, if x < odds[1] then 1 elseif x < odds[1] + odds[2] then 2 else 3, L.roll() < Weapons.ODDS.shiny)
	end
	function L.give(life: any, item: string): string?
		local extra = {}
		local id = idOf(item)
		if sim:giveGear(life, id, extra) == false and extra[1] == nil then
			local def = sim.pack.gear[id]
			return def and string.format("%s fell here, but your bag has no room for it.", def.name) or nil
		end
		return extra[1] and extra[1].text
	end
	function L.kill(m: any, life: any)
		if not m or m.summoned or type(life) ~= "table" or not life.alive or not Items.DROPS[m.kind] then
			return
		end
		local item = nil
		for _ = 1, sim:lootRolls(life, L.roll) do
			item = item or Items.roll(m.kind, L.roll, m.elite == true)
		end
		if not item then
			return
		end
		local line = L.give(life, item)
		for _, player in Players:GetPlayers() do
			local session = S.sessions and S.sessions[player]
			if session and WL.lifeOf(session) == life then
				if line then
					S.pushTo(player, { toast = line })
				end
				break
			end
		end
	end
	return L
end

return CarnivalLoot
