--[[
	Engine entry point.
		local Engine = require(ReplicatedStorage.LifeSim.Engine)
		local sim = Engine.new(require(ReplicatedStorage.LifeSim.Pack))
]]

local Sim = require(script.Sim)

return {
	new = Sim.new,
	Sim = Sim,
	Clash = require(script.Clash),
	Rng = require(script.Rng),
	Util = require(script.Util),
	Conditions = require(script.Conditions),
	Validate = require(script.Validate),
	-- a card you play instead of read, and the rules of what you do with your hands
	Scenes = require(script.Scenes),
	Hands = require(script.Hands),
	Avatar = require(script.Avatar),
	Expedition = require(script.Expedition),
	Effects = require(script.Effects),
	Battle = require(script.Battle),
	Pvp = require(script.Pvp),
	Training = require(script.Training),
	HunterWorld = require(script.HunterWorld),
	-- (BitLeveling) being carried through a Gate above your rank: the one set of fair rules
	Carry = require(script.Carry),
	-- money in words, the same everywhere: "12 million won", "1.25 billion won"
	Money = require(script.Money),
	-- how much a life keeps that it isn't carrying, and the bigger bags
	Bag = require(script.Bag),
}
