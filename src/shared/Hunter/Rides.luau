--[[
	RIDES, ONE KEY (BitLeveling; plain rules, no Roblox globals).
	The owner: "make it easier to equip bikes etc like a keybind H".

	A ride is a piece of gear in the "ride" slot (Games/BitLeveling/Gear: a bicycle to a
	helicopter): held, it takes the life round the walked city faster (its citySpeed). The Mount
	key (Hunter/Controls "mount", H) gets on the best ride the life owns, or off it again:

		Rides.owned(sim, life) -> { { id, name, speed, held } }   best first (the life's age allowed)
		Rides.best(sim, life) -> id?, def?
		Rides.toggle(sim, life) -> { ok, riding, name?, speed?, toast }
			not riding: the best owned ride goes on (out of the stash if it has to)
			riding the best: it is put away (into the stash), and the life walks
			riding a slower one: swapped for the best
			none owned: ok = false, and the toast says where to get one

	What each looks like and how it is sat in (client/RideModels shows it, client/PlayerAnim seats the
	rider): Rides.MODELS (gear id -> the design in Hunter/MonsterPack), Rides.BEASTS (a summoner's
	mount -> its design), Rides.SEAT (design -> how).
]]

local Rides = {}

Rides.MODELS = {
	gw_ride_bike = "ride_bike", gw_ride_scooter = "ride_scooter", gw_ride_raid_bike = "ride_raid_bike", gw_ride_hatchback = "ride_hatchback",
	gw_ride_van = "ride_van", gw_ride_sports = "ride_sports", gw_ride_limo = "ride_limo", gw_ride_heli = "ride_heli",
}
Rides.BEASTS = { stag = "mount_stag", royal_stag = "mount_royal_stag" }
-- kind: what moves (wheels, rotor, hooves). y: how much higher (or lower) the body is drawn than
-- standing; lift: how much higher the rider really is. hover: how far off the ground it flies. x, z: where in the design the rider sits.
-- mid, long: where the design's middle is; park: its size in a garage (what is longer than one).
-- legs and arms: degrees forward and outward. bow: degrees the back leans forward. wheel: its radius. stride: studs a stride.
Rides.SEAT = {
	ride_bike = { kind = "wheels", y = 0.92, legs = { 30, 5 }, pedal = 24, arms = { 62, 2 }, bow = 10, wheel = 1.18, lean = true },
	ride_scooter = { kind = "wheels", y = 0.56, legs = { 55, 6 }, arms = { 62, 6 }, bow = 2, wheel = 0.72, lean = true },
	ride_raid_bike = { kind = "wheels", y = 0.58, legs = { 40, 14 }, arms = { 66, 14 }, bow = 12, wheel = 1.18, lean = true },
	ride_hatchback = { kind = "wheels", mid = 1.15, x = 0.75, y = -0.90, legs = { 82, 3 }, arms = { 62, -4 }, bow = -4, wheel = 0.95 },
	ride_van = { kind = "wheels", mid = 1.15, x = 0.6, y = -0.05, legs = { 80, 3 }, arms = { 60, -4 }, bow = -2, wheel = 1.25 },
	ride_sports = { kind = "wheels", mid = 1.25, y = -0.96, legs = { 84, 3 }, arms = { 60, -4 }, bow = -8, wheel = 0.98 },
	-- (in the back of it: somebody else drives)
	ride_limo = { kind = "wheels", mid = 1.2, long = 3.3, park = 0.8, x = 1.2, z = 5.2, y = -0.90, legs = { 84, 4 }, arms = { 24, 6 }, bow = -6, wheel = 1.08 },
	ride_heli = { kind = "rotor", mid = 1, long = 2.4, park = 0.7, x = 0.35, y = -0.15, lift = 1.5, hover = 1.5, legs = { 82, 3 }, arms = { 34, 4 }, bow = -2 },
	mount_stag = { kind = "hooves", y = 0.18, lift = 1.6, legs = { 14, 40 }, arms = { 40, -6 }, bow = 5, stride = 8 },
	mount_royal_stag = { kind = "hooves", y = 0.18, lift = 2.0, legs = { 14, 42 }, arms = { 40, -6 }, bow = 5, stride = 9 },
}

Rides.NONE = "You own no ride yet. Buy a bicycle in the Shop (the Rides shelf), or win one at the Auction House."

local function defOf(sim: any, id: any): any
	local g = sim and sim.pack and sim.pack.gear
	local d = g and type(id) == "string" and g[id]
	return if type(d) == "table" and d.slot == "ride" then d else nil
end

function Rides.owned(sim: any, life: any): { any }
	local out, seen = {}, {}
	local function add(id: any, held: boolean)
		local d = defOf(sim, id)
		if d and not seen[id] and not (d.minAge and (life.age or 0) < d.minAge) then
			seen[id] = true
			table.insert(out, { id = id, name = d.name, speed = tonumber(d.citySpeed) or 1, held = held })
		end
	end
	add(life.gear and life.gear.ride, true)
	for _, id in life.stash or {} do
		add(id, false)
	end
	table.sort(out, function(a, b)
		if a.speed ~= b.speed then
			return a.speed > b.speed
		end
		if a.held ~= b.held then
			return a.held
		end
		return a.id < b.id
	end)
	return out
end

-- the ride standing in the garage (server/HunterLive/Homes): its own model at cf, facing -Z, in plain
-- blocks; each client that sees it puts its meshes on (client/RideModels, by the tag)
function Rides.park(parent: Instance, id: string?, cf: CFrame): Model?
	local design = Rides.MODELS[id or ""]
	local Kit = if design then require((script.Parent :: any).MonsterKit) :: any else nil
	if not (Kit and Kit.has(design)) then
		return nil
	end
	local seat = Rides.SEAT[design]
	local s = seat.park or 1
	local model = Instance.new("Model")
	model.Name = "ParkedRide"
	Kit.body(model, design, s, cf * CFrame.new(-(seat.mid or 0) * s, 0, -(seat.long or 0) * s))
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			-- (the blocks' wheels are a little small: they reach the floor, for whoever sees no meshes)
			if string.sub(p.Name, 1, 5) == "Wheel" and p.Transparency < 1 then
				local size, tall = p.Size, 2 * (p.CFrame.Position.Y - cf.Position.Y)
				local thin = math.min(size.X, size.Y, size.Z)
				p.Size = Vector3.new(if size.X == thin then thin else tall, if size.Y == thin then thin else tall, if size.Z == thin then thin else tall)
			end
		end
	end
	(model.PrimaryPart :: BasePart).CanCollide = false
	model.Parent = parent
	pcall(function()
		(model :: any):AddTag("ParkedRide")
	end)
	return model
end

function Rides.best(sim: any, life: any): (string?, any)
	local list = Rides.owned(sim, life)
	if list[1] then
		return list[1].id, defOf(sim, list[1].id)
	end
	return nil, nil
end

local function faster(speed: number): string
	return if speed >= 1.6 then "much faster" elseif speed >= 1.25 then "faster" else "a little faster"
end

function Rides.toggle(sim: any, life: any): any
	if type(life) ~= "table" or not life.alive then
		return { ok = false, riding = false, toast = "Start a life first." }
	end
	local list = Rides.owned(sim, life)
	if #list == 0 then
		return { ok = false, riding = false, toast = Rides.NONE }
	end
	local best = list[1]
	life.gear = life.gear or {}
	life.stash = life.stash or {}
	local held = life.gear.ride
	if held == best.id then
		-- off it: back into the stash (it is yours; nothing is lost if the stash is full)
		if not table.find(life.stash, held) then
			table.insert(life.stash, held)
		end
		life.gear.ride = nil
		return { ok = true, riding = false, name = best.name, toast = string.format("You put the %s away. Press again to ride.", best.name) }
	end
	-- on the best one: out of the stash, and the one held (a slower one) goes back in
	local at = table.find(life.stash, best.id)
	if at then
		table.remove(life.stash, at)
	end
	if held and defOf(sim, held) and not table.find(life.stash, held) then
		table.insert(life.stash, held)
	end
	life.gear.ride = best.id
	return { ok = true, riding = true, name = best.name, speed = best.speed, toast = string.format("Riding: %s (%s round the city).", best.name, faster(best.speed)) }
end

return Rides
