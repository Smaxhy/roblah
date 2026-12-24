--[[
	WHO COMES OUT TOGETHER (server/HunterLive/Dungeon packOf): the same place's monsters stand in
	different line-ups from hall to hall and from Gate to Gate, so a place you know still has to be
	read. Pure: kinds in, kinds out.

		Lineups.of(kinds, defs, support)       the line-ups a roster can make (three at the very least):
		                                       { { id, name, pattern } }
		Lineups.pick(kinds, defs, n, turn, seed, support)   n kinds in the turn-th of them, and its id

	Who stands where goes by how a kind fights (Hunter/Monsters `beh`):
	  front  melee, brute        small  swarm            fast  fliers, burrowers, ambushers
	  far    ranged, caster      help   healer, summoner, leader (never more than one leader in five)
]]
local Lineups = {}

local ROLE = {
	melee = "front", brute = "front", charger = "front", swarm = "small", flier = "fast", burrower = "fast", ambusher = "fast",
	ranged = "far", caster = "far", healer = "help", summoner = "help", leader = "help",
}
Lineups.ROLE = ROLE
-- needs: the roles it can't do without; pattern: who, over and over; when a role has nobody, `or` it
local LINES = {
	{ id = "swarm", name = "A swarm", needs = { "small" }, pattern = { "small", "small", "small", "front", "small", "far" } },
	{ id = "wall", name = "A shield wall", needs = { "front", "far" }, pattern = { "front", "front", "far", "front", "help" } },
	{ id = "hunters", name = "A hunting party", needs = { "fast" }, pattern = { "fast", "front", "fast", "far" } },
	{ id = "battery", name = "A firing line", needs = { "far" }, pattern = { "far", "front", "far", "small", "far" } },
	{ id = "court", name = "A leader and its guard", needs = { "help" }, pattern = { "help", "front", "front", "small", "far" } },
}
local INSTEAD = { front = { "small", "fast" }, small = { "front", "fast" }, fast = { "front", "small" }, far = { "front", "small", "fast" }, help = { "far", "front", "small" } }

local function roles(kinds: { string }, defs: any, support: boolean?): any
	local by: any = { front = {}, small = {}, fast = {}, far = {}, help = {} }
	for _, k in kinds do
		local d = defs[k]
		local role = d and ROLE[d.beh] or "front"
		-- (an E-rank Gate has nobody hanging back: Dungeon's SUPPORT is 0 there)
		if support ~= false or (role ~= "far" and role ~= "help") then
			table.insert(by[role], k)
		end
	end
	return by
end

function Lineups.of(kinds: { string }, defs: any, support: boolean?): { any }
	local by = roles(kinds, defs, support)
	local out = {}
	for _, l in LINES do
		local ok = true
		for _, r in l.needs do
			ok = ok and #by[r] > 0
		end
		if ok then
			table.insert(out, l)
		end
	end
	-- (a small roster: its own kinds two and two, another pair each time)
	local all = {}
	for _, r in { "front", "small", "fast", "far", "help" } do
		for _, k in by[r] do
			table.insert(all, k)
		end
	end
	if #all == 0 then
		all = table.clone(kinds)
	end
	local i = 1
	while #out < 4 and i <= #all do
		local a, b, c = all[i], all[i % #all + 1], all[(i + 1) % #all + 1]
		table.insert(out, { id = "pair" .. i, name = "Two kinds together", own = { a, a, b, a, c } })
		i += 1
	end
	return out
end

function Lineups.pick(kinds: { string }, defs: any, n: number, turn: number, seed: number, support: boolean?): ({ string }, string?)
	if #kinds == 0 then
		return {}, nil
	end
	local list = Lineups.of(kinds, defs, support)
	local l = list[(turn - 1) % #list + 1]
	local out = {}
	if l.own then
		for i = 1, n do
			out[i] = l.own[(i - 1) % #l.own + 1]
		end
		return out, l.id
	end
	local by = roles(kinds, defs, support)
	local taken: { [string]: number } = {}
	local leaders = 0
	for i = 1, n do
		local want = l.pattern[(i - 1) % #l.pattern + 1]
		local pool = by[want]
		if #pool == 0 then
			for _, r in INSTEAD[want] do
				if #by[r] > 0 then
					want, pool = r, by[r]
					break
				end
			end
		end
		-- (two of a kind before the next one of the same role)
		local t = taken[want] or 0
		taken[want] = t + 1
		local k = pool[(seed + math.floor(t / 2)) % #pool + 1]
		if defs[k] and defs[k].beh == "leader" then
			if leaders * 5 >= i then
				-- (one leader is enough: the next in line stands in for it)
				local sub = nil
				for _, r in { "front", "small", "far", "fast" } do
					if #by[r] > 0 then
						sub = by[r][(seed + i) % #by[r] + 1]
						break
					end
				end
				k = sub or k
			else
				leaders += 1
			end
		end
		out[i] = k
	end
	return out, l.id
end

return Lineups
