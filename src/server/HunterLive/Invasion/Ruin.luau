--[[
	WHAT FALLS DOWN, AND COMES BACK (the Monarch Invasion, server). A building near the fight is taken out of
	the city, whole and unharmed, and a ruin of it stands in its place (Hunter/Invasion/RuinKit); holes and
	cracks open in the street. All of it is on one list of our own, so the end puts everything back at once.
	Never a building with a door you use (a shop's counter, a station), never one with somebody in or on it.

		R.near(at, reach) -> { b }        the buildings that may fall, the nearest first
		R.fell(ev, at, n)                 up to n of them fall
		R.one(ev, b, at, after?)          this one falls     R.can(b) it may     R.room() how many more may     R.empty(b) nobody in it
		R.crater(ev, at, r)               a hole in the street
		R.heal()                          every screen: they are about to be whole again
		R.restore() -> number             everything back, at once
		R.standing() -> number            how many are down right now

	How it looks as it falls is drawn on each screen (client/Invasion/RuinView), from
	{ monarch = { ruin = {...} } }: the tower leans and sinks into its own dust, and when the dust is
	thickest the server has put the ruin where it stood.
]]
local Players = game:GetService("Players")

local Ruin = {}
Ruin.SINKS = 1.25 -- from the word to the moment the ruin stands there (the screens draw the fall)

function Ruin.install(I: any): any
	local L, Kit, Config, rng = I.L, I.Kit, I.cfg, I.rng
	local Map = L.Map
	local RuinKit = require(I.shared:WaitForChild("RuinKit")) :: any
	local R: any = { down = {}, craters = {} }

	-- is anybody in it, on it, or so close to its walls that it would come back round them?
	local function folkIn(b: any, edge: number): { any }
		local out = {}
		for _, player in Players:GetPlayers() do
			local ch = player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root then
				local d = root.Position - b.center
				if math.abs(d.X) < b.w / 2 + edge and math.abs(d.Z) < b.d / 2 + edge and d.Y < b.h + 30 and d.Y > -12 then
					table.insert(out, { player = player, root = root, character = ch })
				end
			end
		end
		return out
	end

	function R.can(b: any): boolean
		return b.repairable and b.model.Parent ~= nil and not b.repairing and not b.model:FindFirstChildWhichIsA("ProximityPrompt", true)
	end
	function R.empty(b: any): boolean
		return #folkIn(b, 4) == 0
	end
	function R.room(): number
		return Config.ruins.most - #R.down - (R.falling or 0)
	end
	function R.near(at: Vector3, reach: number): { any }
		local list = {}
		for _, b in Map.buildings do
			if b.repairable and b.model.Parent and not b.repairing then
				local far = Kit.flat(b.center, at)
				if far <= reach and far > math.max(b.w, b.d) / 2 + 12 and R.can(b) then
					table.insert(list, { b = b, far = far })
				end
			end
		end
		table.sort(list, function(x, y)
			return x.far < y.far
		end)
		local out = {}
		for _, e in list do
			table.insert(out, e.b)
		end
		return out
	end

	local function swap(ev: any, b: any, from: Vector3)
		-- (whoever ran in while it leaned keeps it standing)
		if b.repairing ~= ev or #folkIn(b, 3) > 0 then
			b.repairing = nil
			return
		end
		local mass = b.model:FindFirstChild("Mass")
		local ruin = RuinKit.building({
			at = b.center, w = b.w, d = b.d, h = b.h, color = if mass then mass.Color else Color3.fromRGB(140, 140, 146), -- art: plain stone
			brick = mass ~= nil and mass.Material == Enum.Material.Brick, glass = mass ~= nil and mass.Material == Enum.Material.Glass,
			from = from, rng = rng, most = Config.ruins.pieces,
		})
		for name, v in { W = b.w, D = b.d, H = b.h, X = b.center.X, Y = b.center.Y, Z = b.center.Z } do
			ruin:SetAttribute(name, v)
		end
		I.Smash.fell(b)
		ruin.Parent = ev.folder
		local parent = b.model.Parent
		local hung = Map.hangersOf(b)
		local row = { b = b, parent = parent, hung = hung, ruin = ruin, far = b.far }
		for _, c in hung do
			c.Parent = nil
		end
		b.model.Parent = nil
		if b.far then
			row.farT = b.far.Transparency
			b.far.Transparency = 1
		end
		table.insert(R.down, row)
	end

	function R.one(ev: any, b: any, at: Vector3, after: number?): boolean
		if R.room() <= 0 or not R.can(b) or not R.empty(b) then
			return false
		end
		b.repairing = ev
		R.falling = (R.falling or 0) + 1
		local wait = Ruin.SINKS + (after or 0)
		local mass = b.model:FindFirstChild("Mass")
		local c = if mass then mass.Color else Color3.new(0.5, 0.5, 0.5)
		I.tell({ ruin = { model = b.model, far = b.far, hung = Map.hangersOf(b), brick = mass ~= nil and mass.Material == Enum.Material.Brick, at = Kit.v3t(b.center), w = b.w, d = b.d, h = b.h, color = { c.R, c.G, c.B }, from = Kit.v3t(at), t0 = I.serverNow() + wait - Ruin.SINKS, falls = I.serverNow() + wait } })
		-- (the people at its door run)
		for _, c2 in L.Npcs.civilians do
			local r = c2.model.PrimaryPart
			if r and c2.state ~= "down" and c2.state ~= "shelter" and Kit.flat(r.Position, b.center) < math.max(b.w, b.d) / 2 + 14 then
				pcall(L.Npcs.react, r.Position, 8, Map.shelters, Map.waypoints)
			end
		end
		task.delay(wait, function()
			R.falling -= 1
			if I.ev == ev and ev.state == "running" then
				local ok, err = pcall(swap, ev, b, at)
				if not ok then
					b.repairing = nil
					warn("[Invasion] a building: " .. tostring(err))
				end
			else
				b.repairing = nil
			end
		end)
		return true
	end
	function R.fell(ev: any, at: Vector3, n: number)
		local picked = 0
		for _, b in R.near(at, Config.ruins.reach) do
			if picked >= n or R.room() <= 0 then
				break
			end
			if R.one(ev, b, at, picked * 0.45) then
				picked += 1
			end
		end
		return picked
	end

	function R.crater(ev: any, at: Vector3, r: number)
		local ok, hole = pcall(RuinKit.crater, { at = Vector3.new(at.X, ev.floorY, at.Z), r = r, rng = rng })
		if not ok or not hole then
			return
		end
		hole.Parent = ev.folder
		table.insert(R.craters, hole)
		while #R.craters > Config.ruins.craters do
			table.remove(R.craters, 1):Destroy()
		end
	end

	function R.heal()
		for _, row in R.down do
			local b = row.b
			I.tell({ back = { at = Kit.v3t(b.center), w = b.w, d = b.d, h = b.h } })
		end
	end
	-- everything back where it stood, at once. Somebody stands where a wall will be? They are set down in front of it first
	function R.restore(): number
		local n = 0
		for i = #R.down, 1, -1 do
			local row = R.down[i]
			R.down[i] = nil
			local b = row.b
			for _, who in folkIn(b, 2.5) do
				local away = who.root.Position - b.center
				pcall(function()
					local spot = Map.standSpot(b.center, math.max(b.w, b.d) / 2 + 11, math.atan2(away.Z, away.X), 3)
					who.character:PivotTo(CFrame.new(spot + Vector3.new(0, 4, 0)))
				end)
			end
			row.ruin:Destroy()
			if row.parent and row.parent.Parent then
				b.model.Parent = row.parent
				for _, c in row.hung do
					c.Parent = row.parent
				end
			else -- (the city itself is gone: the server is closing)
				b.model:Destroy()
				for _, c in row.hung do
					c:Destroy()
				end
			end
			if row.far then
				row.far.Transparency = row.farT or 0
			end
			b.repairing = nil
			n += 1
		end
		for _, hole in R.craters do
			hole:Destroy()
		end
		table.clear(R.craters)
		return n
	end
	function R.standing(): number
		return #R.down
	end
	return R
end

return Ruin
