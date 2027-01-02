--[[
	THE STABLE, on the server (Hunter/Rides.STABLE; the window: client/UI/StableUI). One list of everything a
	life can ride, one press to buy it, and it stands under you at once.
		hwStable { op = "list" }            -> { ok, stable = view }
		hwStable { op = "buy", id = id }    pays, and calls it (out in the city, with room for it)
		hwStable { op = "call", id = id }   the one you ride from now on; again: off it
	view: { level, class, mage, walking, money, on (what is ridden now), beasts = rows, rides = rows }
	row:  { id, kind = "beast"|"ride", name, line, speed, leap, great, price, cost, mine, free, why, on, afford }
	What is paid, what counts as room and what a ride does are the same rules the keys V and H go by.
]]
local Money = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Engine"):WaitForChild("Money"))

return function(e: any): any
	local Rides, S, sim, Up = e.Rides, e.S, e.sim, e.Up
	local Stable = {}

	local function whoIs(session: any): (string?, number, number)
		return if Up then Up.classKey(session) else nil, e.levelOf(session), if Up then Up.tierOf(session) else 0
	end

	function Stable.view(player: Player, session: any): any
		local life = e.lifeOf(session)
		if not life then
			return nil
		end
		local class, level, tier = whoIs(session)
		local mine = Rides.mine(class, level, tier, life.flags)
		local now = if Up and Up.beast then Up.beast(session) else nil
		local held = life.gear and life.gear.ride
		local currency = sim.pack.meta and sim.pack.meta.currency
		local view: any = { level = level, class = class, mage = class ~= nil and Rides.CLASS[class] == nil, walking = e.walking[player] ~= nil, money = life.money, purse = Money.say(life.money, currency), on = if now then now.id else held, beasts = {}, rides = {} }
		local two = Rides.CLASS[class or ""]
		for _, b in if view.mage then {} else Rides.STABLE do -- (a Mage flies: wheels only)
			local g = Rides.going(b.id, level, tier)
			table.insert(view.beasts, {
				id = b.id, kind = "beast", name = b.name, line = b.line, design = g.design, speed = g.speed, leap = g.leap, great = b.great == true, won = b.won ~= nil,
				price = b.price, cost = Money.say(b.price, currency), short = Money.short(b.price), mine = mine[b.id] ~= nil, free = mine[b.id] == "class",
				why = if mine[b.id] then nil else Rides.whyNot(b.id, class, level, tier, life.flags), on = now ~= nil and now.id == b.id, afford = life.money >= b.price,
				gift = if not mine[b.id] and two then (if two[1].id == b.id then Rides.FIRST elseif two[2].id == b.id then Rides.GREAT else nil) else nil, -- (its class's own: for nothing at that level)
			})
		end
		local owned = {}
		for _, x in Rides.owned(sim, life) do
			owned[x.id] = true
		end
		for id, d in sim.pack.gear or {} do
			if type(d) == "table" and d.slot == "ride" and (Rides.MODELS[id] or owned[id]) and not (d.unique and not owned[id]) then
				local price = if sim.priceFor then sim:priceFor(life, d.price or 0, "ride") else d.price or 0
				table.insert(view.rides, {
					id = id, kind = "ride", name = d.name, line = d.desc, design = Rides.MODELS[id], speed = tonumber(d.citySpeed) or 1, price = price, short = Money.short(price), cost = Money.say(price, currency),
					mine = owned[id] == true, why = if not owned[id] and d.minAge and (life.age or 0) < d.minAge then "Age " .. d.minAge .. "+" else nil,
					on = held == id, afford = life.money >= price,
				})
			end
		end
		table.sort(view.rides, function(a, b)
			return if a.price ~= b.price then a.price < b.price else a.id < b.id
		end)
		return view
	end

	-- out in the street with room for it?
	local function noRoom(player: Player): string?
		local w = e.walking[player]
		if not w or not player.Character then
			return "Go out into the city to ride."
		elseif w.dungeon or e.inArena(player) then
			return "No room for it in here."
		end
		return if Up and Up.noBeast then Up.noBeast(player) else nil
	end

	-- onto it (whatever they sat on before goes home first)
	local function call(player: Player, session: any, life: any, id: string, beast: boolean): any
		local no = noRoom(player)
		if beast then
			life.flags.beastPick, life.flags.rideKind = id, "beast"
			if no then
				return { ok = true, riding = false, toast = no .. " It waits for you." }
			end
			if Up.beast(session) then
				Up.getOff(player, session)
			end
			Rides.putAway(life)
			e.rideNow(player, session)
			return Up.callBeast(player, session)
		end
		life.flags.ridePick, life.flags.rideKind = id, "ride"
		if Up and Up.getOff then
			Up.getOff(player, session)
		end
		if not Rides.hold(sim, life, id) then
			return { ok = false, error = "You don't have that one." }
		end
		e.rideNow(player, session)
		local d = sim.pack.gear[id]
		return { ok = true, riding = no == nil, name = d.name, toast = if no then no .. " It waits for you." else "Riding: " .. d.name .. "." }
	end

	local function answer(player: Player, session: any, res: any, report: any?): any
		local out = if S.lifeResponse then S.lifeResponse(session, report) else {}
		for k, v in res do
			out[k] = v
		end
		out.stable = Stable.view(player, session)
		pcall(function()
			S.saveSoon(player)
		end)
		return out
	end

	local last: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	function Stable.ask(player: Player, session: any, payload: any): any
		local life = e.lifeOf(session)
		if not life or not life.alive then
			return { ok = false, error = "Start a life first." }
		end
		local op = type(payload) == "table" and payload.op or "list"
		if op == "list" then
			return { ok = true, stable = Stable.view(player, session) }
		end
		local id = payload.id
		if type(id) ~= "string" or (op ~= "buy" and op ~= "call") then
			return { ok = false, error = "Bad request." }
		end
		if os.clock() - (last[player] or 0) < 0.4 then
			return { ok = false }
		end
		last[player] = os.clock()
		life.flags = life.flags or {}
		local class, level, tier = whoIs(session)
		local b = Rides.beast(id)
		if op == "call" then
			local on = if b then Up and Up.beast(session) and Up.beast(session).id == id else life.gear and life.gear.ride == id
			if on then
				if b then
					Up.getOff(player, session)
				else
					Rides.putAway(life)
					e.rideNow(player, session)
				end
				return answer(player, session, { ok = true, riding = false })
			end
			if b and not Rides.mine(class, level, tier, life.flags)[id] then
				return { ok = false, error = "You don't have that one." }
			end
			return answer(player, session, call(player, session, life, id, b ~= nil))
		end
		-- bought: paid once, and there it stands (what is won has a reason of its own until it is: whyNot)
		if b then
			local why = Rides.whyNot(id, class, level, tier, life.flags)
			if why then
				return { ok = false, error = why }
			end
			if life.money < b.price then
				return { ok = false, error = "Needs " .. Money.say(b.price, sim.pack.meta.currency) .. "." }
			end
			life.money -= b.price
			life.flags["beast_" .. id] = true
			local res = call(player, session, life, id, true)
			res.ok, res.error, res.bought = true, nil, id
			res.toast = "The " .. b.name .. " is yours. Press MOUNT to ride it, or V on a keyboard."
			return answer(player, session, res)
		end
		local d = sim.pack.gear and sim.pack.gear[id]
		if type(d) ~= "table" or d.slot ~= "ride" then
			return { ok = false, error = "That isn't sold here." }
		end
		local report, why = sim:buyGear(life, id)
		if not report then
			return { ok = false, error = tostring(why or "Not now.") }
		end
		-- (bought, it goes on; the engine may have put it in the stash)
		local res = call(player, session, life, id, false)
		res.ok, res.error, res.bought = true, nil, id
		res.toast = "The " .. d.name .. " is yours. Call it with H."
		return answer(player, session, res, report)
	end

	return Stable
end
