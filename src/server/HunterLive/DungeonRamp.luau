--[[
	THE RAMP TO THE BOSS (every tower: the "climb" layout; server/HunterLive/DungeonShow has it as its seventh).

	A tower's halls lie on top of each other and a long ramp runs up the outside from one to the next. It was fifteen
	seconds of running through the dark. Now the last of them, up to the boss, has something coming the other way:
	round stones roll down it, one lane at a time. The lane is red first, another lane is always free, and rows of coins
	lie now in this lane and now in that one: get them all, if you dare.

		Ramp.LANES, Ramp.TUNE
		Ramp.lanes(ramp) -> { up, right, len, x = { left, middle, right } }     ramp: { foot, top, width } of a hall's layout
		Ramp.next(was, mine, n, rank, roll) -> { lane }     which lanes the next stones take. was: those of the ones before
		                                                    them; the two together always leave one lane free
		Ramp.install(X, K) -> { place, build, tick }        X: DungeonShow's hands; K: { part, lamp, people, cue, v3t }

	THE RULES: a stone costs a share of a Hunter's Health (the next one half as much) and never the last of it; a dash or a guard helps against it as
	against any blow. Nobody has to stop: whoever runs up the coins is never touched. They stop when somebody is up.
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local CYL = Enum.PartType.Cylinder

local Ramp = {}
Ramp.LANES = 3
Ramp.TUNE = {
	r = 3.4, speed = 32, warn = 1.4, past = 9, -- (past: how far it rolls on over the landing before it breaks)
	every = { 2.1, 1.9, 1.7, 1.55, 1.4, 1.3 }, -- (by the Gate's rank, E to S: seconds from one to the next)
	two = { 0, 0, 0.3, 0.4, 0.5, 0.6 }, -- (how often two come side by side)
	most = { 0.08, 0.09, 0.1, 0.12, 0.13, 0.14 }, -- (the share of anybody's Health one costs)
	stop = 0.72, full = 18, -- (nobody new comes once the first Hunter is this far up; and never more than this many)
	coin = 4.4, coins = 4, mend = 0.015, mana = 3,
}
Ramp.LINE = "Stones! Get out of the red lane."
Ramp.GOLD = rgb(255, 208, 92)

function Ramp.lanes(ramp: any): any
	local way = ramp.top - ramp.foot
	local up = way.Unit
	local right = up:Cross(V3(0, 1, 0)).Unit
	local w = ramp.width / Ramp.LANES
	return { up = up, right = right, len = way.Magnitude, w = w, x = { -w, 0, w } }
end

-- (roll: () -> 0..1. mine: the lane of whoever is first. The first stone comes down that very lane, so that what a red
-- lane means is learned once and for all; after it, two in three do. With the ones before them they never shut all
-- three: from A-rank up they come so close behind each other that nobody could have been anywhere)
function Ramp.next(was: { number }?, mine: number, n: number, rank: number, roll: () -> number): { number }
	local T = Ramp.TUNE
	local before = was or {}
	local lane = mine
	if n > 0 and (roll() > 0.66 or before[1] == mine and roll() > 0.5) then
		lane = math.floor(roll() * Ramp.LANES) % Ramp.LANES + 1
	end
	if #before > 1 and not table.find(before, lane) then
		lane = before[if roll() < 0.5 then 1 else 2]
	end
	local out = { lane }
	if n > 1 and roll() < (T.two[rank] or 0) then
		local other = (lane + (if roll() < 0.5 then 0 else 1)) % Ramp.LANES + 1
		for _, b in before do
			if b ~= lane then
				other = b
			end
		end
		out[2] = other
	end
	return out
end

function Ramp.install(X: any, K: any): any
	local T = Ramp.TUNE
	local G = {}
	local function rankOf(inst: any): number
		return math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)
	end
	function G.place(inst: any): (any?, string?)
		local all = {}
		for i = 1, #inst.rooms - 1 do
			local r = inst.rooms[i]
			if r.layout and r.layout.ramp then
				table.insert(all, { room = r, at = i, ramp = r.layout.ramp, w = Ramp.lanes(r.layout.ramp) })
			end
		end
		local last = all[#all]
		if not last then
			return nil, "no ramp in it"
		end
		return { room = last.room, at = last.at, ramp = last.ramp, w = last.w, n = 0, all = all }
	end
	-- (the coins: a row in one lane, a row in the next, and so on up. On the other ramps of the tower fewer of them)
	function G.build(inst: any, s: any)
		s.coins = {}
		for z, r in s.all do
			local w = r.w
			local main = r.room == s.room
			for q = 1, if main then 3 else 2 do
				local lane = if q == 2 and main then 2 elseif (inst.id + z + (if q == 1 then 0 else 1)) % 2 == 0 then 1 else 3
				local from = w.len * (if main then 0.16 + (q - 1) * 0.27 else 0.22 + (q - 1) * 0.36)
				local first = nil
				for k = 1, if main then T.coins else 3 do
					local at = r.ramp.foot + w.up * (from + (k - 1) * 6) + w.right * w.x[lane] + V3(0, 3, 0)
					local face = CFrame.new(at) * CFrame.lookAt(V3(0, 0, 0), V3(w.up.X, 0, w.up.Z)).Rotation * CFrame.Angles(0, math.pi / 2, 0)
					local coin = K.part(inst, "RampCoin", V3(0.5, 2.2, 2.2), face, Ramp.GOLD, M.Foil, { shape = CYL })
					local rim = K.part(inst, "RampCoinRim", V3(0.4, 2.7, 2.7), face, rgb(196, 138, 44), M.Metal, { shape = CYL })
					first = first or coin
					table.insert(s.coins, { at = at, parts = { coin, rim }, ramp = z })
				end
				if first then
					K.lamp(first, Ramp.GOLD, 16, 1.1)
				end
			end
		end
		s.of, s.has = #s.coins, 0
	end
	local function coins(inst: any, s: any, here: { any })
		for z, r in s.all do
			-- (its hall is won, somebody is on the way there: they begin to turn)
			if not r.told and (r.room.state == "cleared" or r.room.state == "skipped") then
				r.told = true
				K.cue(inst, "penny", { at = K.v3t(r.ramp.foot + r.w.up * r.w.len / 2), reach = r.w.len / 2 + 20, k = z, n = 0, of = s.of, list = true })
			end
		end
		for _, c in s.coins or {} do
			for _, p in if c.got then {} else here do
				if not c.got and (p.at - c.at).Magnitude < T.coin then
					c.got = true
					s.has += 1
					for _, q in c.parts do
						q:Destroy()
					end
					if X.mend then
						pcall(X.mend, inst, p.player, T.mend, T.mana)
					end
					K.cue(inst, "penny", { at = K.v3t(c.at), n = s.has, of = s.of })
				end
			end
		end
	end
	-- (where somebody is on it: how far up, how far to the side; nil when they are not on it at all)
	function G.on(s: any, p: Vector3): (number?, number)
		local off = p - s.ramp.foot
		local along, side = off:Dot(s.w.up), off:Dot(s.w.right)
		local above = p.Y - (s.ramp.foot.Y + math.clamp(along / s.w.len, 0, 1) * (s.ramp.top.Y - s.ramp.foot.Y))
		if math.abs(side) > s.ramp.width / 2 + 1 or along < -T.past - 6 or along > s.w.len + 8 or above < -4 or above > 16 then
			return nil, side
		end
		return along, side
	end
	local function hit(inst: any, s: any, z: any, was: number, now: number, here: { any })
		for _, p in here do
			-- (from its last step to this one, and theirs: neither runs through the other between two looks)
			local along = p.along
			if along and not z.struck[p.player] and math.abs(p.side - s.w.x[z.lane]) < T.r + 0.7 and along < was + 2.4 and along > now - 2.4 and p.above < T.r * 2 then
				z.struck[p.player] = true
				-- (each one that hits the same Hunter costs them half of what the last one did: a bad run up is a bad run
				-- up, and never the end of a Gate that is already won)
				s.hits = s.hits or {}
				local had = s.hits[p.player] or 0
				s.hits[p.player] = had + 1
				X.knock(inst, p.player, math.max(0.01, T.most[rankOf(inst)] / 2 ^ had))
				K.cue(inst, "bump", { at = K.v3t(p.at) })
			end
		end
	end
	function G.tick(inst: any, s: any, now: number, _dt: number)
		local here = K.people(inst)
		coins(inst, s, here)
		if s.room.state ~= "cleared" and s.room.state ~= "skipped" then
			return
		end
		local first: any, far = nil, false
		for _, p in here do
			p.along, p.side = G.on(s, p.at)
			if p.along then
				p.above = p.at.Y - (s.ramp.foot.Y + math.clamp(p.along / s.w.len, 0, 1) * (s.ramp.top.Y - s.ramp.foot.Y)) - 3
				first = if first == nil or p.along > first.along then p else first
				far = far or p.along > s.w.len * T.stop
			end
		end
		-- (whoever got up is up: what still rolls is let go, and no more of them come)
		local next_ = inst.rooms[s.at + 1]
		if next_ and next_.state == "active" then
			s.over = true
		end
		if first and not s.over then
			if not s.since then
				s.since, s.due = now, now
				X.say(inst, Ramp.LINE, "bad")
			end
			if far or s.n >= T.full then
				s.over = true
			elseif now >= s.due then
				local mine = math.clamp(math.floor((first.side + s.ramp.width / 2) / s.w.w) + 1, 1, Ramp.LANES)
				local lanes = Ramp.next(s.lanes, mine, s.n, rankOf(inst), math.random)
				s.lanes, s.stones = lanes, s.stones or {}
				for _, lane in lanes do
					s.n += 1
					local side = s.w.right * s.w.x[lane]
					local from, to = s.ramp.top + side - s.w.up * 1, s.ramp.foot + side
					local on = V3(-s.w.up.X, 0, -s.w.up.Z).Unit * T.past
					local secs = (s.w.len - 1) / T.speed
					table.insert(s.stones, { lane = lane, at = now + T.warn, secs = secs, last = s.w.len, struck = {} })
					K.cue(inst, "roll", { at = K.v3t(from), to = K.v3t(to), on = K.v3t(to + on), wait = T.warn, secs = secs, more = T.past / T.speed, r = T.r, w = s.w.w - 0.8, k = s.n })
				end
				s.due = now + T.every[rankOf(inst)] * (if s.n == 1 then 1.5 else 1)
			end
		end
		for k = #(s.stones or {}), 1, -1 do
			local z = s.stones[k]
			if now >= z.at then
				local to = s.w.len - 1 - (now - z.at) * T.speed
				hit(inst, s, z, z.last, to, here)
				z.last = to
				if to < -T.past then
					table.remove(s.stones, k)
				end
			end
		end
		if s.over and #(s.stones or {}) == 0 then
			s.done = next_ == nil or next_.state == "active" or next_.state == "cleared"
		end
	end
	return G
end

return Ramp
