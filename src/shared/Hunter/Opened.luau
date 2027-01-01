--[[
	WHAT CAME OUT OF IT (BitLeveling, pure): a chest, a weapon box, a crystal, a gift. Nothing is added
	up from messages: what the life has before is written down and taken off what it has after, so the
	pop-up names exactly what the bag got (server/Opened makes it, client/UI/ChestPop draws it). A whole
	Gate is counted the same way (server/HunterLive/ClearHaul).

		Opened.have(life) -> what they have now
		Opened.over(a, b, gearOf) -> what `b` has over `a`: { money, crystals, items = { gearId },
		    list = { { kind = "item"|"core"|"part", id?, name, rank?, n } } }, the best first
		Opened.judge(sim, life, id, had) -> line, better, on     what a thing is and whether it beats
		    what was worn before it came, in one line; on: it's worn already
		Opened.mark(sim, life, list, had, best?)   judge's three for every thing in a list, on the thing
		    itself, with its stars and whether it's worn (wear). best: of two for one place only the
		    stronger one keeps `better` (a list that stays up while you put things on)
		Opened.card(sim, life, had, o) -> the pop-up. o: { title, what?, rank?, shards?, potions?, sold? = { gearId } }
		    { title, what, rank, money, crystals, shards, potions, list }   (list: each with stars?, shiny?,
		    line?, better?, wear?, sold?)
		Opened.join(a, b) -> a        two of them in a row are one
		Opened.first(card) -> thing   the one to show big: { kind = "item"|"core"|"part"|"crystals"|"money"|..., ... }
]]
local Hunter = script.Parent
local Forge = require(Hunter:WaitForChild("Forge")) :: any
local Weapons = require(Hunter:WaitForChild("Weapons")) :: any

local Opened = {}
local LETTER = { "E", "D", "C", "B", "A", "S" }
Opened.LETTERS = LETTER
-- (the craft bench's parts have names of their own: Games/BitLeveling/Crafting gives them)
Opened.PARTS = { frames = "Frame", lenses = "Lens" } :: { [string]: string }

function Opened.have(life: any): any
	local items: { [string]: number } = {}
	for _, bag in { life.stash or {}, life.wardrobe or {}, life.gear or {} } do
		if type(bag) == "table" then
			for _, id in bag do
				if type(id) == "string" then
					items[id] = (items[id] or 0) + 1
				end
			end
		end
	end
	local mats = Forge.mats(life)
	local parts: { [string]: number } = { frames = tonumber(mats.frames) or 0, lenses = tonumber(mats.lenses) or 0 }
	for id, n in (if type(mats.parts) == "table" then mats.parts else {}) :: any do
		parts[tostring(id)] = tonumber(n) or 0
	end
	-- (scrolls are kept by themselves: counted here as "scroll:<id>", so a pop-up can name one)
	for id, n in (if type(life.scrolls) == "table" then life.scrolls else {}) :: any do
		parts["scroll:" .. tostring(id)] = tonumber(n) or 0
	end
	return {
		life = life.id or life, money = tonumber(life.money) or 0, crystals = tonumber(mats.crystals) or 0, items = items,
		cores = table.clone(mats.cores), parts = parts, gear = if type(life.gear) == "table" then table.clone(life.gear) else {},
	}
end

function Opened.over(a: any, b: any, gearOf: ((string) -> any)?): any
	local items, list = {}, {}
	for id, n in b.items do
		local more = n - (a.items[id] or 0)
		for _ = 1, more do
			table.insert(items, id)
		end
		if more > 0 then
			local ok, def = pcall(gearOf or function(): any
				return nil
			end, id)
			def = if ok and type(def) == "table" then def else {}
			local r = (def.weapon and def.weapon.grade) or (def.wearable and def.wearable.grade) or string.match(id, "^vault_%a+(%d)$")
			table.insert(list, { kind = "item", id = id, name = tostring(def.name or id), rank = tonumber(r), n = more })
		end
	end
	table.sort(items)
	for r = 1, 6 do
		local more = (b.cores[r] or 0) - (a.cores[r] or 0)
		if more > 0 then
			table.insert(list, { kind = "core", name = LETTER[r] .. "-rank core", rank = r, n = more })
		end
	end
	for id, n in b.parts do
		local more = n - (a.parts[id] or 0)
		if more > 0 then
			table.insert(list, { kind = "part", name = Opened.PARTS[id] or id, n = more, line = if string.sub(id, 1, 7) == "scroll:" then "Read it from your bag, once." else nil })
		end
	end
	-- (the best of it first)
	table.sort(list, function(x, y)
		local p, q = (if x.kind == "item" then 10 else 0) + (x.rank or 0), (if y.kind == "item" then 10 else 0) + (y.rank or 0)
		return if p ~= q then p > q else x.name < y.name
	end)
	return { money = b.money - a.money, crystals = b.crystals - a.crystals, items = items, list = list }
end

function Opened.judge(sim: any, life: any, id: string, had: any): (string?, boolean?, boolean?)
	local gear = life.gear or {}
	local before = (had and had.gear) or gear
	local base, stars, shiny, list = Weapons.parse(id)
	if base and Weapons.byId[base] then
		local w = Weapons.byId[base]
		local fam = Weapons.FAMILIES[w.family]
		local what = string.format("%s %s", if w.over then Weapons.gradeWord(w) .. "-grade" else (LETTER[w.grade] or "E") .. "-rank", string.lower(fam and fam.name or "weapon")) .. (if w.place then ", only this kind of place has it" else "")
		if gear.weapon == id then
			return what .. ". It's in your hand now.", nil, true
		end
		local p = Weapons.shown(base, stars, shiny, list)
		local wb, ws, wsh, wl = Weapons.parse(before.weapon)
		if not wb or not Weapons.byId[wb] then
			return string.format("%s. Power %s, and your hands are empty.", what, tostring(p)), true, nil
		end
		local d = p - Weapons.shown(wb, ws, wsh, wl)
		if d > 0 then
			return string.format("%s. Power %s, %s more than yours.", what, tostring(p), tostring(d)), true, nil
		end
		return string.format("%s. Power %s, %s.", what, tostring(p), if d == 0 then "the same as yours" else tostring(-d) .. " less than yours"), false, nil
	end
	local W = sim and sim.pack and sim.pack.wearables
	if W and W.isWearable(id) then
		local view = W.itemView(sim, life, id)
		local what = string.format("%s-rank, for your %s", tostring(view.grade or "E"), string.lower(tostring(view.kindName or "outfit")))
		for _, on in gear do
			if on == id then
				return what .. ". You're wearing it now.", nil, true
			end
		end
		if view.canWear == false then
			return what .. ". Not yet: " .. tostring(view.why or "you can't wear it") .. ".", nil, nil
		end
		-- (against the weaker of a pair, like the gear page)
		local Wearables = require(Hunter:WaitForChild("Wearables")) :: any
		local def, low, empty = Wearables.find(id), math.huge, false
		for _, s in Wearables.SLOTS do
			if s.kind == def.slot then
				local worn = Wearables.find(gear[s.id])
				empty = empty or worn == nil
				low = math.min(low, if worn then W.score(life, worn) else 0)
			end
		end
		if empty then
			return what .. ". You have nothing there yet.", true, nil
		end
		local better = W.score(life, def) > low + 0.05
		return what .. (if better then ". Better than what you wear." else ". What you wear is better."), better, nil
	end
	local def = sim and sim.pack and sim.pack.gear and sim.pack.gear[id]
	local slot = def and def.slot
	if slot then
		if gear[slot] == id then
			return "It's on you now.", nil, true
		end
		return if gear[slot] == nil then "You have nothing like it on yet." else "It's in your bag.", gear[slot] == nil, nil
	end
	return nil, nil, nil
end

-- (where it goes, and how strong it is there)
local function strength(sim: any, life: any, id: string): (string?, number)
	local base, stars, shiny, list = Weapons.parse(id)
	if base and Weapons.byId[base] then
		return "weapon", tonumber(Weapons.shown(base, stars, shiny, list)) or 0
	end
	local W = sim and sim.pack and sim.pack.wearables
	local def = W and W.find and W.find(id)
	if def then
		return def.slot, tonumber(W.score(life, def)) or 0
	end
	def = sim and sim.pack and sim.pack.gear and sim.pack.gear[id]
	return def and def.slot, 0
end

function Opened.mark(sim: any, life: any, list: { any }, had: any?, best: boolean?)
	local top: { [string]: any } = {}
	for _, it in list do
		if it.kind == "item" then
			local base, stars, shiny = Weapons.parse(it.id)
			if base then
				it.stars, it.shiny = stars, shiny == true or nil
			end
			if not it.sold then
				local ok, line, better, on = pcall(Opened.judge, sim, life, it.id, had)
				if ok then
					it.line, it.better, it.on = line, better == true or nil, on == true or nil
				end
				it.wear = sim and sim.pack and sim.pack.wearables and sim.pack.wearables.isWearable(it.id) or nil
				if best and it.better then
					local fine, slot, n = pcall(strength, sim, life, it.id)
					if fine and slot then
						local was = top[slot]
						if was and was.n >= n then
							it.better = nil
						else
							if was then
								was.it.better = nil
							end
							top[slot] = { it = it, n = n }
						end
					end
				end
			end
		elseif it.kind == "core" then
			it.line = "A monster's core, for the Forge."
		elseif it.kind == "part" then
			it.line = it.line or "For the Forge and the craft bench."
		end
	end
end

function Opened.card(sim: any, life: any, had: any, o: any): any
	local got = Opened.over(had, Opened.have(life), function(id: string): any
		return sim and sim.pack and sim.pack.gear and sim.pack.gear[id]
	end)
	local out: any = {
		title = tostring(o.title or "CHEST OPENED"), what = tostring(o.what or "chest"), rank = math.clamp(math.floor(tonumber(o.rank) or 1), 1, 6),
		money = math.max(0, got.money), crystals = math.max(0, got.crystals), shards = math.max(0, math.floor(tonumber(o.shards) or 0)),
		potions = math.max(0, math.floor(tonumber(o.potions) or 0)), list = got.list, n = 1,
	}
	-- (what a bag doesn't hold, said by whoever gave it: Hunter XP, a friend. { kind = "thing", name, n, line? })
	for _, it in o.more or {} do
		table.insert(out.list, it)
	end
	-- (one you have already, or with no room left for it, was sold on the spot: it's named all the same)
	for i = #(o.sold or {}), 1, -1 do
		local id = o.sold[i]
		local def = sim and sim.pack and sim.pack.gear and sim.pack.gear[id]
		local base = Weapons.parse(id)
		table.insert(out.list, 1, { kind = "item", id = id, name = tostring(def and def.name or id), rank = base and Weapons.byId[base] and Weapons.byId[base].grade or out.rank, n = 1, sold = true, line = "Sold on the spot: you have one, or your bag is full." })
	end
	Opened.mark(sim, life, out.list, had)
	return out
end

local NUMBERS = { "money", "crystals", "shards", "potions" }
function Opened.join(a: any, b: any): any
	for _, k in NUMBERS do
		a[k] = (a[k] or 0) + (b[k] or 0)
	end
	a.rank = math.max(a.rank or 1, b.rank or 1)
	a.n = (a.n or 1) + (b.n or 1)
	a.list = a.list or {}
	for _, it in b.list or {} do
		local at = nil
		for _, x in a.list do
			if x.kind == it.kind and x.name == it.name and x.sold == it.sold then
				at = x
			end
		end
		if at then
			at.n = (at.n or 1) + (it.n or 1)
		else
			table.insert(a.list, it)
		end
	end
	return a
end

-- (a thing you can wear before a core, a core before a part; the higher its rank and stars the better)
local KIND = { item = 1000, thing = 500, core = 100, part = 10 }
function Opened.worth(it: any): number
	return (KIND[it.kind] or 0) + (if it.sold then -400 else 0) + (tonumber(it.rank) or 1) * 20 + (tonumber(it.stars) or 0) * 6 + (if it.shiny then 12 else 0) + (if it.better then 3 else 0)
end
function Opened.first(card: any): any
	local best: any = nil
	for _, it in card.list or {} do
		if not best or Opened.worth(it) > Opened.worth(best) then
			best = it
		end
	end
	if best and (best.kind ~= "part" or ((card.money or 0) <= 0 and (card.crystals or 0) <= 0)) then
		return best
	end
	-- (nothing but money, or crystals: that is the thing, and it's shown big)
	for _, k in NUMBERS do
		if (card[k] or 0) > 0 then
			return { kind = k, n = card[k], rank = card.rank }
		end
	end
	return best or { kind = "nothing" }
end

return Opened
