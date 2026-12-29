--[[
	THE MAP LOADS AHEAD OF WHOEVER IS FAST (BitLeveling, server). A Mage in full flight, a beast at a
	gallop and a boat cover the 160 studs Roblox keeps loaded round a player in two seconds. When the
	next ones aren't there yet, Roblox stops the player's own body in the air until they are
	(Workspace.StreamingIntegrityMode). So the place they are heading for is asked for ahead of time.

		FarSight.ahead(pos, v) -> Vector3?   (pure) the spot to load, nil: slow enough as it is
		FarSight.start(walking)              walking: the table of who walks the city (HunterLive/init)
]]
local Workspace = game:GetService("Workspace")

local FarSight = {}

FarSight.FAST = 44 -- studs a second: from here on the map is loaded ahead
FarSight.LEAD = 3.2 -- seconds ahead
FarSight.MOST = 440 -- studs ahead at most (a client keeps 512 round itself)
FarSight.EVERY = 1.3 -- seconds between two requests for the same player

function FarSight.ahead(pos: Vector3, v: Vector3): Vector3?
	local flat = Vector3.new(v.X, 0, v.Z)
	local fast = flat.Magnitude
	if fast < FarSight.FAST then
		return nil
	end
	return pos + flat.Unit * math.min(FarSight.MOST, fast * FarSight.LEAD)
end

function FarSight.start(walking: { [Player]: any })
	if not Workspace.StreamingEnabled then
		return
	end
	local asked: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	task.spawn(function()
		while true do
			task.wait(0.4)
			local now = os.clock()
			for player, w in walking do
				if w.dungeon or now - (asked[player] or 0) < FarSight.EVERY then
					continue
				end
				local root = player.Character and player.Character.PrimaryPart
				local spot = root and not root.Anchored and FarSight.ahead(root.Position, root.AssemblyLinearVelocity)
				if spot then
					asked[player] = now
					-- (it waits for the answer: beside the round, never in it)
					task.spawn(function()
						pcall(player.RequestStreamAroundAsync, player, spot, 2)
					end)
				end
			end
		end
	end)
end

return FarSight
