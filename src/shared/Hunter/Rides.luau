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

	A CLASS'S OWN BEAST (the owner: "make flight only available for mage and others use mounts"). The key
	a Mage flies with (V) calls every other class its own beast, for nothing: one from Hunter
	Level 20, and the great one from Level 250 or the SS+ upgrade. It grows faster with its Hunter and leaps
	where they would jump, the great one onto roofs. It lets its rider down where there is no room for it
	(a Gate, a home, the arena) and when they strike.

		Rides.beastOf(class, level, tier, flags) -> { id, name, design, speed, leap, great }?, why?
		Rides.STABLE, .going, .mine, .whyNot     every beast for sale, and what a Hunter may buy and call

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
-- each class's two: from Rides.FIRST, and from Rides.GREAT (or the SS+ upgrade)
Rides.FIRST, Rides.GREAT, Rides.GREAT_TIER = 20, 250, 2
Rides.CLASS = {
	fighter = { { id = "sabre", name = "Saber Cat" }, { id = "tiger", name = "Crested Tiger" } },
	assassin = { { id = "panther", name = "Dusk Panther" }, { id = "shade", name = "Shade Panther" } },
	tanker = { { id = "bear", name = "Brown Bear" }, { id = "warbear", name = "Iron War Bear" } },
	ranger = { { id = "wolf", name = "Timber Wolf" }, { id = "moonwolf", name = "Moon Wolf" } },
	healer = { { id = "hart", name = "White Hart" }, { id = "dawnhart", name = "Dawn Hart" } },
}
for _, two in Rides.CLASS do
	for _, b in two do
		Rides.BEASTS[b.id] = "mount_" .. b.id
	end
end
-- (nobody's own and not for sale: won once, Rides.STABLE `won`. Its body is one of the kettlekin's: Hunter/LavaPack)
Rides.BEASTS.ram = "mount_ram"
Rides.BEASTS.longwake = "mount_longwake" -- (lent in the Shattered Sky, and won there: Hunter/SkyPack)
Rides.BEASTS.rushplume, Rides.BEASTS.driftsaber = "mount_rushplume", "mount_driftsaber" -- (won there too)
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
	mount_stag = { kind = "hooves", y = 0, z = 0.21, lift = 4.55, legs = { 16, 50 }, arms = { 40, -6 }, bow = 5, stride = 8 },
	mount_royal_stag = { kind = "hooves", y = 0, z = 0.22, lift = 5.59, legs = { 16, 50 }, arms = { 40, -6 }, bow = 5, stride = 9 },
	-- (a class's own; heavy: how much less it bounds)
	mount_sabre = { kind = "hooves", y = 0, z = 0.18, lift = 4.21, legs = { 18, 50 }, arms = { 40, -6 }, bow = 7, stride = 8.5 },
	mount_tiger = { kind = "hooves", y = 0, z = 0.21, lift = 5.19, legs = { 18, 50 }, arms = { 40, -6 }, bow = 7, stride = 9.5 },
	mount_panther = { kind = "hooves", y = 0, z = 0.20, lift = 4.33, legs = { 20, 50 }, arms = { 44, -6 }, bow = 9, stride = 9.5 },
	mount_shade = { kind = "hooves", y = 0, z = 0.22, lift = 5.07, legs = { 20, 54 }, arms = { 44, -6 }, bow = 9, stride = 10 },
	mount_bear = { kind = "hooves", y = 0, z = 0.24, lift = 4.54, legs = { 18, 50 }, arms = { 38, -4 }, bow = 4, stride = 7.5, heavy = 0.45 },
	mount_warbear = { kind = "hooves", y = 0, z = 0.27, lift = 5.51, legs = { 18, 58 }, arms = { 38, -4 }, bow = 4, stride = 8, heavy = 0.4 },
	mount_wolf = { kind = "hooves", y = 0, z = 0.18, lift = 4.17, legs = { 18, 54 }, arms = { 42, -6 }, bow = 8, stride = 9 },
	mount_moonwolf = { kind = "hooves", y = 0, z = 0.20, lift = 5.33, legs = { 18, 50 }, arms = { 42, -6 }, bow = 8, stride = 10 },
	mount_hart = { kind = "hooves", y = 0, z = 0.17, lift = 4.48, legs = { 16, 50 }, arms = { 40, -6 }, bow = 5, stride = 9 },
	mount_dawnhart = { kind = "hooves", y = 0, z = 0.19, lift = 5.53, legs = { 16, 50 }, arms = { 40, -6 }, bow = 5, stride = 10 },
	-- (the Shattered Sky's: Hunter/SkyPack)
	mount_longwake = { kind = "hooves", y = 0, z = 0.1, lift = 6.05, legs = { 10, 56 }, arms = { 40, -6 }, bow = 8, stride = 11 },
	mount_rushplume = { kind = "hooves", y = 0, z = 0.36, lift = 6.3, legs = { 10, 62 }, arms = { 40, -6 }, bow = 8, stride = 10 },
	mount_driftsaber = { kind = "hooves", y = 0, z = 0.6, lift = 6.15, legs = { 10, 56 }, arms = { 40, -6 }, bow = 8, stride = 10 },
	mount_ram = { kind = "hooves", y = 0, z = 0.17, lift = 4.57, legs = { 16, 50 }, arms = { 40, -6 }, bow = 5, stride = 8.5, heavy = 0.6 },
}

Rides.NONE = "You own no ride yet. Pick one here."

-- ON A BEAST'S BACK (server/HunterLive/Saddle keeps these, client/Saddle shows them)
-- the long gallop: straight ahead for `after` seconds (`spur` with the sprint key held) and it stretches out, up to
-- `by` times its pace and `most` studs a second. A bend sharper than `turn` (radians a second), something in the way
-- or a hit, and it falls back.
Rides.GALLOP = { after = 4, spur = 0.6, by = 1.5, most = 96, turn = 1.2, keep = 0.72, up = 1.3, down = 0.45 }
-- the charge: strike while it runs at least `from`: it rides down what is ahead (so far, so wide), `blows` plain blows'
-- worth for each, and whoever isn't a boss is thrown. Its rider leaps off into their own blow. Once every `again` seconds
Rides.CHARGE = { from = 26, long = 20, wide = 7, blows = 2.4, knock = 62, stun = 0.9, again = 6 }
-- a friend behind its rider: how near they stand to get on, how far behind they sit
Rides.BEHIND = { near = 13, back = 1.95, up = 0.12 }
function Rides.canCarry(design: any): boolean
	local seat = type(design) == "string" and Rides.SEAT[design]
	return seat ~= nil and seat ~= false and seat.kind == "hooves"
end
-- how far a run has got, a moment later. o: { speed, pace (its own, without the gallop), turning (radians a second), spur, dt }
-- s: { run, g } -> g, 0 (its own pace) to 1 (all out)
function Rides.gallop(s: any, o: any): number
	local G = Rides.GALLOP
	local fine = o.speed > o.pace * G.keep and o.turning < G.turn and not o.stopped
	if fine then
		s.run = math.min((s.run or 0) + o.dt * (if o.spur then G.after / G.spur else 1), G.after)
	else
		s.run = 0
	end
	local want = if (s.run or 0) >= G.after then 1 else 0
	local g = s.g or 0
	s.g = if want > g then math.min(1, g + o.dt / G.up) else math.max(want, g - o.dt / G.down)
	return s.g
end
function Rides.gallopSpeed(pace: number, g: number): number
	return math.max(pace, math.min(pace * (1 + (Rides.GALLOP.by - 1) * g), Rides.GALLOP.most))
end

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

-- ── THE STABLE: every beast there is, for sale (the owner: "a easier eay to buy them") ──
-- One window (client/UI/StableUI; server/HunterLive/Stable): the beasts and the rides in one list, bought with
-- the life's money and called on the spot. A class's own two still come to it for nothing at their level;
-- anybody but a Mage may buy one sooner, or another class's. A great one is sold from Rides.GREAT_SALE.
-- What a life bought is in its flags (beast_<id> = true); beastPick is the one it calls.
Rides.GREAT_SALE = 100
Rides.STABLE = {
	{ id = "stag", name = "Red Stag", price = 12, line = "Steady, quick, and never tired." },
	{ id = "wolf", name = "Timber Wolf", price = 20, line = "It runs low and long." },
	{ id = "sabre", name = "Saber Cat", price = 24, line = "Heavy shoulders, long teeth." },
	{ id = "hart", name = "White Hart", price = 24, line = "Light on its feet." },
	{ id = "panther", name = "Dusk Panther", price = 28, line = "You hear nothing but the wind." },
	{ id = "bear", name = "Brown Bear", price = 32, line = "People step aside for it." },
	{ id = "royal_stag", name = "Royal Stag", price = 700, great = true, line = "A sun turns between its antlers." },
	{ id = "moonwolf", name = "Moon Wolf", price = 900, great = true, line = "White as a winter moon." },
	{ id = "tiger", name = "Crested Tiger", price = 950, great = true, line = "A gold crest, and a mane like a lion's." },
	{ id = "dawnhart", name = "Dawn Hart", price = 950, great = true, line = "Its antlers hold the morning." },
	{ id = "shade", name = "Shade Panther", price = 1100, great = true, line = "Its mane burns violet." },
	{ id = "warbear", name = "Iron War Bear", price = 1200, great = true, line = "Plated, and as wide as a car." },
	-- (won: any of these flags, and it is yours; how: what the button says until then)
	{ id = "ram", name = "Kettle Ram", price = 0, great = true, won = { "bellows_asleep", "isle_kh_won" }, how = "Beat Old Bellows", line = "Its fleece is still warm in the middle." },
	{ id = "longwake", name = "Longwake", price = 0, won = { "sky_longwake" }, how = "Ride for Kessa in the Shattered Sky", line = "Folds its ears, and then it is somewhere else." },
	{ id = "rushplume", name = "Rushplume", price = 0, won = { "sky_rushplume" }, how = "Quest 7 in the Shattered Sky", line = "Three long steps, and it opens its wings." },
	{ id = "driftsaber", name = "Driftsaber", price = 0, great = true, won = { "sky_driftsaber" }, how = "Tell the Loadbearer to stop, in the Shattered Sky", line = "Three tails to steer by. It always lands front paws first." },
}
local stable: { [string]: any } = {}
for i, b in Rides.STABLE do
	stable[b.id] = b
	b.order = i
end
function Rides.beast(id: any): any
	return if type(id) == "string" then stable[id] else nil
end

-- how one of them goes under a Hunter of this level: speed, times their own pace; leap, times their jump's push
function Rides.going(id: string, level: number?, tier: number?): any
	local b = stable[id]
	if not b then
		return nil
	end
	local l, t = tonumber(level) or 0, tonumber(tier) or 0
	if b.great then
		local grown = l >= Rides.GREAT or t >= Rides.GREAT_TIER
		return { id = id, name = b.name, design = Rides.BEASTS[id], speed = if grown then 2.0 + 0.1 * math.clamp(t, 0, 3) else 1.9, leap = 1.9, great = true }
	end
	local k = math.clamp((l - Rides.FIRST) / (Rides.GREAT - Rides.FIRST), 0, 1)
	return { id = id, name = b.name, design = Rides.BEASTS[id], speed = 1.45 + 0.35 * k, leap = 1.35, great = false }
end

-- the ones this Hunter can call: { [id] = "class" (its own, for nothing) | "bought" }
function Rides.mine(class: string?, level: number?, tier: number?, flags: any): { [string]: string }
	local two = Rides.CLASS[class or ""]
	local out: { [string]: string } = {}
	if not two then
		return out -- (a Mage flies; nobody awake yet has none)
	end
	if type(flags) == "table" then
		for id in stable do
			if flags["beast_" .. id] then
				out[id] = "bought"
			end
			for _, f in stable[id].won or {} do
				out[id] = if flags[f] then "won" else out[id]
			end
		end
	end
	local l, t = tonumber(level) or 0, tonumber(tier) or 0
	local great = l >= Rides.GREAT or t >= Rides.GREAT_TIER
	if l >= Rides.FIRST or great then
		out[two[1].id] = "class"
	end
	if great then
		out[two[2].id] = "class"
	end
	return out
end

-- the beast this Hunter calls now, or why none comes: the one picked, else the class's own best, else the best bought
function Rides.beastOf(class: string?, level: number?, tier: number?, flags: any?): (any, string?)
	local two = Rides.CLASS[class or ""]
	if not two then
		return nil, nil
	end
	local mine = Rides.mine(class, level, tier, flags)
	local pick = if type(flags) == "table" then flags.beastPick else nil
	local id = if type(pick) == "string" and mine[pick] then pick elseif mine[two[2].id] == "class" then two[2].id elseif mine[two[1].id] == "class" then two[1].id else nil
	if not id then
		for _, b in Rides.STABLE do
			if mine[b.id] and (not id or stable[id].price < b.price) then
				id = b.id
			end
		end
	end
	if id then
		return Rides.going(id, level, tier), nil
	end
	return nil, string.format("Your own beast, a %s, comes to you at Hunter Level %d. Or buy one now.", two[1].name, Rides.FIRST)
end

-- what a win gave this Hunter to ride just now: the flag it set, and the class (a Mage flies: nil). Asked before the flag is set
function Rides.wonBy(flag: string, class: string?, flags: any): any
	for _, b in if Rides.CLASS[class or ""] then Rides.STABLE else {} do
		if b.won and table.find(b.won, flag) then
			for _, f in b.won do
				if type(flags) == "table" and flags[f] then
					return nil
				end
			end
			return b
		end
	end
	return nil
end

-- may this Hunter buy it? -> why not (nil: yes)
function Rides.whyNot(id: string, class: string?, level: number?, tier: number?, flags: any): string?
	local b = stable[id]
	if not b then
		return "There is no such beast."
	elseif not class then
		return "Awaken first. A beast only follows a Hunter."
	elseif not Rides.CLASS[class] then
		return "Mages fly. No beast carries them."
	elseif Rides.mine(class, level, tier, flags)[id] then
		return "It is yours already."
	elseif b.won then
		return b.how
	elseif b.great and (tonumber(level) or 0) < Rides.GREAT_SALE and (tonumber(tier) or 0) < 1 then
		return string.format("From Hunter Level %d.", Rides.GREAT_SALE)
	end
	return nil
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

-- (this one and no other goes on, out of the stash if it has to; the one held goes back in) -> ok
function Rides.hold(sim: any, life: any, id: string): boolean
	local d = defOf(sim, id)
	life.gear = life.gear or {}
	life.stash = life.stash or {}
	if not d or (d.minAge and (life.age or 0) < d.minAge) then
		return false
	end
	local held = life.gear.ride
	if held == id then
		return true
	end
	local at = table.find(life.stash, id)
	if not at then
		return false
	end
	table.remove(life.stash, at)
	if held and not table.find(life.stash, held) then
		table.insert(life.stash, held)
	end
	life.gear.ride = id
	return true
end

function Rides.best(sim: any, life: any): (string?, any)
	local list = Rides.owned(sim, life)
	if list[1] then
		return list[1].id, defOf(sim, list[1].id)
	end
	return nil, nil
end

-- the ride held goes back into the stash (it is yours; nothing is lost if the stash is full)
function Rides.putAway(life: any)
	local held = life.gear and life.gear.ride
	if held then
		life.stash = life.stash or {}
		if not table.find(life.stash, held) then
			table.insert(life.stash, held)
		end
		life.gear.ride = nil
	end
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
	local pick = life.flags and life.flags.ridePick
	for _, x in list do
		if x.id == pick then
			best = x -- (the one they called last: client/UI/StableUI)
		end
	end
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
