--[[
	WHAT ONLY THE SERVER READS STAYS WITH THE SERVER. Everything in ReplicatedStorage is sent to a
	player before their game starts. The cards, the cities' lives and the rules that play a life are
	only ever read here, yet they went to everybody.

		ServerKeep.split(shared) -> what goes into ReplicatedStorage (src/Install.server, at the start)

	TWO TREES. `shared` whole goes into ServerStorage, and the server reads that one:
	_G.LifeSimTree. Players get a copy of it with less in it. So for the server no path ever changes, and
	each of its modules is there once. All server code therefore opens a shared module this way:
		(_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")...
	A bare ReplicatedStorage.LifeSim on the server would be a SECOND copy of a module, with values of its
	own: only the remotes are looked for there. (tests/start_size_check looks for both mistakes.)

	A module a screen needs and that isn't named in KEEP isn't there for it. The same test reads every
	name the client and what's kept ask for. Another game than BitLeveling (Config.pack) is sent whole.
]]
local ServerKeep = {}
ServerKeep.PACK = "BitLeveling"
-- OFF since Jan 2: with the two trees the owner's server never answered the first request ("Finding your save",
-- 24 s, then TRY AGAIN), and the same code without them did before. The reason isn't known: it takes the SERVER's log of
-- such a start. Until then everybody is sent the whole tree. Don't turn it on without a try in a real Roblox server.
ServerKeep.ON = false

local function set(names: string): { [string]: boolean }
	local out = {}
	for name in string.gmatch(names, "%S+") do
		out[name] = true
	end
	return out
end

-- folders and modules no client opens
ServerKeep.GONE = { "City", "Content", "Base", "Pack" }
-- of these, only what's named goes to the players
ServerKeep.KEEP = {
	{
		at = { "Engine" },
		names = set("Money Avatar Arms Creatures CreatureDetail Creatures17 Hands FightTurns Rng Bag HunterWorld Body Conditions Clash Util"),
	},
	{
		at = { "Games", "BitLeveling" },
		names = set([[
			DungeonTypes DungeonPlaces Bosses Bosses_Trials Bosses_World Bosses_Carnival Bosses_Measure Bosses_System
			BossScenes BossEntrances
			Guilds GuildList GuildPeople GuildRecord GuildWars GuildTalk
			Roster Roster2 RosterNew_A RosterNew_B RosterNew_C Interactions CarnivalPeople SkyStoryPeople
			Assets Crafting Homes Property Countries ChildhoodPlays EndSlide
			IslandStory KettlehornStory IslandArcs KettlehornArc LavaRules]]),
	},
} :: { { at: { string }, names: { [string]: boolean } } }

-- takes out of `copy` what only the server reads; an error if anything that must go along isn't there
function ServerKeep.prune(copy: Instance)
	for _, name in ServerKeep.GONE do
		local x = copy:FindFirstChild(name)
		if x then
			x:Destroy()
		end
	end
	for _, rule in ServerKeep.KEEP do
		local at: Instance = copy
		for _, name in rule.at do
			at = at:FindFirstChild(name) or error("no " .. name, 0)
		end
		for name in rule.names do
			if not at:FindFirstChild(name) then
				error("no " .. name .. " in " .. at.Name, 0)
			end
		end
		for _, x in at:GetChildren() do
			if not rule.names[x.Name] then
				x:Destroy()
			end
		end
	end
	for _, x in (copy:FindFirstChild("Games") or error("no Games", 0)):GetChildren() do
		if x.Name ~= ServerKeep.PACK then
			x:Destroy()
		end
	end
end

function ServerKeep.split(shared: Instance): Instance
	local config = (require :: any)(shared:FindFirstChild("Config"))
	if not ServerKeep.ON or config.pack ~= ServerKeep.PACK then
		return shared
	end
	local copy = shared:Clone()
	ServerKeep.prune(copy)
	-- (a way to ask is one thing, not two: the copy's has nobody answering)
	local hunter, theirs = shared:FindFirstChild("Hunter"), copy:FindFirstChild("Hunter")
	local asked = hunter and hunter:FindFirstChild("ModelParts")
	if asked and theirs then
		local double = theirs:FindFirstChild("ModelParts")
		if double then
			double:Destroy()
		end
		asked.Parent = theirs
	end
	shared.Parent = game:GetService("ServerStorage")
	_G.LifeSimTree = shared
	return copy
end

return ServerKeep
