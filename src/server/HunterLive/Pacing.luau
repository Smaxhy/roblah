--!strict
--[[
	WHEN AND WHERE THE LIVE CITY'S NEXT GATE OPENS (server/HunterLive: init's clock asks this)

	The city used to open a Gate every 150 to 320 seconds, evenly, three times in four beside
	someone walking. Gates don't keep a timetable. Now:

	  WHEN   quiet spells, then two close together. After a quiet spell the next Gate follows
	         close behind (burstGap seconds) one time in three (burst); after that comes another
	         quiet spell. The quiet spells are uneven (a gamma of shape `shape`, kept between
	         quiet[1] and quiet[2] times their average) and sized so that the average gap is
	         still the middle of `every`, shortened in a High-Danger world (x crisis) and by the
	         era (its Gate rate, Spec's eras: mult, kept within `era`).
	  WHERE  about one Gate in three (near) opens within nearRadius of someone walking the city;
	         the rest open away from everyone, which the HUD and the news then point the way to.
	         Places are weighted by their district and their kind at this hour of the city's day
	         (DISTRICT, PLACE: day, evening, night): the plaza and the stations in the day, the
	         harbor, the building sites and the park at night. And `spots` of them open on open
	         ground the map finds (Map.findSpot: a street between crossings, a path in the park,
	         the roof of a low building), not one of the fixed sites.

		local P = Pacing.new(cfg, rand)          -- cfg: Config.hunterLive.pacing (or nil: DEFAULTS)
		local gap, kind = Pacing.nextGap(P, { mode = "crisis", era = 1.15 })   -- kind "burst"/"quiet"
		local site = Pacing.pickSite(P, Map, { players = { Vector3 }, hour = 21.5, avoid = { Vector3 } })
		Pacing.oldGap(cfg, mode, rand)           -- the old even spread (for the record and tests)
		Pacing.meanGap(cfg, mode, era)           -- the average gap asked for
		Pacing.phase(hour) -> 1 day, 2 evening, 3 night

	Pure Luau, no services: tests/pacing_check simulates hours of it.
]]

local Pacing = {}

Pacing.DEFAULTS = {
	every = { 150, 320 }, -- the old even spread: its middle (235 s) is the average gap in a Normal world
	crisis = 0.55, -- a High-Danger world: the average gap times this
	era = { 0.8, 1.3 }, -- the era's Gate rate (Spec eras' mult), kept within this: the average gap / it
	burst = 0.35, -- after a quiet spell: the chance the next Gate follows close behind
	burstGap = { 25, 60 }, -- seconds, when it does
	shape = 2.5, -- the quiet spells' spread (a gamma's shape: lower is more uneven)
	quiet = { 0.4, 1.8 }, -- a quiet spell, times its average: at least, at most
	near = 0.35, -- the share of Gates that open near someone walking the city
	nearRadius = 520,
	spots = 0.35, -- the share that open on open ground the map finds, not a fixed site
	spotKinds = { street = 5, park = 2, rooftop = 2 },
	apart = 90, -- studs: never this close to a Gate already open
}

-- (by the hour of the city's day: 1 day 7-19, 2 evening 19-23, 3 night 23-7)
function Pacing.phase(hour: number?): number
	local h = (tonumber(hour) or 12) % 24
	if h >= 7 and h < 19 then
		return 1
	elseif h >= 19 and h < 23 then
		return 2
	end
	return 3
end
Pacing.PHASES = { "day", "evening", "night" }

-- a district's weight, day / evening / night (Map.DISTRICTS ids)
Pacing.DISTRICT = {
	downtown = { 1.4, 1.3, 0.8 },
	guild = { 0.8, 0.8, 0.7 }, -- (a Gate on the guilds' doorstep is closed before it's news)
	hillside = { 0.9, 1.1, 1.1 },
	market = { 1.3, 1.5, 0.7 },
	harbor = { 0.9, 0.9, 1.6 },
	river = { 1, 1.3, 1.2 },
	southbank = { 0.9, 1, 1.1 },
	park = { 1.1, 0.9, 1.4 },
	newtown = { 1, 0.8, 1.5 },
}
-- a kind of place's weight, day / evening / night (the engine's kinds; "rooftop" is a spot's)
Pacing.PLACE = {
	plaza = { 1.3, 1.2, 0.6 },
	street = { 1.2, 1.3, 0.9 },
	station = { 1.4, 1.1, 0.6 },
	parking = { 0.9, 1, 1.4 },
	construction = { 1.2, 0.8, 1.5 },
	park = { 1.1, 1, 1.3 },
	riverside = { 1, 1.3, 1.2 },
	residential = { 0.8, 1.2, 1.2 },
	industrial = { 0.9, 0.9, 1.6 },
	rooftop = { 0.8, 1.1, 1.4 },
}

local function cfgOf(cfg: any?): any
	local out = table.clone(Pacing.DEFAULTS)
	for k, v in (type(cfg) == "table" and cfg) or {} do
		out[k] = v
	end
	return out
end

function Pacing.new(cfg: any?, rand: (() -> number)?): any
	return { cfg = cfgOf(cfg), rand = rand or function()
		return math.random()
	end, lastBurst = true, near = 0, far = 0, spots = 0, n = 0 }
end

function Pacing.meanGap(cfg: any?, mode: string?, era: number?): number
	local c = cfgOf(cfg)
	local m = (c.every[1] + c.every[2]) / 2
	if mode == "crisis" then
		m *= c.crisis
	end
	return m / math.clamp(tonumber(era) or 1, c.era[1], c.era[2])
end

-- the old clock: evenly between every[1] and every[2] (x crisis in High-Danger)
function Pacing.oldGap(cfg: any?, mode: string?, rand: (() -> number)?): number
	local c = cfgOf(cfg)
	local lo, hi = c.every[1], c.every[2]
	if mode == "crisis" then
		lo, hi = lo * c.crisis, hi * c.crisis
	end
	return lo + (rand or math.random)() * (hi - lo)
end

-- a gamma(shape) of mean 1 (Marsaglia and Tsang)
local function gamma(rand: () -> number, shape: number): number
	local d = shape - 1 / 3
	local c = 1 / math.sqrt(9 * d)
	for _ = 1, 40 do
		local u1, u2 = math.max(rand(), 1e-9), rand()
		local x = math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
		local v = (1 + c * x) ^ 3
		if v > 0 then
			local u = math.max(rand(), 1e-9)
			if math.log(u) < 0.5 * x * x + d - d * v + d * math.log(v) then
				return d * v / shape
			end
		end
	end
	return 1
end

-- the next gap: a burst (close behind) or a quiet spell. ctx.full: the roll came while the city
-- already had all the Gates it holds at once: that Gate waits for a free slot (a short wait,
-- like a burst's) instead of a whole new quiet spell being rolled on top of the last
function Pacing.nextGap(P: any, ctx: any?): (number, string)
	local c = P.cfg
	local x = ctx or {}
	if x.full then
		return c.burstGap[1] + P.rand() * (c.burstGap[2] - c.burstGap[1]), "wait"
	end
	local mean = Pacing.meanGap(c, x.mode, x.era)
	local bMean = (c.burstGap[1] + c.burstGap[2]) / 2
	if not P.lastBurst and P.rand() < c.burst then
		P.lastBurst = true
		return c.burstGap[1] + P.rand() * (c.burstGap[2] - c.burstGap[1]), "burst"
	end
	P.lastBurst = false
	-- (sized so the average over quiet spells and bursts is `mean`: one quiet spell in 1 + burst
	-- is followed by a burst)
	local qMean = math.max(bMean * 1.5, mean * (1 + c.burst) - c.burst * bMean)
	local g = gamma(P.rand, c.shape) * qMean
	return math.clamp(g, c.quiet[1] * qMean, c.quiet[2] * qMean), "quiet"
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function weightOf(c: any, site: any, phase: number): number
	local dw = Pacing.DISTRICT[site.district or ""]
	local pw = Pacing.PLACE[site.spot or site.kind or ""]
	return (if dw then dw[phase] else 1) * (if pw then pw[phase] else 1)
end
local function weighted(rand: () -> number, list: { any }, w: { number }): any
	local total = 0
	for _, x in w do
		total += x
	end
	if total <= 0 then
		return list[1]
	end
	local r = rand() * total
	for i, x in w do
		r -= x
		if r <= 0 then
			return list[i]
		end
	end
	return list[#list]
end
local function kindOfSpot(P: any): string
	local kinds, w = {}, {}
	for k, x in P.cfg.spotKinds do
		table.insert(kinds, k)
		table.insert(w, x)
	end
	table.sort(kinds) -- (the same order every time: a seeded run is the same run)
	table.clear(w)
	for _, k in kinds do
		table.insert(w, P.cfg.spotKinds[k])
	end
	return weighted(P.rand, kinds, w)
end

-- where the next Gate opens (a fixed site, or open ground Map.findSpot finds)
function Pacing.pickSite(P: any, Map: any, ctx: any?): any
	local c = P.cfg
	local x = ctx or {}
	local players: { Vector3 } = x.players or {}
	local avoid: { Vector3 } = x.avoid or {}
	local phase = Pacing.phase(x.hour)
	local function clear(pos: Vector3): boolean
		for _, a in avoid do
			if flat(a, pos) < c.apart then
				return false
			end
		end
		return true
	end
	local function nearAnyone(pos: Vector3): boolean
		for _, p in players do
			if flat(p, pos) <= c.nearRadius then
				return true
			end
		end
		return false
	end
	local wantNear = #players > 0 and P.rand() < c.near
	local wantSpot = P.rand() < c.spots
	local at = if wantNear then players[math.clamp(math.floor(P.rand() * #players) + 1, 1, #players)] else nil
	local picked = nil
	-- open ground: the map's finder (by district at this hour, near the one it's near)
	if wantSpot and type(Map.findSpot) == "function" then
		local district = nil
		if not wantNear then
			local ds, dw = {}, {}
			for _, d in Map.districts or {} do
				table.insert(ds, d.id)
				local w = Pacing.DISTRICT[d.id]
				table.insert(dw, if w then w[phase] else 1)
			end
			district = if #ds > 0 then weighted(P.rand, ds, dw) else nil
		end
		local kind = kindOfSpot(P)
		local pw = Pacing.PLACE[kind]
		-- (the kind's weight at this hour: a rooftop at noon is likelier passed over for a street)
		if pw and P.rand() > pw[phase] / 1.6 then
			kind = "street"
		end
		for _ = 1, 4 do
			local s = Map.findSpot(kind, { near = at, radius = c.nearRadius, district = district, rand = P.rand, avoid = avoid })
			if s and clear(s.pos) and (wantNear or not nearAnyone(s.pos) or #players == 0) then
				picked = s
				break
			end
			district = nil
		end
	end
	-- a fixed site: near the one it's near, else away from everyone (when there's anywhere)
	if not picked then
		local list, w = {}, {}
		local far = {}
		for _, s in Map.sites or {} do
			if clear(s.pos) then
				if wantNear then
					if at and flat(s.pos, at) <= c.nearRadius then
						table.insert(list, s)
						table.insert(w, weightOf(c, s, phase))
					end
				elseif not nearAnyone(s.pos) then
					table.insert(list, s)
					table.insert(w, weightOf(c, s, phase))
				else
					table.insert(far, s)
				end
			end
		end
		if #list == 0 then
			-- (everything is near someone, or nothing near them: anywhere that's clear)
			for _, s in Map.sites or {} do
				if clear(s.pos) then
					table.insert(list, s)
					table.insert(w, weightOf(c, s, phase))
				end
			end
		end
		picked = weighted(P.rand, list, w)
	end
	if picked then
		P.n += 1
		if nearAnyone(picked.pos) then
			P.near += 1
		else
			P.far += 1
		end
		if picked.spot then
			P.spots += 1
		end
	end
	return picked
end

return Pacing
