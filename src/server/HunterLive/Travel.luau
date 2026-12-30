--!strict
--[[
	THE TAXI (the walked city): the quick way round town. The dock's TAXI lists the stops; a tap
	takes you there at once, onto the pavement (a sidewalk point civilians walk, never a roof, a
	road or the pond). Not in a Gate, the sparring hall or a fight, and not again for a few
	seconds. Your home is a stop once you have one (server/HunterLive/Homes: the street in front
	of its door).

		Travel.STOPS                       the stops, in the list's order
		Travel.spotFor(Map, stop, home?)   where a stop puts you (a Vector3), or nil
		Travel.list(Map, home?)            { { id, name, line } } of the stops this city has
		Travel.install(L)                  handlers.hwTravel { list = true } | { to = id }
]]

local Travel = {}

Travel.COOLDOWN = 8 -- seconds between rides
Travel.REST = 6 -- seconds out of the fight before a taxi stops for you

-- mark: a point Map.marks names; district: the district's own sidewalks; snap: to the nearest
-- sidewalk point (a mark in the middle of a square or a pond is not a place to stand)
Travel.STOPS = {
	{ id = "gate", name = "The nearest Gate", line = "Straight to one you can go into, near your rank." },
	{ id = "home", name = "Home", line = "The street in front of your home." },
	{ id = "ferry", name = "Ferry Harbor", line = "The relief boats, the crossing times, the old radio.", mark = "ferry_harbor" },
	{ id = "hq", name = "Hunter HQ", line = "The Association: licenses, ranks and the Gate board.", mark = "hq_entrance" },
	{ id = "plaza", name = "The Plaza", line = "The big square and the news screen.", mark = "plaza", snap = true },
	{ id = "market", name = "Market Street", line = "Stalls, the weaponsmith's forge and the auction.", mark = "market_gate", snap = true },
	{ id = "guild", name = "Guild Quarter", line = "Guild towers, crests and banners.", district = "guild" },
	{ id = "hillside", name = "Hillside", line = "Apartment blocks, walk-ups and lanes.", district = "hillside" },
	{ id = "harbor", name = "Harbor Yards", line = "Containers, cranes and warehouses.", district = "harbor" },
	{ id = "bridge", name = "Grand Bridge", line = "The big bridge over the river.", mark = "grand_bridge", snap = true },
	{ id = "park", name = "Grand Park", line = "The pond, the paths and the TV tower.", mark = "pond", snap = true },
	{ id = "southbank", name = "South Bank", line = "Homes, a school and quiet streets.", district = "southbank" },
	{ id = "newtown", name = "New Town", line = "A city still being built.", district = "newtown" },
}
local BY_ID: { [string]: any } = {}
for _, s in Travel.STOPS do
	BY_ID[s.id] = s
end
Travel.byId = BY_ID

local function nearestOf(list: { Vector3 }, to: Vector3): Vector3?
	local best, bestD = nil, math.huge
	for _, p in list do
		local d = (Vector3.new(p.X - to.X, 0, p.Z - to.Z)).Magnitude
		if d < bestD then
			best, bestD = p, d
		end
	end
	return best
end

-- where a stop puts you: a Vector3 on the ground (add a few studs to stand), or nil when this
-- city has no such place (or no home yet)
function Travel.spotFor(Map: any, stop: any, home: CFrame?): Vector3?
	if not stop then
		return nil
	end
	if stop.id == "gate" then
		return Map.home or (Map.spawns and Map.spawns[1]) -- (which one is asked when you ride: NextGate)
	end
    if stop.id == "home" then
        return if home then home.Position - Vector3.new(0, 3, 0) else nil
	end
	if stop.mark then
		local at = Map.marks and Map.marks[stop.mark]
		if typeof(at) ~= "Vector3" then
			return nil
		end
		if stop.snap and Map.waypoints and #Map.waypoints > 0 then
			return nearestOf(Map.waypoints, at) or at
		end
		return at
	end
	if stop.district then
		local pts = if Map.waypointsIn then Map.waypointsIn(stop.district) else {}
		if #pts == 0 then
			return nil
		end
		-- (the sidewalk point nearest the district's middle)
		local sx, sz = 0, 0
		for _, p in pts do
			sx += p.X
			sz += p.Z
		end
		return nearestOf(pts, Vector3.new(sx / #pts, 0, sz / #pts))
	end
	return nil
end

-- the arc islands: at the head of the list while an arc takes crews (the relief boat), else at its
-- foot, closed, with why and when next (server/HunterLive/IslandArcs). A taxi never goes there.
Travel.ISLANDS = { { id = "saltwind", name = "Relief boat   /   Saltwind" }, { id = "jeju", name = "Relief boat   /   Jeju" }, { id = "kettlehorn", name = "Relief boat   /   Kettlehorn" } }
function Travel.list(Map: any, home: CFrame?, arcs: any?, player: any?): { any }
	local out, shut = {}, {}
	for _, s in if arcs and arcs.islandWhy then Travel.ISLANDS else {} do
		local open = arcs.islandOpen(s.id)
		table.insert(if open then out else shut, { id = s.id, name = s.name, line = if open then (if arcs.islandLine then arcs.islandLine(s.id, player) else "Boats are taking crews now. Tap to go.") else arcs.islandWhy(s.id), closed = not open or nil, island = true })
	end
	for _, s in Travel.STOPS do
		if Travel.spotFor(Map, s, home) then
			table.insert(out, { id = s.id, name = s.name, line = s.line })
		end
	end
	for _, s in shut do
		table.insert(out, s)
	end
	return out
end

--[[ L: { handlers, S, Map, walking, lifeOf, busy(player) -> string?, home(player) -> CFrame?,
	leaveHome(player), gate(player) -> { ok, toast | error } (NextGate.ride) } ]]
function Travel.install(L: any)
	local Map, walking = L.Map, L.walking
	local last: { [Player]: number } = {}
	L.handlers.hwTravel = function(player: Player, _session: any, payload: any)
		local home = L.home and L.home(player) or nil
		if type(payload) ~= "table" or payload.list then
			local wait = math.max(0, math.ceil((last[player] or -math.huge) + Travel.COOLDOWN - os.clock()))
			return { ok = true, stops = Travel.list(Map, home, L.arcs and L.arcs(), player), wait = wait }
		end
		if not walking[player] then
			return { ok = false, error = "Walk the city first." }
		end
		local why = L.busy and L.busy(player)
		if why then
			return { ok = false, error = why }
		end
		local left = (last[player] or -math.huge) + Travel.COOLDOWN - os.clock()
		if left > 0 then
			return { ok = false, error = string.format("The next taxi comes in %d seconds.", math.ceil(left)) }
		end
		for _, isle in Travel.ISLANDS do
			if isle.id == payload.to then
				local arcs = L.arcs and L.arcs()
				local res = if arcs and arcs.board then arcs.board(player, isle.id) else { ok = false, error = "No boats sail there." }
				if res.ok then
					last[player] = os.clock()
				end
				return res
			end
		end
		local stop = BY_ID[tostring(payload.to)]
		if not stop then
			return { ok = false, error = "There's no stop by that name." }
		end
		local spot = Travel.spotFor(Map, stop, home)
		if not spot then
			return { ok = false, error = if stop.id == "home" then "You don't have a home yet. Homes are in the shop's HOMES tab." else "The taxi can't get there right now." }
		end
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return { ok = false, error = "Your Hunter isn't in the city." }
		end
		if L.leaveHome then
			pcall(L.leaveHome, player)
		end
		if stop.id == "gate" then
			local res = if L.gate then L.gate(player) else { ok = false, error = "No Gate is open for you right now." }
			if res.ok then
				last[player] = os.clock()
			end
			return res
		end
		pcall(function()
			player:RequestStreamAroundAsync(spot, 3)
		end)
		if player.Character~=ch or not walking[player] or (L.busy and L.busy(player)) then return {ok=false,error="Trip canceled."} end
        last[player] = os.clock()
        -- (on the pavement, facing the way you were facing; a home's stop faces the road)
		local look = if stop.id == "home" and home then home.LookVector else root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 0.01 then
			flat = Vector3.new(0, 0, -1)
		end
		flat = flat.Unit
		local at = spot + Vector3.new(0, 3.2, 0)
		ch:PivotTo(CFrame.new(at) * CFrame.Angles(0, math.atan2(-flat.X, -flat.Z), 0))
		root.AssemblyLinearVelocity = Vector3.zero
		return { ok = true, toast = "The taxi drops you off: " .. stop.name .. "." }
	end
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

return Travel
