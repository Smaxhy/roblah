--[[
	THE FLOOR OF THE KETTLE MOVES (BitLeveling, server; IslandBellows works it). Six-sided pillars in a lake of lava
	(Games/BitLeveling/LavaRules.HEXES). Each is told once where to go and how long it takes; whoever plays sees it go,
	blocks and all (client/LavaWorld), and the server's own blocks are put there when it has arrived.

		local F = KettleFloor.new(root, origin, Rules, clock)
		F.to(k, y, seconds)      one pillar's top to a height (from the sea)
		F.all(fn, seconds)       fn(k) -> y | nil, for every one
		F.top(k), F.at(k)        how high it stands now; the middle of its top, in the world
		F.near(pos) -> k?, up    which one somebody is on or over, and how far their feet are above it
		F.back(seconds)          all of them as they were before anybody woke him
	Told on the island's model: Hex_<k> "from to at over" (Rules.hexTop reads it).
]]
local Floor = {}
local V = Vector3.new

function Floor.new(root: any, origin: Vector3, Rules: any, clock: () -> number): any
	local F: any = { words = {}, turn = {} }
	local H = Rules.HEX
	local parts: { [number]: { any } } = {}
	local crater = root:FindFirstChild("Crater")
	for _, p in crater and crater:GetChildren() or {} do
		local k = p:GetAttribute("Hex")
		if k then
			parts[k] = parts[k] or {}
			table.insert(parts[k], { p = p, rot = p.CFrame.Rotation, x = p.CFrame.Position.X, z = p.CFrame.Position.Z, i = #parts[k] })
		end
	end
	local function tell(k: number, word: string?)
		F.words[k] = word
		pcall(function()
			root:SetAttribute("Hex_" .. k, word)
		end)
	end
	function F.top(k: number): number
		return Rules.hexTop(k, F.words[k], clock())
	end
	function F.at(k: number): Vector3
		local q = Rules.HEXES[k]
		return origin + V(q.x, F.top(k), q.z)
	end
	local function settle(k: number)
		local y = F.top(k)
		for _, q in parts[k] or {} do
			q.p.CFrame = CFrame.new(q.x, origin.Y + y - H.deep / 2 - q.i * 0.02, q.z) * q.rot
		end
		if math.abs(y - Rules.hexRest(k)) < 0.01 then
			tell(k, nil)
		end
	end
	function F.to(k: number, y: number, seconds: number)
		local m = Rules.word(F.words[k])
		if (if m then m.to else Rules.hexRest(k)) == y then
			return
		end
		tell(k, string.format("%.2f %.2f %.3f %.2f", F.top(k), y, clock(), seconds))
		local turn = (F.turn[k] or 0) + 1
		F.turn[k] = turn
		task.delay(seconds + 0.05, function()
			if F.turn[k] == turn and root.Parent then
				settle(k)
			end
		end)
	end
	function F.all(fn: (number) -> number?, seconds: number)
		for k in Rules.HEXES do
			local y = fn(k)
			if y then
				F.to(k, y, seconds)
			end
		end
	end
	function F.back(seconds: number)
		F.all(Rules.hexRest, seconds)
	end
	function F.near(pos: Vector3): (number?, number)
		local k = Rules.hexAt(pos.X - origin.X, pos.Z - origin.Z)
		return k, if k then pos.Y - 3 - origin.Y - F.top(k) else 0
	end
	return F
end

return Floor
