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
]]

local Rides = {}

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
