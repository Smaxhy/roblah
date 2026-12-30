--[[
	MY PLACES, THE RULES AND THE BUILDINGS (Games/BitLeveling/Property, Hunter/PlaceLook,
	Hunter/PlaceInside), without a server.
		lune run tests/property_check
	  1. every place an asset can be has an address, a street side, an inside, plans, callers, trouble
	  2. old lives: a home, an apartment, both, neither: nothing is lost, told once
	  3. a year: income by plan, name and trouble; never more waiting than the limit; the same year
	     read twice is the same year; a trouble never a second one
	  4. callers: by hand the whole reward, by word half; a repair by hand is free
	  5. family at work; rooms; set spots: only what is yours; a life passes on
	  6. saving and loading
	  7. the buildings: every tier in its triangles, the way in and the work places clear, set spots
	     free in every home
	  8. a guild's hall, lodge and watchtower: the same, at every level
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")
local V3 = roblox.Vector3
process.env.LIFESIM_PACK = "BitLeveling"
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = roblox.Instance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3,
	CFrame = require("./cframe"), Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		end
		return {}
	end },
}
local CF = Loader.globals.CFrame
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local G = shared.Games.BitLeveling
local A = Loader.require(G.Assets)
local P = Loader.require(G.Property)
local HomeDefs = Loader.require(G.Homes)
local Look = Loader.require(shared.Hunter.PlaceLook)
local Inside = Loader.require(shared.Hunter.PlaceInside)

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		fails += 1
	end
end
local sim: any = { vital = "vitality", maxHealthOf = function()
	return 100
end }
local function lifeOf(id: string): any
	return { id = id, age = 30, year = 30, alive = true, money = 1e6, flags = { licensed = true }, stats = { vitality = 50, strength = 40, agility = 30 }, gear = { weapon = "w_shortsword_2" }, stash = { "w_twin_comets_1" }, relations = {
		{ id = 3, name = "Mina Seo", kind = "sibling", age = 24, bond = 50, alive = true }, { id = 4, name = "Bo Seo", kind = "child", age = 9, bond = 80, alive = true },
	}, mats = nil }
end
local function own(l: any, id: string, tier: number)
	A.state(l).owned[id] = { tier = tier }
end
local function ownAll(l: any)
	for _, a in A.LIST do
		own(l, a.id, #a.tiers)
	end
end

print("1. every place is a place")
do
	local seen = {}
	for _, a in A.LIST do
		local id = a.id
		local d = P.PLACES[id]
		check(d and P.LOTS[id] and Look.KINDS[id] and Inside.ROOM[id] and Inside.FILL[id], id .. ": rules, a lot, a street side and an inside")
		if d then
			check(#d.plans >= 3 and #d.calls >= 3 and #d.trouble >= 2 and #d.steps == 2 and #d.staff >= 2 and #d.doing > 10, id .. ": plans, callers, trouble, work and staff")
			check(#Look.HEIGHT[id] >= #a.tiers, id .. ": a taller building for each of its tiers", #a.tiers)
			local ad = P.address(id)
			check(ad ~= "" and not seen[ad], id .. ": an address of its own (" .. ad .. ")")
			seen[ad] = true
			for t = 2, #Look.HEIGHT[id] do
				check(Look.HEIGHT[id][t] > Look.HEIGHT[id][t - 1], id .. ": tier " .. t .. " stands higher")
			end
		end
	end
	check(#P.HOME_ADDRESS == #HomeDefs.order, "every home has an address")
end

print("2. old lives")
do
	local both = lifeOf("both")
	both.home = { id = HomeDefs.order[4] }
	both.flags.homeTier = 2
	local money = both.money
	local said = P.migrate(both)
	check(said and string.find(said, "study", 1, true) and P.home(both).tier == 4 and P.home(both).rooms == 2 and both.money == money, "a home and an apartment: the home stays, the paid rooms come along, told once", said)
	check(P.migrate(both) == nil, "and never told twice")
	local flat = lifeOf("flat")
	flat.flags.homeTier = 3
	check(P.migrate(flat) ~= nil and P.home(flat).rooms == 3 and P.home(flat).id == nil, "only the apartment: a rented room with all three rooms")
	local home = lifeOf("home")
	home.home = { id = HomeDefs.order[1] }
	check(P.migrate(home) == nil and P.home(home).id == HomeDefs.order[1] and P.home(home).rooms == 0, "only a home: nothing changes, nothing is said")
	local none = lifeOf("none")
	check(P.migrate(none) == nil and P.home(none).tier == 0 and P.record(none, "home") ~= nil, "neither: a rented room for everybody")
	local shut = lifeOf("old")
	shut.estate = { owned = { cafe = { tier = 1 }, workshop = { tier = 2, shut = true } }, relics = {} }
	check(#P.placeIds(shut) == 3 and P.viewOf(shut, "cafe") ~= nil and P.viewOf(shut, "workshop") ~= nil, "a save from before with a cafe and a workshop: both are places")
	-- the corner shop was a flag that paid 2 a year
	local shop = lifeOf("shop")
	shop.flags.ownsCornerShop = true
	check(A.tierOf(shop, "corner_shop") == 1 and shop.flags.ownsCornerShop == nil and P.viewOf(shop, "corner_shop") ~= nil, "a save with the old corner shop: it is a place now, at its first tier")
	local word = P.migrate(shop)
	check(word and string.find(word, "corner shop", 1, true) and P.migrate(shop) == nil, "and that is said once", word)
	own(shop, "corner_shop", 3)
	shop.flags.ownsCornerShop = true
	check(A.tierOf(shop, "corner_shop") == 3 and shop.flags.ownsCornerShop == nil, "a flag that turns up again takes nothing back")
	local kept = lifeOf("kept")
	kept.flags.ownsCornerShop = true
	local was = kept.money
	A.year({ statCap = function()
		return 100
	end, push = function() end, maxHealthOf = function()
		return 100
	end, vital = "vitality" }, kept, {})
	check(kept.money == was + 2, "it pays what it always paid, once", kept.money - was)
	local child = lifeOf("child")
	child.age, child.money = 12, 15
	check(A.buy(child, "corner_shop", sim) ~= nil and child.money == 0 and A.tierOf(child, "corner_shop") == 1, "twelve is old enough for a corner shop")
	child.age, child.money = 11, 500
	child.estate = nil
	check(A.buy(child, "corner_shop", sim) == nil and child.money == 500, "eleven isn't")
end

print("3. a year")
do
	local l = lifeOf("yearly")
	ownAll(l)
	local most, sicks, any = 0, 0, 0
	for age = 30, 90 do
		l.age = age
		P.year(sim, l)
		local n = 0
		local sick = 0
		for _, id in P.placeIds(l) do
			local o = P.record(l, id)
			n += #(o.calls or {})
			sick += if o.trouble then 1 else 0
		end
		most = math.max(most, n)
		check(sick <= 1, "never two troubles", sick)
		if sick > 0 then
			any += 1
			for _, id in P.placeIds(l) do
				P.record(l, id).trouble = nil
			end
		end
		sicks = math.max(sicks, sick)
	end
	check(most == P.MAX_CALLS, "at most " .. P.MAX_CALLS .. " callers wait over everything you own", most)
	check(any >= 6 and any <= 30, "a trouble now and then, not every year", any .. " in 61 years")
	local a, b = lifeOf("twin"), lifeOf("twin")
	ownAll(a)
	ownAll(b)
	P.year(sim, a)
	P.year(sim, b)
	check(serde.encode("json", a.estate) ~= nil and P.waiting(a) == P.waiting(b), "the same year read twice is the same year")
	local o = P.record(l, "cafe")
	o.plan, o.good, o.trouble = nil, nil, nil
	check(P.incomeShare(l, "cafe", o) == 1, "nothing decided: it earns what it always earned")
	o.plan = "high"
	check(P.incomeShare(l, "cafe", o) > 1.1, "high prices earn more")
	o.plan, o.good = "fair", 5
	check(math.abs(P.incomeShare(l, "cafe", o) - 1.1) < 1e-6, "a good name earns a tenth more")
	o.good, o.trouble = nil, 1
	check(math.abs(P.incomeShare(l, "cafe", o) - 0.75) < 1e-6, "trouble costs a quarter")
	-- nobody gets rich on callers: a year of them by hand is worth less than a year's income
	local worst = 0
	for _, id in P.placeIds(l) do
		for _, kind in { "pay", "rep", "good" } do
			local r = P.reward(l, id, kind, true)
			worst = math.max(worst, (r.money or 0) / math.max(1, P.worth(l, id)))
		end
	end
	check(worst <= 0.11, "one caller is worth at most a tenth of the place's year", worst)
end

print("4. callers and repairs")
do
	local l = lifeOf("caller")
	own(l, "gear_shop", 1)
	own(l, "workshop", 1)
	local o = P.record(l, "workshop")
	o.calls = { 1, 2 }
	local before = l.money
	local full, half = P.reward(l, "workshop", "pay", true).money, P.reward(l, "workshop", "pay", false).money
	check(full > half and half > 0, "going there pays more than sending word", full .. " / " .. half)
	local said = P.answer(l, "workshop", 1, "a", false)
	check(said and l.money == before + half and #o.calls == 1, "word sent: half the reward, and they are gone", said)
	said = P.answer(l, "workshop", 1, "b", true)
	check(said and o.calls == nil and l.mats ~= nil, "by hand: crystals instead of won", said)
	local no, why = P.answer(l, "workshop", 1, "a", true)
	check(no == nil and why ~= nil, "nobody is paid twice", why)
	o.trouble = 1
	before = l.money
	check(P.fix(l, "workshop", true) and l.money == before and o.trouble == nil and o.good == 1, "a repair by hand is free, and people saw it")
	o.trouble = 2
	check(P.fix(l, "workshop", false) and l.money < before and o.trouble == nil, "from anywhere it costs")
	l.money = 0
	o.trouble = 1
	no, why = P.fix(l, "workshop", false)
	check(no == nil and o.trouble == 1 and string.find(why, "yourself", 1, true), "without the money it says you can do it yourself", why)
	-- the shift
	own(l, "training_hall", 1)
	local s = l.stats.strength
	P.plan(l, "training_hall", "strength")
	check(P.shift(l, "training_hall") and l.stats.strength == s + 1, "an hour on your own mats: +1 to what the hall drills")
	check(P.shift(l, "training_hall") == nil and P.shift(l, "workshop") == nil, "once a year, and only where there is one")
end

print("5. family, rooms, set spots, the next life")
do
	local l = lifeOf("family")
	l.home = { id = HomeDefs.order[2] }
	own(l, "cafe", 2)
	own(l, "studio", 1)
	local kin = P.kinFor(l)
	check(#kin == 1 and kin[1].kin == 3, "a child of nine can't work there; a sister can")
	check(P.hire(l, "cafe", { kin = 4 }) == nil, "and the server says no as well")
	check(P.hire(l, "cafe", { kin = 3 }) and P.record(l, "cafe").staff[1].name == "Mina Seo", "she works at the cafe")
	P.hire(l, "studio", { kin = 3 })
	check(P.record(l, "cafe").staff == nil and P.record(l, "studio").staff[1].kin == 3, "one place at a time")
	l.relations[1].alive = false
	P.year(sim, l)
	check(P.record(l, "studio").staff == nil, "who has died doesn't stand at the counter")
	l.money = 100
	check(P.addRoom(l) == nil, "a room you can't pay")
	l.money = 1000
	check(P.addRoom(l) and P.addRoom(l) and P.home(l).rooms == 2 and l.money == 1000 - 570, "two rooms, for what they cost")
	check(P.finishOf(l) == 0 and P.lookOf(l) == nil and P.addFinish(l) and l.money == 1000 - 570 - 30 and P.finishOf(l) == 1, "an old save has a plain home; doing it up costs what it says")
	l.money += 30
	check(P.setLook(l, "nope", { own = { name = "x" } }) == nil and P.lookOf(l) == nil, "no colors that aren't on the list")
	check(P.setDecor(l, "cafe", 1, "t_ember_king") == nil, "no trophy before the boss falls")
	P.trophy(l, "ember_king")
	check(P.setDecor(l, "cafe", 1, "t_ember_king") and P.decorOf(l, "cafe")[1] == "t_ember_king", "then it hangs in the cafe")
	check(P.setDecor(l, "cafe", 2, "w_shortsword_2") and P.setDecor(l, "home", 1, "w_twin_comets_1"), "weapons in hand and in the bag can rest on a rack")
	l.gear.weapon = nil
	check(P.decorOf(l, "cafe")[2] == nil, "one that is sold isn't on it any more")
	check(P.setDecor(l, "cafe", 1, "w_nothing_5") == nil and P.setDecor(l, "cafe", 99, "f_plant") == nil and P.setDecor(l, "lab", 1, "f_plant") == nil, "nothing that isn't yours, nowhere that isn't yours")
	local m = l.money
	P.setDecor(l, "home", 2, "f_plant")
	P.setDecor(l, "cafe", 3, "f_plant")
	check(l.money == m - 2, "furniture is paid once")
	-- saving
	local back = serde.decode("json", serde.encode("json", l))
	check(P.decorOf(back, "cafe")[1] == "t_ember_king" and P.decorOf(back, "home")[2] == "f_plant" and P.home(back).rooms == 2 and P.tier(back, "cafe") == 2, "saved and loaded: everything stands where it stood")
	local v = P.view(sim, back)
	check(v.places.cafe and v.places.home and #v.homes == 6 and #v.decor == #P.DECOR, "and the screen shows it")
	local function functions(x: any): boolean
		if type(x) == "function" then
			return true
		end
		if type(x) == "table" then
			for _, y in x do
				if functions(y) then
					return true
				end
			end
		end
		return false
	end
	check(not functions(v), "nothing in it that can't be sent")
end

print("6. the buildings")
do
	local worst = { full = 0, lite = 0, far = 0, inside = 0 }
	for id, hs in Look.HEIGHT do
		for t = 1, #hs do
			for kind, most in { full = 3000, lite = 1200, far = 200 } do
				local n = Look.triangles(Look.outside(nil, CF.new(), id, t, { detail = kind, works = false, name = "x", owner = "y" }).model)
				worst[kind] = math.max(worst[kind], n)
				if n > most then
					check(false, id .. " " .. t .. " " .. kind .. " is in its triangles", n .. " of " .. most)
				end
			end
			-- (the server's block is unseen, and Roblox's camera looks through what is unseen: a drawn wall stops it)
			for _, kind in { "full", "lite" } do
				local walls, hw, hd = 0, 0, 0
				local set = Look.outside(nil, CF.new(), id, t, { detail = kind, works = false, name = "x", owner = "y" }).model:GetDescendants()
				-- (straight back from where you come out, at the height of the camera: it stops at the first thing you see)
				local out = Look.street(CF.new(), id)
				local stop, first, on = nil, nil, {}
				for _, p in set do
					if p:IsA("BasePart") and p.Transparency < 0.1 then
						local at, r = p.CFrame.Position - out.Position, p.Size.Magnitude / 2
						if math.abs(at.X) < r and math.abs(at.Y - 1.5) < r then
							table.insert(on, { p = p, cf = p.CFrame, s = p.Size / 2 })
						end
					end
				end
				for step = 1, 140 do
					local pt = out.Position + V3.new(0, 1.5, 0) - out.LookVector * (step * 0.1)
					for _, q in on do
						local l = q.cf:PointToObjectSpace(pt)
						if math.abs(l.X) < q.s.X and math.abs(l.Y) < q.s.Y and math.abs(l.Z) < q.s.Z then
							first = first or step * 0.1
							stop = stop or (q.p.CanCollide and step * 0.1 or nil)
						end
					end
					if stop then
						break
					end
				end
				if not stop or stop - first > 0.75 then
					check(false, id .. " " .. t .. " " .. kind .. ": straight back your camera stops at the first thing you see", string.format("%s, seen from %s", tostring(stop), tostring(first)))
				end
				for _, p in set do
					if p:IsA("BasePart") and p.CanCollide then
						walls += if p.Transparency < 0.1 and p.CanQuery then 1 else -99
						if p.CFrame.Position.Y - p.Size.Y / 2 < 9 then
							hw = math.max(hw, math.abs(p.CFrame.Position.X) + p.Size.X / 2)
							hd = math.max(hd, math.abs(p.CFrame.Position.Z) + p.Size.Z / 2)
						end
					end
				end
				local w, d = Look.sizeOf(id)
				if walls < 1 or hw > w / 2 + 3.05 or hd > d / 2 + 3.05 then
					check(false, id .. " " .. t .. " " .. kind .. ": its walls stop your camera, right where the server's block stands", string.format("%d walls, %.1f of %.1f, %.1f of %.1f", walls, hw, w / 2, hd, d / 2))
				end
			end
			if Inside.ROOM[id] then
				local p = Inside.build(nil, V3.new(0, 0, 0), id, t, { owner = "Mina" })
				for _, cf in p.spots do
					Inside.standing(p.model, cf, "t_x", { name = "x" })
				end
				local n = Inside.triangles(p.model)
				if n > 7000 then
					print("        " .. id .. " " .. t .. " inside: " .. n)
				end
				worst.inside = math.max(worst.inside, n)
				-- the way in, the desk, the two work places and the thing in the middle can be reached
				local solid = {}
				for _, d in p.model:GetDescendants() do
					if d:IsA("BasePart") and d.CanCollide and d.Name ~= "Floor" and d.Name ~= "Ceiling" and d.Name ~= "Wall" and d.Name ~= "FrontDoor" and not string.find(d.Name, "^View") then
						table.insert(solid, d)
					end
				end
				local function free(x: number, z: number): boolean
					if math.abs(x) > p.w / 2 - 1 or math.abs(z) > p.d / 2 - 1 then
						return false
					end
					for _, d in solid do
						local l = d.CFrame:PointToObjectSpace(V3.new(x, 2, z))
						local s = d.Size / 2
						if math.abs(l.X) < s.X + 1.1 and math.abs(l.Y) < s.Y + 2 and math.abs(l.Z) < s.Z + 1.1 then
							return false
						end
					end
					return true
				end
				-- (a walk over a grid of two studs from the door)
				local seen, queue = {}, { { 0, math.floor(p.d / 2) - 5 } }
				local reach = {}
				local first = free(0, queue[1][2])
				while #queue > 0 do
					local q = table.remove(queue)
					local key = q[1] .. "," .. q[2]
					if not seen[key] and free(q[1], q[2]) then
						seen[key] = true
						table.insert(reach, V3.new(q[1], 3, q[2]))
						for _, s in { { 2, 0 }, { -2, 0 }, { 0, 2 }, { 0, -2 } } do
							table.insert(queue, { q[1] + s[1], q[2] + s[2] })
						end
					end
				end
				local function near(part: any): boolean
					for _, r in reach do
						if (r - part.CFrame.Position).Magnitude <= 8.5 then
							return true
						end
					end
					return false
				end
				local ok = first and near(p.desk) and near(p.use) and near(p.steps[1]) and near(p.steps[2]) and near({ CFrame = p.trouble })
				if not ok then
					check(false, id .. " " .. t .. ": you can walk to the desk, the work and what it is for", string.format("in %s desk %s use %s 1 %s 2 %s trouble %s", tostring(first), tostring(near(p.desk)), tostring(near(p.use)), tostring(near(p.steps[1])), tostring(near(p.steps[2])), tostring(near({ CFrame = p.trouble }))))
				end
				-- whoever waits, whoever works there and whatever breaks stands in nothing solid
				local function clear(what: string, cf: CFrame)
					for _, d in solid do
						local l = d.CFrame:PointToObjectSpace(cf.Position + V3.new(0, 2.2, 0))
						local s = d.Size / 2
						if math.abs(l.X) < s.X + 0.9 and math.abs(l.Y) < s.Y + 1.4 and math.abs(l.Z) < s.Z + 0.9 then
							check(false, id .. " " .. t .. ": " .. what .. " has room to stand", d.Name)
							return
						end
					end
				end
				for k, cf in p.wait do
					clear("caller " .. k, cf)
				end
				clear("the trouble", p.trouble)
				for k = 2, 4 do
					clear("staff " .. k, p.staff[k])
				end
				-- set spots stand on a floor, and in nothing solid
				local shape = Inside.SHAPE[id]
				if (shape == "hall" or shape == "tower") ~= (p.loft ~= nil and #p.stairs == 1) or (shape == "wing") ~= (p.wing ~= nil) then
					check(false, id .. " " .. t .. ": its own kind of building", shape)
				end
				for k, cf in p.spots do
					local held = false
					for _, d in p.model:GetDescendants() do
						if d:IsA("BasePart") and d.Name == "Floor" then
							local l = d.CFrame:PointToObjectSpace(cf.Position)
							held = held or (math.abs(l.X) < d.Size.X / 2 and math.abs(l.Z) < d.Size.Z / 2 and math.abs(l.Y - d.Size.Y / 2) < 0.1)
						end
					end
					if not held then
						check(false, id .. " " .. t .. ": set spot " .. k .. " stands on a floor", tostring(cf.Position))
					end
				end
				if #p.spots ~= P.spotsIn(id, t) then
					check(false, id .. " " .. t .. ": as many set spots as the day book says", #p.spots .. " of " .. P.spotsIn(id, t))
				end
				for k, cf in p.spots do
					local at = cf.Position
					local floorY = at.Y
					for _, d in solid do
						if d.Name ~= "Plinth" then
							local l = d.CFrame:PointToObjectSpace(V3.new(at.X, floorY + 2, at.Z))
							local s = d.Size / 2
							if math.abs(l.X) < s.X + 1 and math.abs(l.Y) < s.Y + 1 and math.abs(l.Z) < s.Z + 1 then
								check(false, id .. " " .. t .. ": set spot " .. k .. " is free", d.Name)
							end
						end
					end
				end
			end
		end
	end
	print(string.format("        most triangles: street %d near, %d lite, %d far; inside %d", worst.full, worst.lite, worst.far, worst.inside))
	check(worst.full <= 3000 and worst.lite <= 1200 and worst.far <= 200, "every building is in its triangles from the street")
	check(worst.inside <= 7000, "and from the inside", worst.inside)
	-- (the homes: tests/homes_check, tests/home_plans_check)
	print("living at home")
	local life = { id = "h1", age = 30, money = 100, alive = true, flags = {}, stats = {}, gear = { weapon = "w_x" }, estate = nil,
		relations = { { id = 1, name = "Bo", kind = "partner", alive = true, bond = 60, age = 31 }, { id = 2, name = "Kit", kind = "child", alive = true, bond = 70, age = 6 }, { id = 3, name = "Ada", kind = "rival", alive = true, bond = 40, age = 30 }, { id = 4, name = "Gran", kind = "mother", alive = false, bond = 90, age = 80 } } }
	check(P.home(life).tier == 0 and P.spotsIn("home", 0) == 1, "a rented room: one set spot")
	check(P.showing(life, "home")[1] == "w_x", "your weapon hangs there by itself")
	P.trophy(life, "stone_king")
	life.home = { id = "home_officetel" }
	local on = P.showing(life, "home")
	check(on[1] == "w_x" and on[2] == "t_stone_king" and on[3] == nil, "then the bosses you beat")
	check(P.wakeInGate(life) == nil, "no sleep, no head start")
	P.sleep(life)
	P.sleep(life)
	local rest = P.wakeInGate(life)
	check(rest and rest.dmg == P.lives(life).dmg and rest.seconds == P.lives(life).minutes * 60 and P.wakeInGate(life) == nil, "one night, one Gate, as good as the home it was slept in")
	-- (each home up is better to live in than the last, and doing it up is worth something in any)
	do
		local was = P.lives({ flags = {} })
		check(was.dmg == 1.05 and was.minutes == 3 and was.bond == 0, "a rented room: a good night, nothing more")
		for _, id in HomeDefs.order do
			local x = P.lives({ flags = {} }, id)
			check(x.dmg >= was.dmg and x.minutes >= was.minutes and x.bond >= was.bond and x.train >= was.train and x.storage > was.storage and x.dmg <= 1.1, id .. ": better to live in than the one before", x.dmg)
			was = x
		end
		for f = 1, #P.FINISH do
			local a, b = P.lives({ flags = {} }, nil, f - 1), P.lives({ flags = {} }, nil, f)
			check(b.bond > a.bond and b.minutes > a.minutes, "done up, step " .. f .. ": closer, and a longer rest")
		end
	end
	-- (the year brings what the page says, in a rented room as much as in a house)
	do
		local function year(home: string?, finish: number): any
			local l: any = { id = "y1", age = 30, money = 1000, alive = true, flags = {}, stats = { strength = 20, vitality = 50 }, estate = { finish = finish }, home = if home then { id = home } else nil,
				relations = { { id = 1, name = "Bo", kind = "partner", alive = true, bond = 40, age = 31 } } }
			A.year({ statCap = function() return 100 end, push = function() end, maxHealthOf = function() return 100 end, vital = "vitality" }, l, {})
			return l
		end
		check(year(nil, 0).relations[1].bond == 40, "a rented room as it was let: nobody grows closer for it")
		check(year(nil, 2).relations[1].bond == 42, "a rented room done up: closer every year")
		local big = year("home_estate", 3)
		check(big.relations[1].bond == 40 + P.lives(big).bond and big.stats.strength == 20 + P.lives(big).train, "the best home, done up: family and training, as its page says", big.relations[1].bond)
	end
	local at = P.atHome(life, 4)
	check(#at == 2 and at[1].name == "Bo" and at[2].name == "Kit", "your partner and your child are at home, a rival isn't")
	local _, _ = P.homeTalk(life, 1)
	P.homeTalk(life, 1)
	check(life.relations[1].bond == 63, "an hour together, once a year", life.relations[1].bond)
	check(P.homeTalk(life, 99) == nil, "nobody there: nothing")
	local text = P.party(life)
	check(text ~= nil and life.money == 95 and life.relations[1].bond == 67 and life.relations[3].bond == 40, "a party: everybody but your rival", life.money)
	check(P.party(life) == nil and life.money == 95, "one a year")
	life.age, life.money = 31, 0
	check(P.party(life) == nil, "and not without the money")
	local nx = P.nextHome(life)
	check(nx.home and nx.home.id == "home_apartment" and nx.home.pay < nx.home.price and nx.room == P.ROOMS[1], "the board says what comes next")
	life.home = { id = "home_estate" }
	check(P.nextHome(life).home == nil, "and nothing after the estate")
end

print("8. a guild's hall, lodge and watchtower")
do
	local GP = Loader.require(shared.Hunter.GuildPlace)
	check(GP.levelOf(0) == 1 and GP.levelOf(14) == 1 and GP.levelOf(15) == 2 and GP.levelOf(60) == 3 and GP.levelOf(9999) == 4 and select(2, GP.levelOf(9999)) == nil, "four levels, by what the guild has done")
	local worst = 0
	for _, kind in GP.KINDS do
		local before = 0
		for level = 1, 4 do
			for _, all in { false, true } do
				local tag = kind .. " " .. level .. (if all then " with its doors" else "")
				local plan = GP.build(nil, V3.new(0, 0, 0), kind, level, { crest = roblox.Color3.fromRGB(180, 60, 70), lodge = all, tower = all })
				local n = GP.triangles(plan.model)
				worst = math.max(worst, n)
				if n > 7000 then
					check(false, tag .. ": in its triangles", n)
				end
				if all then
					check(n > before, tag .. ": more in it than a level before", n .. " triangles, " .. before .. " before")
					before = n
				end
				-- plain boxes round everything
				local boxes, solid = {}, {}
				for _, d in plan.model:GetDescendants() do
					if d:IsA("BasePart") and not string.find(d.Name, "^View") then
						local s, cf = d.Size / 2, d.CFrame
						local p = cf.Position
						local e = V3.new(
							math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z,
							math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z,
							math.abs(cf.RightVector.Z) * s.X + math.abs(cf.UpVector.Z) * s.Y + math.abs(cf.LookVector.Z) * s.Z
						)
						local box = { p.X - e.X, p.X + e.X, p.Y - e.Y, p.Y + e.Y, p.Z - e.Z, p.Z + e.Z, name = d.Name, held = d.Name == "Floor" }
						table.insert(boxes, box)
						if d.CanCollide then
							table.insert(solid, box)
						end
					end
				end
				-- everything is held up by something
				local work = {}
				for _, x in boxes do
					if x.held then
						table.insert(work, x)
					end
				end
				while #work > 0 do
					local x = table.remove(work)
					for _, y in boxes do
						if not y.held and y[1] < x[2] + 0.16 and y[2] > x[1] - 0.16 and y[3] < x[4] + 0.16 and y[4] > x[3] - 0.16 and y[5] < x[6] + 0.16 and y[6] > x[5] - 0.16 then
							y.held = true
							table.insert(work, y)
						end
					end
				end
				local loose = {}
				for _, x in boxes do
					if not x.held then
						table.insert(loose, x.name)
					end
				end
				check(#loose == 0, tag .. ": nothing hangs in the air", table.concat(loose, ", "))
				-- a walk from the door: a stud at a time, up what a Hunter can step on
				local function stand(x: number, z: number, y: number): (number?, boolean)
					local top = nil
					for _, b in solid do
						if x > b[1] - 0.1 and x < b[2] + 0.1 and z > b[5] - 0.1 and z < b[6] + 0.1 and b[4] <= y + 1.6 and (top == nil or b[4] > top) then
							top = b[4]
						end
					end
					local feet = top or y
					for _, b in solid do
						if x > b[1] - 0.9 and x < b[2] + 0.9 and z > b[5] - 0.9 and z < b[6] + 0.9 and b[4] > feet + 1.6 and b[3] < feet + 5 then
							return nil, true
						end
					end
					return top, false
				end
				local at = plan.spawn.Position
				local queue, seen, reach, gap = { { math.round(at.X), math.round(at.Z), 0 } }, {}, {}, nil
				check(stand(queue[1][1], queue[1][2], 0) == 0, tag .. ": you come in on a clear floor")
				while #queue > 0 do
					local q = table.remove(queue)
					for _, m in { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
						local x, z = q[1] + m[1], q[2] + m[2]
						local y, shut = stand(x, z, q[3])
						if y then
							local key = x .. "," .. z .. "," .. math.floor(y * 2 + 0.5)
							if not seen[key] then
								seen[key] = true
								table.insert(reach, V3.new(x, y + 3, z))
								table.insert(queue, { x, z, y })
							end
						elseif not shut then
							gap = gap or string.format("at %d %d, %.1f up", x, z, q[3])
						end
					end
				end
				check(gap == nil, tag .. ": no gap to fall through", gap)
				local function near(part: any, far: number): boolean
					for _, r in reach do
						if (r - part.CFrame.Position).Magnitude <= far then
							return true
						end
					end
					return false
				end
				check(near(plan.door, 6), tag .. ": you can walk back to the front door")
				for _, d in plan.side do
					check(near(d.host, 6), tag .. ": and to the door to the " .. d.to)
				end
				check(#plan.side == (if all then (if kind == "lodge" then 2 else 1) else (if kind == "hall" then 0 else 1)), tag .. ": a door to each of the guild's other places", #plan.side)
				if kind == "lodge" then
					check(plan.refinery and near(plan.refinery, 5), tag .. ": you can work the still")
				elseif kind == "tower" then
					check(plan.board and near(plan.board, 7), tag .. ": you can stand at the war table")
				end
				if kind ~= "hall" then
					local up = false
					for _, r in reach do
						up = up or r.Y > 13
					end
					check(up, tag .. ": the stairs lead up")
				end
				for _, who in plan.staff do
					local p = who.cf.Position
					local y, shut = stand(p.X, p.Z, p.Y)
					check(y ~= nil and math.abs(y - p.Y) < 0.3 and not shut and near({ CFrame = CF.new(p.X, p.Y + 3, p.Z) }, 6), tag .. ": " .. who.name .. " has room to stand", y)
				end
				check(plan.plate and #plan.flags >= 2 and (kind ~= "hall" or plan.deeds ~= nil), tag .. ": somewhere for its logo, its name and its deeds")
			end
		end
	end
	print("        most triangles: " .. worst)
	check(worst <= 7000, "every one of them is in its triangles", worst)
end
print("8b. the halls of the guilds of the world: what they hunt on the walls, and room for their people")
do
	local GP = Loader.require(shared.Hunter.GuildPlace)
	local G = Loader.require(shared.Games.BitLeveling.Guilds)
	local Doors = Loader.require(server.HunterLive.GuildDoors)
	local most, bad, n = 0, {}, 0
	for _, g in G.list do
		if G.people.turf(g) then
			n += 1
			local level = Doors.TIER_LEVEL[g.tier]
			local plan = GP.build(nil, V3.new(0, 0, 0), "hall", level, { crest = roblox.Color3.fromRGB(180, 60, 70), hunts = g.specialty })
			local t = GP.triangles(plan.model)
			most = math.max(most, t)
			local plates, solid = 0, {}
			for _, p in plan.model:GetDescendants() do
				if p:IsA("BasePart") then
					plates += if p.Name == "TrophyPlate" and p.CFrame.Position.Z < 3 - (18 + level * 2) then 1 else 0 -- (on the end wall)
					if p.CanCollide then
						table.insert(solid, p)
					end
				end
			end
			-- (is there room for a body on this spot: nothing solid between the knee and the head)
			local function room(at: Vector3): boolean
				for _, p in solid do
					for _, y in { 1.4, 3, 5 } do
						local l = p.CFrame:PointToObjectSpace(at + V3.new(0, y, 0))
						if math.abs(l.X) < p.Size.X / 2 + 0.7 and math.abs(l.Y) < p.Size.Y / 2 and math.abs(l.Z) < p.Size.Z / 2 + 0.7 then
							return false
						end
					end
				end
				return true
			end
			local shut = {}
			for _, lane in plan.lanes or {} do
				for k = 1, #lane - 1 do
					for f = 0, 1, 0.05 do
						local at = lane[k].Position:Lerp(lane[k + 1].Position, f)
						if not room(at) then
							shut[#shut + 1] = string.format("lane at %.0f %.0f", at.X, at.Z)
						end
					end
				end
			end
			for what, cf in { train = plan.train or false, post = plan.post or false } do
				if not cf or not room(cf.Position) then
					table.insert(shut, what)
				end
			end
			if plates ~= 2 or t > 7000 or #shut > 0 or #(plan.lanes or {}) ~= 2 then
				table.insert(bad, string.format("%s: %d pieces, %d triangles, %s", g.id, plates, t, table.concat(shut, " ")))
			end
		end
	end
	check(n == 31 and #bad == 0, string.format("%d halls: both pieces up, at most %d triangles, and nothing in the way of who trains, walks or waits by the door", n, most), table.concat(bad, " | "))
end

if fails > 0 then
	print(string.format("\nproperty_check: %d FAILED", fails))
	process.exit(1)
end
print("\nproperty_check: all held")
