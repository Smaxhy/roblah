--[[
	A GUILD'S PEOPLE ON THEIR OWN STREETS (BitLeveling, server): two or three of the people from its page
	walk near its hall's door while somebody is about.

		local street = GuildStreet.new({ S, Npcs, Map, walking })
		street.step(now)            once a second (GateAccess's step)
		street.here[guild id]       { c }: who is out (Npcs.civilians' own records)

	They are street people like the others: of the same 120 at most (when the street is full, somebody
	walking where nobody looks makes room, and comes back after), moved by Npcs.stepCivilians, left
	undrawn far off by client/Graphics. Called to a Gate or a war, they leave the street for it.
]]

local Guilds = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Guilds")) :: any
local Folk = require(script.Parent:WaitForChild("GuildFolk")) :: any

local GuildStreet = {}
GuildStreet.NEAR = 260 -- studs from the door: somebody this near, and they are about
GuildStreet.FAR = 420 -- nobody this near, and they go in
GuildStreet.REACH = 90 -- how far from the door they walk
GuildStreet.UNSEEN = 300 -- a citizen this far from everybody can make room

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function GuildStreet.new(L: any): any
	local Npcs = L.Npcs
	local self = { here = {} :: { [string]: { any } } }
	local lent = 0 -- (citizens who made room)

	local function players(): { Vector3 }
		local out = {}
		for player, w in L.walking do
			local root = not w.dungeon and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and not player.Character:GetAttribute("AtHome") then
				table.insert(out, root.CFrame.Position)
			end
		end
		return out
	end
	local function gap(at: Vector3, people: { Vector3 }): number
		local best = math.huge
		for _, p in people do
			best = math.min(best, flat(p, at))
		end
		return best
	end
	local function room(people: { Vector3 }): boolean
		if #Npcs.civilians < Npcs.MAX_CIVILIANS then
			return true
		end
		for _, c in Npcs.civilians do
			local root = c.model.PrimaryPart
			if root and not c.near and not c.evac and c.state == "walk" and gap(root.CFrame.Position, people) > GuildStreet.UNSEEN then
				Npcs.dismiss(c)
				lent += 1
				return true
			end
		end
		return false
	end
	local function drop(id: string, c: any)
		local i = table.find(self.here[id], c)
		if i then
			table.remove(self.here[id], i)
		end
		if c.model.Parent then
			Npcs.dismiss(c)
		elseif table.find(Npcs.civilians, c) then
			table.remove(Npcs.civilians, table.find(Npcs.civilians, c))
		end
	end

	-- (how many a guild has about: a small one two, the others three)
	function self.want(def: any): number
		return if def.tier == "small" then 2 else 3
	end
	function self.step(_now: number)
		local spots = L.S.guildDoors and L.S.guildDoors.spots
		if not spots then
			return
		end
		local people = players()
		local came = false
		for id, at in spots do
			local def = Guilds.byId[id]
			local list = self.here[id] or {}
			self.here[id] = list
			-- (one who was called away is not of the street any more: Folk.sign)
			for i = #list, 1, -1 do
				if list[i].called or not list[i].model.Parent then
					drop(id, list[i])
				end
			end
			local away = gap(at, people)
			if away > GuildStreet.FAR then
				for i = #list, 1, -1 do
					local root = list[i].model.PrimaryPart
					if not root or gap(root.CFrame.Position, people) > GuildStreet.UNSEEN then
						drop(id, list[i])
					end
				end
			elseif away < GuildStreet.NEAR and not came and #list < self.want(def) and Npcs.spotClear(at, 8) then
				-- (one a second, out of their own door; never the master, never somebody who is out already)
				for k, m in Guilds.people.members(def) do
					if m.part ~= "master" and k % 2 == 0 and not Folk.busy(m.key) and not Folk.strolls(m.key) and room(people) then
						local who = Folk.who(def, m)
						local c = Npcs.resident(who.look, at, m.name, at, GuildStreet.REACH)
						if c then
							came = true
							Folk.sign({ model = c.model }, who, { rank = false, street = function()
								c.called = true
							end })
							table.insert(list, c)
						end
						break
					end
				end
			end
		end
		-- (the citizens who made room are back once there is some)
		if lent > 0 and not came and #Npcs.civilians < Npcs.MAX_CIVILIANS and L.Map.waypoints and #people > 0 then
			local out = 0
			for _, list in self.here do
				out += #list
			end
			if out == 0 then
				lent -= 1
				Npcs.spawnCivilians(1, L.Map.waypoints)
			end
		end
	end
	return self
end

return GuildStreet
