--[[
	THE LIVE CITY'S GATE CLOCK AND PLACES (server/HunterLive/Pacing.luau, Map.findSpot and
	Map.roofStair), on the real city built on @lune/roblox instances. Simulates many hours of the
	old clock (a Gate every 150-320 s, x0.55 in High-Danger; three in four within 520 studs of a
	walking player, at one of the fixed sites) and the new one, and prints both:
	  1. the gaps: quiet spells, then two close together; the same average (by mode and era)
	  2. the places: about a third near the players, the rest away (pointed to); weighted by
	     district and the hour; some on open ground the map finds (streets, park paths, roofs)
	  3. every open-ground spot is sound: in the city, off the river, clear of the pond and the
	     tower, in its district; a roof's stair reaches it from the street
		lune run tests/pacing_check
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local players = { GetPlayers = function()
	return {}
end }
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	TweenInfo = { new = function(...)
		return { ... }
	end },
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	warn = print,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Players" then
			return players
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Map = Loader.require(server.HunterLive.Map)
local Pacing = Loader.require(server.HunterLive.Pacing)
local Config = Loader.require(shared.Config)

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil and tostring(detail) ~= "" then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end

local root = I.new("Folder")
local okBuild, city = pcall(Map.build, root)
check(okBuild, "the city builds", city)
if not okBuild then
	process.exit(1)
end

-- a seeded [0, 1)
local function lcg(seed: number): () -> number
	local s = seed % 2147483647 + 1
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end
local function flat(a: Vector3, b: Vector3): number
	return V3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local LIVE = Config.hunterLive
local cfg = table.clone(LIVE.pacing or {})
cfg.every = LIVE.every

-- the old clock and the old picker (as Map.pickSite was: three in four near a player)
local function oldPick(rand: () -> number, ps: { Vector3 }): any
	if rand() < 0.75 and #ps > 0 then
		local at = ps[math.clamp(math.floor(rand() * #ps) + 1, 1, #ps)]
		local list = Map.sitesNear(at, 520)
		if #list > 0 then
			return list[math.clamp(math.floor(rand() * #list) + 1, 1, #list)]
		end
	end
	return Map.sites[math.clamp(math.floor(rand() * #Map.sites) + 1, 1, #Map.sites)]
end

-- two Hunters walking the city: they move to a new waypoint every few minutes
local function walkersAt(rand: () -> number): { Vector3 }
	local out = {}
	for _ = 1, 2 do
		table.insert(out, Map.waypoints[math.clamp(math.floor(rand() * #Map.waypoints) + 1, 1, #Map.waypoints)])
	end
	return out
end

-- one simulated run: `hours` hours of the city, its day clock turning (24 real minutes a day)
local function run(new: boolean, mode: string, era: number, hours: number, seed: number): any
	local rand = lcg(seed)
	local P = Pacing.new(cfg, rand)
	local t, endAt = LIVE.firstDelay or 45, hours * 3600
	local open: { any } = {}
	local out = { gaps = {}, opened = {}, near = 0, spots = 0, kinds = {}, byPhase = { {}, {}, {} }, perHour = {}, skipped = 0, longest = {} }
	local ps = walkersAt(rand)
	local moveAt = 0
	local last = nil
	while t < endAt do
		if t >= moveAt then
			ps = walkersAt(rand)
			moveAt = t + 120 + rand() * 240
		end
		-- (a Gate stays open a minute and a half to a few minutes)
		for i = #open, 1, -1 do
			if open[i].closes <= t then
				table.remove(open, i)
			end
		end
		local hour = ((9.5 + t / 60) % 24) -- (24 real minutes a city day, from 9:30 in the morning)
		local full = #open >= (LIVE.maxIncidents or 2)
		if not full then
			local site
			if new then
				local avoid = {}
				for _, o in open do
					table.insert(avoid, o.pos)
				end
				site = Pacing.pickSite(P, Map, { players = ps, hour = hour, avoid = avoid })
			else
				site = oldPick(rand, ps)
			end
			if site then
				table.insert(open, { pos = site.pos, closes = t + 90 + rand() * 150 })
				local h = math.floor(t / 3600) + 1
				out.perHour[h] = (out.perHour[h] or 0) + 1
				local near = false
				for _, p in ps do
					if flat(p, site.pos) <= 520 then
						near = true
					end
				end
				out.near += if near then 1 else 0
				out.spots += if site.spot then 1 else 0
				local k = site.spot or ("site:" .. site.kind)
				out.kinds[k] = (out.kinds[k] or 0) + 1
				local ph = Pacing.phase(hour)
				out.byPhase[ph][site.district] = (out.byPhase[ph][site.district] or 0) + 1
				table.insert(out.opened, { t = t, site = site, near = near })
				if last then
					table.insert(out.gaps, t - last)
				end
				last = t
			end
		else
			out.skipped += 1
		end
		-- (as init's clock: the old one rolled a whole new gap into a full city; the new one waits
		-- a moment for a free slot)
		local gap = if new then (Pacing.nextGap(P, { mode = mode, era = era, full = full })) else Pacing.oldGap(cfg, mode, rand)
		t += gap
	end
	return out
end

local function stats(g: { number }): any
	local s = table.clone(g)
	table.sort(s)
	local n = #s
	local sum, sq = 0, 0
	for _, x in s do
		sum += x
		sq += x * x
	end
	local mean = sum / math.max(1, n)
	local sd = math.sqrt(math.max(0, sq / math.max(1, n) - mean * mean))
	local function q(p: number): number
		return s[math.clamp(math.floor(p * n + 0.5), 1, n)] or 0
	end
	local close, long = 0, 0
	for _, x in s do
		if x < 75 then
			close += 1
		end
		if x > 360 then
			long += 1
		end
	end
	return { n = n, mean = mean, cv = sd / math.max(1e-6, mean), min = s[1] or 0, p10 = q(0.1), p50 = q(0.5), p90 = q(0.9), max = s[n] or 0, close = close / math.max(1, n), long = long / math.max(1, n) }
end
local function hourStats(o: any, hours: number): (number, number, number)
	local lo, hi, sum = math.huge, 0, 0
	for h = 1, hours do
		local c = o.perHour[h] or 0
		lo, hi, sum = math.min(lo, c), math.max(hi, c), sum + c
	end
	return sum / hours, lo, hi
end
local function line(name: string, o: any, hours: number): string
	local g = stats(o.gaps)
	local per, lo, hi = hourStats(o, hours)
	return string.format("%-24s %5.1f Gates/hour (%d-%d)  gap mean %3.0f s, CV %.2f, min %3.0f, p10 %3.0f, median %3.0f, p90 %3.0f, max %3.0f;  under 75 s %2.0f%%, over 6 min %2.0f%%;  near a player %2.0f%%, open ground %2.0f%%", name, per, lo, hi, g.mean, g.cv, g.min, g.p10, g.p50, g.p90, g.max, g.close * 100, g.long * 100, o.near / math.max(1, #o.opened) * 100, o.spots / math.max(1, #o.opened) * 100)
end

-- ── 1-2. the old clock and the new, over 200 simulated hours each ──
print("1-2. 200 simulated hours each: the old clock and places, the new")
local HOURS = 200
local oldN = run(false, "normal", 1, HOURS, 11)
local newN = run(true, "normal", 1, HOURS, 11)
local oldC = run(false, "crisis", 1, HOURS, 12)
local newC = run(true, "crisis", 1, HOURS, 12)
local newLate = run(true, "normal", 1.3, HOURS, 13)
local newEarly = run(true, "normal", 0.55, HOURS, 14)
print("        " .. line("before, Normal", oldN, HOURS))
print("        " .. line("after,  Normal", newN, HOURS))
print("        " .. line("before, High-Danger", oldC, HOURS))
print("        " .. line("after,  High-Danger", newC, HOURS))
print("        " .. line("after,  a late era (x1.3)", newLate, HOURS))
print("        " .. line("after,  an early era", newEarly, HOURS))
-- one simulated hour, as it plays (the new clock, Normal)
do
	local one = run(true, "normal", 1, 1, 77)
	local bits = {}
	for _, e in one.opened do
		table.insert(bits, string.format("%d:%02d %s%s", math.floor(e.t / 60), math.floor(e.t % 60), if e.site.spot then e.site.spot else e.site.kind, if e.near then "*" else ""))
	end
	print("        one hour (after, Normal; * near a player): " .. table.concat(bits, ", "))
	local two = run(false, "normal", 1, 1, 77)
	table.clear(bits)
	for _, e in two.opened do
		table.insert(bits, string.format("%d:%02d %s%s", math.floor(e.t / 60), math.floor(e.t % 60), e.site.kind, if e.near then "*" else ""))
	end
	print("        one hour (before, Normal):                  " .. table.concat(bits, ", "))
end
local gN, gO, gC, gOC = stats(newN.gaps), stats(oldN.gaps), stats(newC.gaps), stats(oldC.gaps)
local want = Pacing.meanGap(cfg, "normal", 1)
check(math.abs(gN.mean - gO.mean) / gO.mean < 0.12 and math.abs(gN.mean - want) / want < 0.12, string.format("Normal: the same average gap as before (%.0f s, was %.0f s)", gN.mean, gO.mean))
-- (two Gates at once at most: a burst into a full city waits for the next roll, as before, and
-- High-Danger's short gaps fill it more often)
check(math.abs(gC.mean - gOC.mean) / gOC.mean < 0.2 and gC.mean < gN.mean * 0.7, string.format("High-Danger: Gates come much more often (%.0f s between them, was %.0f s)", gC.mean, gOC.mean))
local gL, gE = stats(newLate.gaps), stats(newEarly.gaps)
check(gL.mean < gN.mean * 0.88 and gE.mean > gN.mean * 1.12, string.format("the era shapes it too: %.0f s in a late era, %.0f s in an early one", gL.mean, gE.mean))
check(gN.cv > gO.cv + 0.25 and gN.close > 0.15 and gO.close == 0 and gN.max > gO.max * 1.3, string.format("burstier: quiet spells, then two close together (CV %.2f, was %.2f; %.0f%% of gaps under 75 s, was none)", gN.cv, gO.cv, gN.close * 100))
-- (calmer since 24 December: 240 to 500 s; the longest quiet spell the clock rolls; a roll into a full city can add a short one to it)
local cap = Pacing.meanGap(cfg, "normal", 1) * (1 + Pacing.DEFAULTS.burst) * Pacing.DEFAULTS.quiet[2]
check(gN.max <= cap + Pacing.DEFAULTS.burstGap[2] + 1 and gN.max < 15 * 60, string.format("but never too long without one: the longest quiet spell is %.0f s (%.0f%% of gaps over 6 min)", gN.max, gN.long * 100))
local per, lo = hourStats(newN, HOURS)
check(lo >= 4 and per >= 8 and per <= 12, string.format("a Gate now and then, no longer one after another: %.1f Gates an hour, at least %d in any hour", per, lo))
local nearN, nearO = newN.near / #newN.opened, oldN.near / #oldN.opened
check(nearN > 0.28 and nearN < 0.45 and nearO > 0.7, string.format("far fewer beside the players: %.0f%% near (was %.0f%%)", nearN * 100, nearO * 100))
local spotsN = newN.spots / #newN.opened
check(spotsN > 0.2 and spotsN < 0.45 and (newN.kinds.street or 0) > 0 and (newN.kinds.park or 0) > 0 and (newN.kinds.rooftop or 0) > 0 and oldN.spots == 0, string.format("%.0f%% on open ground the map finds (streets %d, park paths %d, roofs %d), the rest at the %d fixed sites", spotsN * 100, newN.kinds.street or 0, newN.kinds.park or 0, newN.kinds.rooftop or 0, #Map.sites))
-- by the hour: the harbor and the building sites at night, downtown and the market by day
do
	local function share(ph: number, ids: { string }): number
		local n, all = 0, 0
		for id, c in newN.byPhase[ph] do
			all += c
			if table.find(ids, id) then
				n += c
			end
		end
		return n / math.max(1, all)
	end
	local nightDay = share(3, { "harbor", "newtown" })
	local dayDay = share(1, { "harbor", "newtown" })
	local busyDay, busyNight = share(1, { "downtown", "market" }), share(3, { "downtown", "market" })
	check(nightDay > dayDay * 1.15 and busyDay > busyNight * 1.15, string.format("weighted by district and the hour: the harbor and New Town %.0f%% of Gates at night (%.0f%% by day), downtown and the market %.0f%% by day (%.0f%% at night)", nightDay * 100, dayDay * 100, busyDay * 100, busyNight * 100))
	local districts = {}
	for ph = 1, 3 do
		for id in newN.byPhase[ph] do
			districts[id] = true
		end
	end
	local all = 0
	for _ in districts do
		all += 1
	end
	check(all == #Map.districts, string.format("Gates open in every district (%d of %d)", all, #Map.districts))
end

-- ── 3. the open ground: sound, every time ──
print("3. open ground the map finds")
do
	local rand = lcg(5)
	local bad, n, byKind = {}, 0, {}
	for _, kind in Map.SPOT_KINDS do
		for _ = 1, 120 do
			local s = Map.findSpot(kind, { rand = rand })
			if s then
				n += 1
				byKind[kind] = (byKind[kind] or 0) + 1
				local d = Map.districtAt(s.pos)
				local R = Map.RIVER
				if math.abs(s.pos.X) > Map.HALF - 30 or math.abs(s.pos.Z) > Map.HALF - 30 then
					table.insert(bad, s.id .. " outside the city")
				elseif s.pos.Z > R.z0 - 2 and s.pos.Z < R.z1 + 2 then
					table.insert(bad, s.id .. " on the river")
				elseif not d or d.id ~= s.district then
					table.insert(bad, s.id .. " says " .. s.district)
				elseif type(s.label) ~= "string" or #s.label < 6 then
					table.insert(bad, s.id .. " has no name")
				else
					for _, o in Map.obstacles do
						if flat(s.pos, o.pos) < o.r + 10 then
							table.insert(bad, s.id .. " in the pond, the fountain or the tower")
						end
					end
					if s.spot == "rooftop" and not (s.roof and math.abs(s.pos.Y - (s.roof.h + 1.6)) < 0.01) then
						table.insert(bad, s.id .. " is not on its roof")
					elseif s.spot ~= "rooftop" and math.abs(s.pos.Y - 0.6) > 0.01 then
						table.insert(bad, s.id .. " is not on the ground")
					end
				end
			end
		end
	end
	check(n > 300 and (byKind.street or 0) > 100 and (byKind.park or 0) > 100 and (byKind.rooftop or 0) > 100 and #bad == 0, string.format("%d spots (streets %d, park paths %d, roofs %d): in the city, off the river, clear of the pond, the fountain and the tower, in their district, on the ground or on their roof", n, byKind.street or 0, byKind.park or 0, byKind.rooftop or 0), table.concat(bad, "; "))
	-- near a place, and away from the Gates already open
	local at = Map.waypoints[50]
	local okNear = true
	for _ = 1, 40 do
		local s = Map.findSpot("street", { near = at, radius = 300, rand = rand, avoid = { at } })
		if s and (flat(s.pos, at) > 300 or flat(s.pos, at) < 90) then
			okNear = false
		end
	end
	check(okNear, "asked near a place, it stays within reach, and clear of a Gate already open there")
	-- a roof's stair: its foot on the street, its head at the roof's edge
	local roofs = Map.spotLists().roofs
	local s = Map.findSpot("rooftop", { rand = rand })
	local stair, foot = Map.roofStair(s, root)
	local parts = 0
	local head = nil
	for _, d in (stair and stair:GetDescendants()) or {} do
		if d:IsA("BasePart") then
			parts += 1
			if d.Name == "Landing" then
				head = d.CFrame.Position
			end
		end
	end
	check(#roofs >= 20 and stair ~= nil and parts <= 4 and foot and math.abs(foot.Y - 0.6) < 0.01 and head and math.abs(head.Y + 0.4 - (s.roof.h + 0.6)) < 0.05, string.format("a rooftop Gate gets a stair up the building's street face (%d low roofs to choose from; %d parts)", #roofs, parts))
	if stair then
		stair:Destroy()
	end
	-- (the old way to ask still answers)
	local picked = Map.pickSite(0.99)
	check(picked ~= nil and typeof(picked.pos) == "Vector3" and type(picked.label) == "string", "Map.pickSite still picks somewhere (through Pacing)")
end

print("3b. the Gates stand far from each other")
do
	-- hours of the city: up to eight open at once, each picked beside the ones that are open
	local function hours(apart: number?): (number, number, number)
		local P = Pacing.new(if apart then { apart = apart, give = { 1 } } else {}, rand)
		local open, all, worst, near = {}, {}, math.huge, 0
		for k = 1, 600 do
			if #open >= 3 + k % 6 then
				table.remove(open, 1)
			end
			local who = { Map.waypoints[1 + (k * 37) % #Map.waypoints] }
			local s = Pacing.pickSite(P, Map, { players = who, hour = k % 24, avoid = open })
			if s then
				local d = math.huge
				for _, o in open do
					d = math.min(d, flat(o, s.pos))
				end
				if d < math.huge then
					table.insert(all, d)
					worst = math.min(worst, d)
					near += if d < 300 then 1 else 0
				end
				table.insert(open, s.pos)
			end
		end
		table.sort(all)
		return worst, all[#all // 2], near / #all
	end
	local w0, m0, n0 = hours(90)
	local w1, m1, n1 = hours(nil)
	print(string.format("    from a new Gate to the nearest open one: before %d at least, %d in the middle, %d%% within 300; now %d at least, %d in the middle, %d%% within 300", w0, m0, n0 * 100, w1, m1, n1 * 100))
	check(w1 >= 330 and m1 >= 560 and n1 == 0, "never within 330 studs of an open Gate, and usually 560 or more", string.format("%d, %d", w1, m1))
	-- a storm's, a hunt's: several at once
	local list = Pacing.spread(Map.sites, {}, 6)
	local close = math.huge
	for i, a in list do
		for j, b in list do
			close = if i < j then math.min(close, flat(a.pos, b.pos)) else close
		end
	end
	check(#list == 6 and close >= 440, "six that open together stand well apart too", string.format("%d, %d", #list, close))
	check(#Pacing.spread(Map.sites, {}, 40) == 40, "and when more are asked than there is room for, they still all open")
end

print("4. a posted Gate for whoever has none")
do
	local P = Pacing.new(nil, function()
		return 0.9
	end)
	local at = roblox.Vector3.new(0, 0, 0)
	local d = { { at = at, rank = 2, posted = false } }
	check(Pacing.wantsPosted(P, { { at = at, rank = 1 } }, d) == nil, "an E-rank with a D beside them has one")
	check(Pacing.wantsPosted(P, { { at = at, rank = 1, new = true } }, d) ~= nil, "who has never cleared one still needs an E")
	check(Pacing.wantsPosted(P, { { at = at, rank = 1, new = true } }, { { at = at, rank = 1 } }) == nil, "and an E is enough")
end

print(if failures == 0 then "\npacing_check: all held" else "\npacing_check: " .. failures .. " FAILED")
if failures > 0 then
	process.exit(1)
end
