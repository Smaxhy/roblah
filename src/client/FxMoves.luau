--[[
	THE MOVES' SHAPES (BitLeveling, client): the 41 shapes an ability can have, each put together from
	client/FxPieces, in the hand of whoever casts it. client/FxHands picks the class and calls

		FxMoves.SHAPE[shape](P, targets, wait, C)      it lands `wait` seconds from now

	P is FxPieces.look with a weight on it (P.weight, P.R, P.I the move itself), C the class's ways:
	how it lands (C.hit), what it throws (C.throw), what guards it (C.guard), what it draws on the
	floor (C.zone). So a Mage's wave is crystal and a Fighter's is the street, from the same lines.

	Every one of them is over when the move is: what lasts (a dome, a field) is quiet while it lasts.
]]
local FxPieces = require(script.Parent:WaitForChild("FxPieces"))
local FxMoves = {}
local X: any = FxPieces
local V, A, F = Vector3.new, CFrame.Angles, CFrame.new
local UP = V(0, 1, 0)
local cos, sin, pi, rad, max, min, clamp, floor = math.cos, math.sin, math.pi, math.rad, math.max, math.min, math.clamp, math.floor
local M_ = Enum.Material
local onFloor, flat, round, later = X.onFloor, X.flat, X.round, X.later

local function fx(): any
	return require((script.Parent :: any).CombatFx)
end
local function shake(P: any, k: number, dir: Vector3?)
	if P.me then
		fx().shake(k)
		if dir then
			fx().nudge(dir, k * 4)
		end
	end
end
-- the same look, a step or two lighter: for each of many hits
local function lighter(P: any, by: number, R: number?): any
	local L = table.clone(P)
	L.weight = max(1, P.weight - by)
	L.R = R or X.REACH[L.weight]
	L.q = P.q * 0.7
	L.part = true
	return L
end
FxMoves.lighter = lighter
local function nameOf(P: any): string
	return string.lower(tostring(P.I and P.I.def and P.I.def.id or ""))
end
-- where it is held: the weapon's head while it is out, else the hands
function FxMoves.head(P: any): Vector3
	local at = nil
	pcall(function()
		at = require((script.Parent :: any).WeaponFx).muzzleOf(P.model)
	end)
	return at or (P.at + UP * 0.9 + P.dir * 1.6)
end
local head = FxMoves.head
local function toward(P: any, to: Vector3): Vector3
	local d = to - P.at
	return if V(d.X, 0, d.Z).Magnitude > 1 then flat(d) else flat(P.dir)
end
local function across(d: Vector3): Vector3
	return V(-d.Z, 0, d.X)
end
-- where the caster is now (a guard goes with them)
local function me(P: any): () -> Vector3
	return function()
		local ok, at = pcall(P.I.caster)
		return if ok and at then at else P.at
	end
end
-- how long what lasts stays on the screen
local function lasts(P: any, most: number?): number
	return clamp(tonumber(P.I.duration) or 3, 0.8, most or 8)
end

-- ══ the element's own mark on a hit: one solid thing, or one line, and never more ══
local SPICE: { [string]: (any, Vector3, number) -> () } = {}
FxMoves.SPICE = SPICE
function SPICE.frost(P, at, R)
	X.spikes(P, at, R * 0.8, "ice", { n = 0.6, life = 1.1 })
end
function SPICE.fire(P, at, R)
	X.cool(P, at, R * 0.62, 0.9)
end
function SPICE.earth(P, at, R)
	X.spikes(P, at, R * 0.8, "stone", { n = 0.6 })
end
function SPICE.void(P, at, R)
	X.spikes(P, at, R * 0.8, "thorn", { n = 0.6, inward = true })
end
SPICE.blood = SPICE.void
function SPICE.grave(P, at, R)
	X.spikes(P, at, R * 0.8, "bone", { n = 0.6 })
end
function SPICE.venom(P, at, R)
	X.cool(P, at, R * 0.9, 1.6, { flat = true })
	X.spikes(P, at, R * 0.6, "thorn", { n = 0.4 })
end
function SPICE.lightning(P, at, R)
	for i = 1, X.count(P, 5, 2) do
		local d = round(i * 1.26 + 0.4)
		X.bolt(P, onFloor(P, at, 0.3), onFloor(P, at, 0.3) + d * R * (0.8 + i % 3 * 0.25), { t0 = i * 0.03, w = 0.16, life = 0.2 })
	end
end
function SPICE.wind(P, at, R)
	for i = 1, 3 do
		local d = round(i * 2.1)
		X.line(P, at + d * R * 0.7 - across(d) * R * 0.5, at + d * R * 0.7 + across(d) * R * 0.9 + UP, 0.3, 0.04, 0.3, { t0 = i * 0.03, grow = true, fold = true, bend = d * R * 0.35 })
	end
end
function SPICE.water(P, at, R)
	X.ring(P, at, R * 0.7, { t0 = 0.12 })
	X.sparks(P, onFloor(P, at, 0.4), R * 0.6, { n = 14 * P.q })
end
function SPICE.sound(P, at, R)
	for i = 0, 2 do
		X.ring(P, at, R * (0.45 + i * 0.35), { t0 = i * 0.07 })
	end
end
local function spice(P: any, at: Vector3, R: number)
	local f = SPICE[P.I and P.I.el or ""]
	if f then
		f(P, at, R)
	end
end
FxMoves.spice = spice

-- ══ the classes' ways ══
local CLASS: { [string]: any } = {}
FxMoves.CLASS = CLASS
-- MAGE: precise. Crystal, frames, a hard light
CLASS.mage = {
	throw = "shard", guard = "ribs", zone = "mage", figure = "mage",
	hit = function(P: any, at: Vector3, o: any?)
		o = o or {}
		local w = P.weight
		X.blow(P, at, w, { R = P.R, ground = w >= 5, spikes = if w >= 3 and P.I.el ~= "frost" and P.I.el ~= "fire" and P.I.el ~= "earth" and P.I.el ~= "void" then "crystal" else nil })
		if w >= 3 then
			spice(P, at, P.R)
		end
		if w >= 3 and not P.low then
			X.frame(P, at + UP * 0.6, P.R * 0.5, { n = 6, life = 0.4, normal = UP, w = 0.12, color = P.hot })
		end
	end,
}
-- ASSASSIN: one thin cut, late; the floor only opens along it
CLASS.assassin = {
	throw = "knife", guard = "shade", zone = "assassin", figure = "assassin",
	hit = function(P: any, at: Vector3, o: any?)
		o = o or {}
		local w = P.weight
		local way = flat(o.dir or P.dir)
		local cut = (across(way) * 0.85 * (o.side or 1) + UP * 0.5).Unit
		X.core(P, at, P.R * (if w >= 5 then 0.6 else 0.42))
		X.cut(P, at, cut, P.R * (if w >= 3 then 1.25 else 1.5), 0.16 + w * 0.06, 0.3 + w * 0.03)
		for _, k in { -1, 1 } do
			X.sparks(P, at, P.R * 0.7, { dir = cut * k, spread = 24, n = (3 + w * w * 2) * P.q })
		end
		if w >= 3 and at.Y - P.floor < 7 then
			local f = flat(cut)
			X.split(P, at - f * P.R * 0.9, at + f * P.R * 0.9, { w = 0.35 + w * 0.17, speed = 180 })
			X.mark(P, at, P.R * 0.4, 1.6)
		end
		if w >= 4 then
			X.cut(P, at, (UP - across(way) * 0.35 * (o.side or 1)).Unit, P.R * 0.9, 0.24, 0.36, { t0 = 0.09 })
			X.shafts(P, at, P.R * 0.9, { alpha = 0.5 })
		end
		if w >= 3 and P.I.el ~= "void" and P.I.el ~= "blood" then
			spice(P, at, P.R * 0.7)
		end
	end,
}
-- FIGHTER: the floor pays for it
CLASS.fighter = {
	throw = "rock", guard = "stone", zone = "fighter", figure = "fighter",
	hit = function(P: any, at: Vector3, o: any?)
		o = o or {}
		X.blow(P, at, P.weight, { R = P.R, dir = o.dir, along = o.dir ~= nil, throw = o.dir and (flat(o.dir) + UP * 0.9) })
		if P.weight >= 4 and P.I.el ~= "earth" and P.I.el ~= "fire" then
			spice(P, at, P.R * 0.8)
		end
	end,
}
-- TANKER: plates, and a wall that walks
CLASS.tanker = {
	throw = "plate", guard = "plates", zone = "tanker", figure = "tanker",
	hit = function(P: any, at: Vector3, o: any?)
		o = o or {}
		local w = P.weight
		X.core(P, at, P.R * (if w >= 5 then 0.6 else 0.42), { rays = 0.7 })
		X.sparks(P, onFloor(P, at, 0.6), P.R * 0.7, { n = 10 * w * P.q })
		if w >= 3 then
			X.spikes(P, at, P.R * 0.62, "plate", { rings = { { 0.9, 5, 0.75 } }, life = 0.7 })
			X.ground(P, at, P.R * 0.55, { n = 0.8 })
			X.mark(P, at, P.R * 0.6, 1.5 + w * 0.6)
			X.ring(P, at, P.R)
		end
		if w >= 4 then
			X.shockwall(P, at, P.R * 1.15, { h = 0.5 + w * 0.2 })
			X.shafts(P, at, P.R * 0.9, { alpha = 0.5 })
		end
		if w >= 4 and P.I.el ~= "earth" then
			spice(P, at, P.R * 0.7)
		end
	end,
}
-- RANGER: straight lines, and shafts left standing
CLASS.ranger = {
	throw = "arrow", guard = "marks", zone = "ranger", figure = "ranger",
	hit = function(P: any, at: Vector3, o: any?)
		o = o or {}
		local w = P.weight
		local d = o.dir or P.dir
		X.core(P, at, P.R * (if w >= 5 then 0.7 else 0.45))
		X.sparks(P, at, P.R * 0.9, { dir = d + UP * 0.25, spread = 24, n = (4 + w * w * 2.4) * P.q })
		if at.Y - P.floor < 7 then
			X.pins(P, at, P.R * 0.55, 1 + w, { dir = d, life = 0.8 + w * 0.12 })
			if w >= 3 then
				X.ring(P, at, P.R * 0.9)
				X.litter(P, at, P.R * 0.55, { life = 0.9 + w * 0.2 })
				X.mark(P, at, P.R * 0.6, 1.6)
			end
		end
		if w >= 4 then
			X.split(P, at - flat(d) * P.R * 0.3, at + flat(d) * P.R * 1.3, { w = 0.6 + w * 0.12 })
			X.shafts(P, at, P.R * 0.9, { alpha = 0.55 })
		end
		if w >= 3 then
			spice(P, at, P.R * 0.7)
		end
	end,
}
-- HEALER: a flower where it lands
CLASS.healer = {
	throw = "seed", guard = "petals", zone = "healer", figure = "healer",
	hit = function(P: any, at: Vector3, o: any?)
		local w = P.weight
		local g = onFloor(P, at, 0)
		X.core(P, at, P.R * (if w >= 5 then 0.6 else 0.42), { rays = 0.85 })
		X.petals(P, g + UP * 0.5, P.R * 0.8, 4 + w * 3, { rise = 2 + w * 0.6, life = 1.1 })
		X.sparks(P, g + UP * 0.6, P.R * 0.7, { n = 8 * w * P.q })
		if w >= 3 then
			X.ring(P, g, P.R * 0.95)
			X.plumes(P, g, P.R * 0.6, { life = 0.9 + w * 0.18 })
			X.cool(P, g, P.R * 0.55, 1, { flat = true })
			X.embers(P, g, P.R * 0.55, 0.8 + w * 0.3)
		end
		if w >= 4 then
			X.shafts(P, g + UP, P.R * 0.9, { alpha = 0.7, life = 1.2 })
		end
	end,
}

local SHAPE: { [string]: (any, { Vector3 }, number, any) -> () } = {}
FxMoves.SHAPE = SHAPE

-- ══ things thrown ══
-- one thing from a to b in `time`: its kind by the class (FxPieces.missile)
local function throw(P: any, C: any, a: Vector3, b: Vector3, time: number, o: any?)
	o = o or {}
	X.missile(P, a, b, time, o.kind or C.throw, { size = (o.size or 1) * (0.7 + P.weight * 0.16), arc = o.arc, t0 = o.t0, spin = o.spin })
end
function SHAPE.projectile(P, list, wait, C)
	local from = head(P)
	for i, to in list do
		throw(P, C, from, to, wait, { arc = UP * (if C.throw == "rock" or C.throw == "seed" then 2.4 else 0.4) })
		later(wait, function()
			C.hit(if i == 1 then P else lighter(P, 2), to, { dir = to - from })
			if i == 1 then
				shake(P, 0.06 * P.weight, to - from)
			end
		end)
	end
end
-- a needle: too thin and too fast to be a thrown thing; the line stays a moment after it
function SHAPE.needle(P, list, wait, C)
	local from = head(P)
	for i, to in list do
		local past = to + (to - from).Unit * 5
		later(max(0, wait - 0.05), function()
			X.line(P, from, past, 0.05, 0.4, 0.3, { grow = true, fold = true, bright = 6 })
			X.line(P, from, past, 0.02, 0.12, 0.55, { grow = true, linger = true, color = P.hue, tr = 0.2 })
		end)
		later(wait, function()
			C.hit(lighter(P, if i == 1 then 0 else 2, P.R * 0.7), to, { dir = to - from })
		end)
	end
end
-- a beam: for those who make light. For the rest, one long thrust of whatever they hold
function SHAPE.lance(P, list, wait, C)
	local from = head(P)
	local to = list[1] or P.to
	local d = (to - from)
	d = if d.Magnitude > 1 then d.Unit else P.dir
	local reach = clamp(tonumber(P.I.range) or 30, 12, 90)
	local far = from + d * max(reach, (to - from).Magnitude + 4)
	local w = 0.35 + P.weight * 0.28
	if C.throw == "shard" or C.throw == "seed" then
		if C.throw == "shard" then
			for i = 1, min(3, P.weight - 1) do
				X.frame(P, from + d * (0.8 + i * 1.7), (0.9 + i * 0.45) * P.s, { n = 6, life = wait + 0.55, normal = d, t0 = i * 0.03, w = 0.09, spin = if i % 2 == 0 then -1 else 1 })
			end
		end
		X.beam(P, from, far, w, { t0 = max(0, wait - 0.04), hold = 0.16 + P.weight * 0.05 })
		if C.throw == "seed" then
			for i = 1, 4 do
				X.petals(P, from:Lerp(far, i / 5), 1.6, 3, { t0 = wait + i * 0.04, rise = 1.6 })
			end
		end
	elseif C.throw == "arrow" then
		throw(P, C, from, far, max(0.12, wait), { size = 1.5 })
		later(max(0, wait - 0.04), function()
			X.line(P, from, far, 0.1, w * 1.3, 0.42, { grow = true, fold = true, bright = 6 })
			X.line(P, from, far, 0.4, 0.05, 0.6, { grow = true, linger = true, color = P.hue, tr = 0.3 })
			for i = 1, X.count(P, P.weight, 2) do
				X.ring(P, from:Lerp(far, i / (P.weight + 1)), 1.6 + P.s, { up = true, normal = d, lift = 0, t0 = i * 0.03, life = 0.35 })
			end
		end)
	else
		-- (a thrust: the air opens in a line ahead of the point)
		later(max(0, wait - 0.05), function()
			X.smear(P, from, far, { w = w * 1.2, n = 8, life = 0.2 })
			X.airBlade(P, from, far, 2.2 * P.s, { tilt = 90, time = 0.12 })
		end)
		later(wait, function()
			X.split(P, from + d * 2, far, { w = 0.5 + P.weight * 0.2, speed = 220 })
		end)
	end
	later(wait, function()
		C.hit(P, to, { dir = d })
		shake(P, 0.07 * P.weight, d)
	end)
end
-- it goes through the first, and everything behind him
function SHAPE.piercer(P, list, wait, C)
	SHAPE.lance(P, list, wait, C)
	local from = head(P)
	for i = 2, #list do
		later(wait + i * 0.05, function()
			C.hit(lighter(P, 2), list[i], { dir = list[i] - from })
		end)
	end
end
-- a handful at once, each on its own bow
function SHAPE.volley(P, list, wait, C)
	local from = head(P)
	local n = clamp(tonumber(P.I.def.count) or 5, 2, 9)
	n = X.count(P, n, 2)
	local L = lighter(P, 2, X.REACH[max(1, P.weight - 2)])
	for i = 1, n do
		local to = list[(i - 1) % #list + 1]
		local slot = i - (n + 1) / 2
		local d = toward(P, to)
		local spot = to + across(d) * slot * 1.1 + V(0, (i % 3 - 1) * 0.5, 0)
		local t0 = i * 0.03
		throw(P, C, from, spot, wait, { t0 = t0, size = 0.7, arc = across(d) * slot * 1.3 + UP * (1 + (i % 2)) })
		later(wait + t0, function()
			C.hit(L, spot, { dir = spot - from, side = if i % 2 == 0 then 1 else -1 })
		end)
	end
	later(wait + 0.05, function()
		X.ring(P, list[1] or P.to, P.R * 0.7)
		shake(P, 0.05 * P.weight)
	end)
end
-- the same, one after another, until they're out
function SHAPE.barrage(P, list, wait, C)
	local n = X.count(P, clamp(tonumber(P.I.def.count) or 8, 4, 12), 4)
	local L = lighter(P, 2, X.REACH[max(1, P.weight - 2)])
	local over = 0.5 + n * 0.03
	for i = 1, n do
		local to = list[(i - 1) % #list + 1]
		local d = toward(P, to)
		local a = i * 2.4
		local spot = to + V(cos(a) * 1.6, sin(a * 1.7) * 0.9, sin(a) * 1.6)
		-- (they start out of a crowd behind him, not all from one point)
		local from = P.at + UP * (2.4 + (i % 3) * 0.9) + across(d) * ((i % 5) - 2) * 1.2 - d * 0.8
		local t0 = over * (i - 1) / n
		if C.throw == "shard" and not P.low then
			X.frame(P, from, 0.6 * P.s, { n = 4, life = 0.32, normal = d, t0 = max(0, t0 - 0.05), w = 0.07 })
		end
		throw(P, C, from, spot, max(0.09, wait), { t0 = t0, size = 0.85 })
		later(wait + t0, function()
			C.hit(L, spot, { dir = spot - from, side = if i % 2 == 0 then 1 else -1 })
		end)
	end
	later(wait + over, function()
		C.hit(lighter(P, 1), list[1] or P.to, { dir = (list[1] or P.to) - P.at })
		shake(P, 0.07 * P.weight)
	end)
end
-- from one to the next to the next
-- from one foe to the next: what it is that goes, by the move's own words
local LINKS = {
	{ "note", { "string" } },
	{ "disc", { "shield" } },
	{ "knife", { "toss", "coiling_line" } },
	{ "seed", { "mend", "triage", "stitch" } },
	{ "ring", { "ring", "chakram", "sunwheel", "return", "ricochet", "arc", "wheel" } },
	{ "rock", { "skip", "bolas", "spin", "stone", "weight" } },
	{ "arrow", { "arrow", "dart" } },
	{ "body", { "dance", "waltz", "doors", "empty_street", "shadow", "eclipse", "silent_storm", "frenzy", "pass", "sting", "bite", "hunt" } },
	{ "whip", { "lash", "reel", "chains_of", "whip" } },
	{ "note", { "resonance", "chorus", "echo", "note" } },
}
local THROWS = { knife = true, seed = true, disc = true, ring = true, rock = true, arrow = true }
local function linkOf(P: any, C: any): string
	local id = nameOf(P)
	-- (its own last word first: "wx_returnblade_arc" is an arc, whatever holds it)
	local tail = string.match(id, "^w%a_%a+_(.+)$") or string.match(id, "^sc_%a+_(.+)$") or id
	tail = string.gsub(tail, "dancer_", "")
	for _, row in LINKS do
		for _, w in row[2] do
			if string.find(tail, w, 1, true) then
				return row[1]
			end
		end
	end
	local el = P.I.el
	if el == "lightning" or el == "mana" then
		return "spark"
	end
	return if C.throw == "knife" then "body" elseif C.throw == "plate" or C.throw == "rock" then "whip" else "spark"
end
FxMoves.linkOf = linkOf
function SHAPE.chain(P, list, wait, C)
	local last = head(P)
	local how = linkOf(P, C)
	local thrown = THROWS[how]
	local gap = if thrown then 0.14 else 0.09
	if #list > 5 then
		gap = min(gap, 0.6 / #list)
	end
	for i, to in list do
		local from = last
		local t0 = wait + (i - 1) * gap
		if thrown then
			-- (it bends to each of them, a little out to one side and then the other)
			local out = across((to - from).Magnitude > 1 and to - from or P.dir).Unit * (if i % 2 == 0 then -1 else 1)
			local time = if i == 1 then max(0.08, min(wait, 0.3)) else gap
			X.missile(P, from, to, time, how, { size = 0.85 + P.tier * 0.06, arc = out * min(4, (to - from).Magnitude * 0.16), t0 = max(0, t0 - time) })
		else
			later(max(0, t0 - 0.04), function()
				if how == "body" then
					X.smear(P, from, to, { w = 0.45, n = 6, life = 0.2 })
					X.line(P, from, to, 0.05, 0.3, 0.4, { grow = true, linger = true, bright = 6 })
				elseif how == "whip" then
					X.chain(P, from, to, { hold = 0.35 })
				elseif how == "note" then
					for r = 1, 3 do
						X.ring(P, from:Lerp(to, r / 4), 0.8 + r * 0.5, { up = true, normal = (to - from).Magnitude > 0.1 and (to - from).Unit or P.dir, lift = 0, t0 = r * 0.025, life = 0.3 })
					end
				else
					X.bolt(P, from, to, { w = 0.3 + P.weight * 0.05, life = 0.32 })
					X.bolt(P, from, to, { w = 0.14, life = 0.45, t0 = 0.05, color = P.hue })
				end
			end)
		end
		later(t0, function()
			C.hit(lighter(P, if i == 1 then 0 else 2, X.REACH[P.weight] * 0.7), to, { dir = to - from, side = if i % 2 == 0 then 1 else -1 })
		end)
		last = to
	end
	-- (a shield and a ring come home to the hand)
	if (how == "disc" or how == "ring") and #list > 0 then
		local t1 = wait + (#list - 1) * gap
		X.missile(P, last, P.at + UP * 0.8, 0.3, how, { size = 0.85 + P.tier * 0.06, arc = UP * 2.4, t0 = t1 })
		later(t1 + 0.3, function()
			X.core(P, P.at + UP * 0.8, 1.2, { soft = true })
		end)
	end
	later(wait, function()
		shake(P, 0.05 * P.weight)
	end)
end

-- ══ blows ══
-- a crescent let go: broad for those who are heavy, three thin ones for those who are quick
function SHAPE.slash(P, list, wait, C)
	local to = list[1] or P.to
	local d = toward(P, to)
	local reach = clamp(tonumber(P.I.range) or 14, 8, 40)
	local from = P.at + d * 2 + UP * 0.4
	local side = across(d)
	later(max(0, wait - 0.04), function()
		if C.throw == "knife" then
			for i, tilt in { -24, 12, 48 } do
				X.airBlade(P, from, from + d * reach, 4.6 * P.s, { tilt = tilt, t0 = 0, time = 0.13 + i * 0.03 })
				X.cut(P, from + d * (2 + i * reach * 0.22), (side * cos(rad(tilt)) + UP * sin(rad(tilt))).Unit, 3.6 * P.s, 0.22, 0.26, { t0 = i * 0.05 })
			end
		elseif C.throw == "seed" then
			X.airBlade(P, from, from + d * reach, 6 * P.s, { tilt = 6 })
			X.petals(P, from + d * reach * 0.4, reach * 0.4, 6 + P.weight * 2, { rise = 2 })
		else
			local heavy = C.throw == "rock" or C.throw == "plate"
			X.cut(P, from + d * 1.5, (side + UP * 0.32).Unit, (4 + P.weight) * P.s, if heavy then 0.8 else 0.4, 0.34)
			X.airBlade(P, from, from + d * reach, (if heavy then 9 else 6.5) * P.s, { tilt = 16, time = clamp(reach / 90, 0.1, 0.4) })
			if P.weight >= 3 then
				X.split(P, from + d * 2, from + d * reach, { w = if heavy then 1.1 + P.weight * 0.12 else 0.6, speed = 95, t0 = 0.05 })
			end
		end
	end)
	for i, at in list do
		later(wait + (i - 1) * 0.03, function()
			C.hit(lighter(P, if i == 1 then 0 else 2, X.REACH[P.weight] * 0.75), at, { dir = d, side = if i % 2 == 0 then 1 else -1 })
		end)
	end
	later(wait, function()
		shake(P, 0.07 * P.weight, side)
	end)
end
-- the floor itself goes over to them
function SHAPE.wave(P, list, wait, C)
	local to = list[1] or P.to
	local d = toward(P, to)
	local reach = clamp(tonumber(P.I.range) or 26, 12, 60)
	local wide = 4 + P.weight * 1.3
	local from = P.at + d * 2.5
	local speed = if P.I.def.speed then clamp(P.I.def.speed, 40, 160) else 75
	if C.throw == "shard" or C.throw == "seed" or C.throw == "arrow" then
		local kind = if C.throw == "seed" then "petal" elseif P.I.el == "frost" then "ice" elseif C.throw == "arrow" then "blade" else "crystal"
		local n = X.count(P, clamp(floor(reach / 3.6), 4, 12), 4)
		for i = 1, n do
			local at = from + d * reach * i / n + across(d) * ((i % 2) * 2 - 1) * wide * 0.14
			X.spikes(P, at, wide * (0.32 + 0.16 * i / n), kind, { t0 = reach * i / n / speed, life = 0.6, n = 0.5, rings = { { 0.7, 5, 1.2 } } })
		end
		X.split(P, from, from + d * reach, { w = 0.5 + P.weight * 0.1, speed = speed })
	else
		X.wave(P, from, d, reach, wide, { speed = speed, h = 1.4 + P.weight * 0.55 })
		X.split(P, from, from + d * reach, { w = 0.8 + P.weight * 0.2, speed = speed })
	end
	X.ring(P, P.at + d * 2, 3 + P.weight)
	for i = 1, 3 do
		local at = from + d * reach * i / 3
		later(reach * i / 3 / speed, function()
			X.sparks(P, onFloor(P, at, 0.6), 3 + P.weight, { n = 12 * P.q, dir = d + UP })
		end)
	end
	for i, at in list do
		later(max(wait, flat(at - from).Magnitude * (at - from).Magnitude / speed), function()
			C.hit(lighter(P, if i == 1 then 0 else 2, X.REACH[P.weight] * 0.8), at, { dir = d })
		end)
	end
	shake(P, 0.05 * P.weight, d)
end
-- everything in front, out to its reach
-- what comes out in front of them: a cut the width of a street, a breath, a gust, a shout, a volley
-- or a row of what their class makes. The words of the move say which, so no two read alike
local CONE = {
	{ "cut", { "wide_arc", "cleaver", "scythe_moon", "crescent" } },
	{ "gas", { "venom", "hive", "cloud" } },
	{ "fire", { "breath", "bellows" } },
	{ "gust", { "warfan", "featherfan", "crosswind", "fan_storm" } },
	{ "palm", { "palm", "push" } },
	{ "shout", { "chord", "roar", "breaker", "note", "whistle" } },
	{ "volley", { "arrows", "handbows", "pulley", "hail", "volley", "iron_storm" } },
	{ "ice", { "glacial", "winter" } },
}
local function coneOf(P: any, C: any): string
	local id = nameOf(P)
	for _, row in CONE do
		for _, w in row[2] do
			if string.find(id, w, 1, true) then
				return row[1]
			end
		end
	end
	return if C.throw == "rock" then "shout" elseif P.I.el == "physical" and C.throw ~= "plate" and C.throw ~= "arrow" then "cut" else "row"
end
FxMoves.coneOf = coneOf
local FAN: { [string]: (any, any, Vector3, Vector3, number) -> () } = {}
function FAN.cut(P, C, from, d, reach)
	-- one crescent the width of the front, its own thin twin a beat behind, and the floor scored under it
	local cf = CFrame.lookAt(from, from + d) * A(0, 0, rad(-9))
	local R = reach * 0.72
	local B = X.blows()
	B.crescent(cf, { radius = R, color = P.hue, light = P.hot, force = min(3, 1.4 + P.weight * 0.3), sweep = 0.09, dur = 0.3, span = 176, width = 1.5 + P.weight * 0.22, mirror = true })
	later(0.08, function()
		B.crescent(cf * F(0, 0.5, 0) * A(0, 0, rad(16)), { radius = R * 0.8, color = P.accent or P.hue, light = P.hue, force = 1, sweep = 0.07, dur = 0.24, span = 150, width = 0.7 })
	end)
	local last = nil
	for i = 0, 5 do
		local way = A(0, 1.15 - i * 0.46, 0) * d
		local at = onFloor(P, from + way * R * 0.94, 0.1)
		if last then
			X.stroke(P, last, at, 0.34, { t0 = 0.02 + i * 0.012, draw = 0.03, hold = 0.35, fade = 0.5, color = P.hot })
		end
		if P.weight >= 3 and i % 2 == 0 then
			X.ground(P, at, 1.8 + P.weight * 0.25, { t0 = 0.03 + i * 0.012, n = 0.35 })
		end
		last = at
	end
end
function FAN.fire(P, C, from, d, reach)
	X.breath(P, from, d, reach)
	X.embers(P, onFloor(P, from + d * reach * 0.6, 0), reach * 0.3, 1.2)
end
function FAN.gas(P, C, from, d, reach)
	X.breath(P, from, d, reach, { gas = true })
	X.spikes(P, from + d * reach * 0.65, reach * 0.24, "thorn", { n = 0.4, t0 = 0.12 })
end
function FAN.gust(P, C, from, d, reach)
	-- the air itself: long curved lines that bow outward and cross, and what lay on the floor goes with them
	local s = across(d)
	for i = 1, X.count(P, 9, 5) do
		local k = (i % 5 - 2) * 0.5
		X.line(P, from + s * k * 2 + UP * (i % 3 - 1), from + d * reach * (0.8 + i % 3 * 0.14) + s * k * reach * 0.42 + UP * (i % 3), 0.5, 0.05, 0.36, { t0 = i * 0.018, grow = true, fold = true, bend = s * (if i % 2 == 0 then 1 else -1) * reach * 0.24 + UP })
	end
	for i = 1, 2 do
		later(i * 0.05, function()
			X.airBlade(P, from + d * 2, from + d * reach, 3 + i * 2, { tilt = (i * 2 - 3) * 14, time = 0.2 })
		end)
		X.dust(P, onFloor(P, from + d * reach * i * 0.38, 0), 3 + i * 1.4, { n = 5 })
	end
end
function FAN.shout(P, C, from, d, reach)
	-- the air stands up in rings and walks away from them, each wider; the floor jumps a little as it goes
	for i = 1, 4 do
		X.ring(P, from + d * reach * i * 0.24 + UP * 0.4, 1.2 + i * (0.6 + P.weight * 0.12), { up = true, normal = d, lift = 0, t0 = (i - 1) * 0.045, life = 0.3 })
		if P.weight >= 3 then
			X.ground(P, from + d * reach * i * 0.24, 1.3 + i * 0.35, { t0 = (i - 1) * 0.045, n = 0.4 })
		end
	end
	X.dust(P, onFloor(P, from + d * 3, 0), 4, { n = 6 })
end
function FAN.palm(P, C, from, d, reach)
	-- one flat push of air: a single wide ring standing in front of the hand, the lines of it behind, the
	-- floor swept clean in one straight lane
	X.smear(P, from, from + d * reach * 0.8, { w = 1.6 + P.weight * 0.3, n = 10, life = 0.2 })
	X.ring(P, from + d * 3 + UP * 0.4, 3.4 + P.weight * 0.5, { up = true, normal = d, lift = 0, t0 = 0, life = 0.34 })
	X.airBlade(P, from + d * 1.5, from + d * reach, 5 + P.weight, { tilt = 90, time = 0.16 })
	X.split(P, onFloor(P, from + d * 2, 0), onFloor(P, from + d * reach * 0.9, 0), { w = 0.5 + P.weight * 0.15, speed = 170, life = 0.6 })
	X.dust(P, onFloor(P, from + d * reach * 0.7, 0), 4.5, { n = 7 })
end
function FAN.volley(P, C, from, d, reach)
	local kind = if string.find(nameOf(P), "hail", 1, true) then "rock" elseif P.I.el == "mana" then "shard" else "arrow"
	for i = -3, 3 do
		throw(P, C, from + UP * (i % 2) * 0.5, onFloor(P, from + (A(0, i * 0.17, 0) * d) * reach * (0.85 + (i % 3) * 0.08), 0.4), 0.17, { size = 0.75, kind = kind, t0 = (i + 3) * 0.014, arc = UP * 0.8 })
	end
end
function FAN.ice(P, C, from, d, reach)
	for i = -1, 1 do
		local way = A(0, i * 0.42, 0) * d
		for j = 1, 3 do
			X.spikes(P, from + way * reach * j * 0.3, 1.4 + j * 0.7, "ice", { n = 0.45, t0 = j * 0.045 + math.abs(i) * 0.02, life = 1.2 })
		end
	end
end
function FAN.row(P, C, from, d, reach)
	-- (their class's own thing, thrown five ways)
	for i = -2, 2 do
		local way = A(0, i * 0.24, 0) * d
		local L = reach * (1 - math.abs(i) * 0.08)
		if C.throw == "knife" then
			X.line(P, from, from + way * L + UP * (i % 2), 0.05, 0.5, 0.32, { grow = true, fold = true, bright = 6, t0 = math.abs(i) * 0.02 })
		elseif C.throw == "arrow" then
			throw(P, C, from, onFloor(P, from + way * L, 0.4), 0.16, { size = 0.8, t0 = math.abs(i) * 0.02 })
		else
			X.line(P, from, onFloor(P, from + way * L, 0.6), 0.1, 0.9, 0.3, { grow = true, linger = true, t0 = math.abs(i) * 0.02, bend = UP * 0.8 })
			if i % 2 == 0 and P.weight >= 3 then
				X.split(P, from + way * 2, from + way * L, { w = if C.throw == "plate" then 1.2 else 0.6, speed = 130, life = 0.7 })
			end
		end
	end
	if C.throw == "seed" then
		X.petals(P, from + d * reach * 0.4, reach * 0.5, 14, { rise = 2 })
	end
end
function SHAPE.cone(P, list, wait, C)
	local d = toward(P, list[1] or P.to)
	local reach = clamp(tonumber(P.I.radius) or tonumber(P.I.range) or 14, 8, 26)
	local how = coneOf(P, C)
	later(wait, function()
		local from = P.at + d * 1.6
		X.core(P, from + UP * 0.3, 2 + P.weight * 0.4, { soft = true })
		FAN[how](P, C, from, d, reach)
		if how ~= "gas" and how ~= "gust" then
			X.sparks(P, from, reach * 0.7, { dir = d + UP * 0.2, spread = 24, n = 9 * P.weight * P.q })
		end
		if how == "row" or how == "shout" then
			spice(P, from + d * reach * 0.6, reach * 0.4)
		end
		shake(P, 0.07 * P.weight, d)
	end)
	for i, at in list do
		later(wait + 0.05 + i * 0.02, function()
			C.hit(lighter(P, if how == "cut" then 1 else 2), at, { dir = d })
		end)
	end
end
-- one blow at arm's length
function SHAPE.strike(P, list, wait, C)
	local to = list[1] or P.to
	local d = toward(P, to)
	local from = P.at + UP * 1.6 - d * 0.5 + across(d) * 1.6
	X.smear(P, from, to, { t0 = max(0, wait - 0.06), w = 0.4 + P.weight * 0.1, bend = across(d) * 1.4 + UP * 0.6, life = 0.17 })
	-- (as many blows as it says, from one side and the other, quick; the last is the one with the weight)
	local n = clamp(math.floor(tonumber(P.I.def.hits) or 1), 1, if P.low then 3 else 7)
	local gap = if n > 4 then 0.055 else 0.08
	local turns = string.find(nameOf(P), "turning") or string.find(nameOf(P), "spin") or string.find(nameOf(P), "whirl")
	for i = 1, n - 1 do
		local side = if i % 2 == 0 then 1 else -1
		later(wait + (i - 1) * gap, function()
			if turns then
				-- (the blades go round with the one who turns them)
				local out = round(i / n * 2 * pi)
				X.cut(P, P.at + UP * (0.2 + i * 0.25) + out * 2.6, across(out), 2.4 * P.s, 0.24, 0.2)
			end
			C.hit(lighter(P, 2), to + across(d) * side * 0.5 + UP * ((i % 3) * 0.45 - 0.3), { dir = (d + across(d) * side * 0.8).Unit, side = side })
		end)
	end
	later(wait + (n - 1) * gap, function()
		C.hit(P, to, { dir = d })
		if C.throw == "plate" then
			X.plates(P, to - d * 1.4, d, 3, { life = 0.35, out = true, radius = 0.6, size = 1.3 * P.s })
		end
		shake(P, 0.08 * P.weight, d)
	end)
	for i = 2, #list do
		later(wait + 0.04 * i, function()
			C.hit(lighter(P, 2), list[i], { dir = d })
		end)
	end
end
-- it comes down on them
function SHAPE.smite(P, list, wait, C)
	for i, at in list do
		local L = if i == 1 then P else lighter(P, 2)
		local top = at + UP * (18 + P.weight * 2) - P.dir * 3
		local t0 = wait + (i - 1) * 0.06
		if C.throw == "arrow" or C.throw == "plate" or C.throw == "rock" then
			throw(L, C, top, at, 0.16, { t0 = max(0, t0 - 0.16), size = 2 })
		else
			X.beam(L, top, onFloor(P, at, 0), 0.5 + L.weight * 0.35, { t0 = max(0, t0 - 0.04), hold = 0.12 + L.weight * 0.03 })
		end
		later(t0, function()
			C.hit(L, at, { dir = -UP })
			if i == 1 then
				shake(P, 0.09 * P.weight, -UP)
			end
		end)
	end
end
function SHAPE.pillar(P, list, wait, C)
	SHAPE.smite(P, { list[1] or P.to }, wait, C)
	later(wait, function()
		X.ring(P, list[1] or P.to, P.R * 1.2, { t0 = 0.1 })
	end)
end
-- all round, on the floor
function SHAPE.shockwave(P, list, wait, C)
	local at = if P.I.def.center == "aim" and list[1] then list[1] else P.at
	later(wait, function()
		C.hit(P, onFloor(P, at, 0.8), {})
		X.ring(P, at, P.R * 1.35, { t0 = 0.08 })
		if P.weight >= 4 then
			X.ground(P, at, P.R * 1.1, { from = 0.8, t0 = 0.14, n = 0.9 })
		end
		shake(P, 0.1 * P.weight)
	end)
end
function SHAPE.nova(P, list, wait, C)
	later(wait, function()
		X.core(P, P.at, P.R * (if P.weight >= 5 then 0.7 else 0.42), { rays = if P.weight >= 5 then 0.9 else 0.55 })
		X.ring(P, P.at, P.R * 1.15)
		X.ring(P, P.at, P.R * 0.8, { up = true })
		local n = X.count(P, 8 + P.weight * 2, 6)
		for i = 1, n do
			local d = round(i / n * 2 * pi)
			local far = P.R * (0.85 + (i % 3) * 0.12)
			if C.throw == "arrow" then
				throw(P, C, P.at + d, onFloor(P, P.at + d * far, 0.3), 0.18, { size = 0.75 })
			elseif C.throw == "knife" then
				X.line(P, P.at + d * 1.4, P.at + d * far, 0.02, 0.4, 0.3, { grow = true, fold = true, bright = 6, bend = across(d) * 1.6 })
			else
				X.line(P, P.at + d * 1.4, onFloor(P, P.at + d * far, 0.5), 0.05, 0.6, 0.34, { grow = true, linger = true, bend = UP * 1.2 })
			end
		end
		if C.throw == "shard" then
			X.spikes(P, P.at, P.R * 0.9, if P.I.el == "frost" then "ice" else "crystal", { rings = { { 0.95, 16, 1.1 } } })
		elseif C.throw == "rock" then
			X.ground(P, P.at, P.R * 0.85)
		elseif C.throw == "plate" then
			X.plates(P, P.at, P.dir, 7, { spread = 51, out = true, life = 0.45 })
			X.shockwall(P, P.at, P.R)
		end
		X.sparks(P, onFloor(P, P.at, 0.8), P.R * 0.8)
		spice(P, P.at, P.R * 0.8)
		if P.weight >= 4 then
			X.shafts(P, P.at, P.R)
			X.mark(P, P.at, P.R * 0.6, 3)
		end
		shake(P, 0.08 * P.weight)
	end)
end
SHAPE.cataclysm = function(P, list, wait, C)
	local at = if P.I.def.center == "aim" and list[1] then list[1] else P.at
	SHAPE.shockwave(P, list, wait, C)
	-- (it isn't done: twice more, further out)
	for i = 1, 2 do
		later(wait + i * 0.2, function()
			X.ground(P, at, P.R * (1 + i * 0.22), { from = 0.85, n = 0.9, life = 1 })
			X.ring(P, at, P.R * (1.1 + i * 0.35))
			X.sparks(P, onFloor(P, at, 0.6), P.R * 0.9, { n = 40 * P.q })
			spice(P, at + round(i * 2.4) * P.R * 0.5, P.R * 0.45)
			shake(P, 0.05 * P.weight)
		end)
	end
end
function SHAPE.eruption(P, list, wait, C)
	for i, at in list do
		local g = onFloor(P, at, 0)
		local L = if i == 1 then P else lighter(P, 2)
		-- (the floor lights from under before it goes)
		X.cool(L, g, L.R * 0.4, wait + 0.2, { flat = true, t0 = 0 })
		later(wait + (i - 1) * 0.07, function()
			C.hit(L, g + UP * 0.8, {})
			for j = 1, X.count(P, 6, 3) do
				local d = round(j * 1.05) * L.R * 0.25
				X.line(L, g + d * 0.3, g + d + UP * (5 + (j % 3) * 2) * P.s, 0.9, 0.08, 0.42, { grow = true, t0 = j * 0.015, linger = true })
			end
			if i == 1 then
				shake(P, 0.09 * P.weight, UP)
			end
		end)
	end
end
function SHAPE.spikes(P, list, wait, C)
	local kind = if C.throw == "seed" then "petal" elseif P.I.el == "frost" then "ice" elseif C.throw == "rock" then "stone" elseif C.throw == "plate" then "plate" elseif C.throw == "knife" then "thorn" elseif C.throw == "arrow" then "blade" elseif P.I.el == "void" or P.I.el == "blood" then "thorn" else "crystal"
	local at = list[1] or P.to
	later(wait, function()
		X.core(P, onFloor(P, at, 1), P.R * 0.6)
		X.spikes(P, at, P.R * 0.9, kind, { tall = 1.35, life = 1.2 + P.weight * 0.15 })
		X.ground(P, at, P.R * 0.55, { n = 0.6 })
		X.ring(P, at, P.R)
		X.sparks(P, onFloor(P, at, 0.6), P.R * 0.8)
		X.mark(P, at, P.R * 0.6, 2.5)
		shake(P, 0.08 * P.weight, UP)
	end)
end
-- it all goes in; then it all comes out
function SHAPE.implode(P, list, wait, C)
	local at = (list[1] or P.to) + UP * 1.2
	local pull = max(0.22, wait)
	for i = 1, X.count(P, 14 + P.weight * 2, 8) do
		local a = i * 2.4
		local from = at + V(cos(a), 0.2 + (i % 4) * 0.22, sin(a)) * P.R * (0.8 + (i % 3) * 0.2)
		X.line(P, from, at, 0.02, 0.26, 0.24, { t0 = pull * 0.6 * (i % 5) / 5, grow = true, fold = true, bend = across(flat(from - at)) * P.R * 0.35, bright = 5 })
	end
	X.dim(P, if P.weight >= 5 then 0.6 else 0.3, pull)
	X.ring(P, at, P.R * 0.6, { inward = true, life = pull })
	later(pull, function()
		C.hit(P, at, {})
		X.ring(P, at, P.R * 0.8, { up = true })
		shake(P, 0.09 * P.weight)
	end)
end

-- ══ from the sky ══
function SHAPE.meteor(P, list, wait, C)
	local at = list[1] or P.to
	local fall = clamp(wait, 0.3, 0.9)
	local side = across(P.dir)
	local top = at + UP * 46 - P.dir * 22 + side * 10
	X.seal(P, at, P.R * 0.6, wait + 0.1, { draw = wait * 0.6, figure = C.figure })
	throw(P, C, top, onFloor(P, at, 1), fall, { kind = if C.throw == "seed" then "seed" elseif C.throw == "shard" and P.I.el ~= "fire" and P.I.el ~= "earth" then "shard" else "rock", size = 3.2 + P.weight * 0.4, t0 = max(0, wait - fall) })
	later(wait, function()
		X.blow(P, onFloor(P, at, 1), P.weight, { R = P.R, spikes = if C.throw == "shard" and P.I.el ~= "fire" then (if P.I.el == "frost" then "ice" else "crystal") elseif C.throw == "seed" then "petal" else nil, ground = C.throw ~= "seed" })
		X.cool(P, at, P.R * 0.8, 1.6)
		shake(P, 0.14 * P.weight, -UP)
	end)
end
local function falling(P: any, C: any, at: Vector3, n: number, over: number, wait: number, len: number)
	local L = lighter(P, 2, X.REACH[max(1, P.weight - 2)])
	X.skyRain(P, at, P.R, n, { t0 = max(0, wait - 0.2), over = over, len = len, w = if C.throw == "arrow" then 0.16 else 0.34, lean = P.dir * -8, land = function(spot: Vector3, i: number)
		if i % 3 == 0 then
			C.hit(L, spot + UP * 0.5, { dir = P.dir, side = if i % 2 == 0 then 1 else -1 })
		else
			X.core(L, spot + UP * 0.4, 1.3, { rays = 0.7 })
			if C.throw == "arrow" then
				X.pins(P, spot, 0.3, 1, { life = 1 })
			elseif C.throw == "seed" then
				X.petals(P, spot, 1.4, 3, { rise = 1.4 })
			elseif not P.low then
				X.sparks(P, spot, 2.2, { n = 5 * P.q })
			end
		end
	end })
end
function SHAPE.rain(P, list, wait, C)
	local at = list[1] or P.to
	X.seal(P, at, P.R * 0.9, 1.4, { figure = C.figure, draw = 0.25 })
	falling(P, C, at, 14 + P.weight * 5, 0.9 + P.weight * 0.1, wait, 7)
	later(wait + 0.2, function()
		shake(P, 0.05 * P.weight)
	end)
end
-- it stands over them, and picks
function SHAPE.storm(P, list, wait, C)
	local at = list[1] or P.to
	local life = min(lasts(P, 5), 5)
	local high = at + UP * 22
	local s = X.sprites("ringdash", "plane")
	if s then
		for i = 1, if P.low then 1 else 2 do
			s.plane("ringdash", { own = P.me, at = high - UP * i, normal = -UP, life = life + 0.4, size = { { 0, P.R }, { 0.15, P.R * (2.4 - i * 0.5) }, { 1, P.R * (2.2 - i * 0.5) } }, alpha = { { 0, 0 }, { 0.1, 0.85 }, { 0.85, 0.7 }, { 1, 0 } }, color = P.hot, color1 = P.hue, bright = 1.6, spin = if i == 1 then 150 else -110 })
		end
	end
	X.dim(P, 0.3, min(life, 2))
	local n = X.count(P, 4 + life * 3, 5)
	local L = lighter(P, 1, X.REACH[max(1, P.weight - 1)] * 0.7)
	for i = 1, n do
		local spot = onFloor(P, at + round(i * 2.4) * P.R * math.sqrt(i / n) * 0.9, 0.3)
		later(wait + life * (i - 1) / n, function()
			local from = V(spot.X, high.Y, spot.Z) + round(i) * 3
			if C.throw == "arrow" or C.throw == "plate" or C.throw == "rock" then
				throw(P, C, from, spot, 0.14, { size = 1.4 })
			else
				X.bolt(P, from, spot, { w = 0.55, life = 0.22 })
				X.bolt(P, from, spot, { w = 0.2, life = 0.34, t0 = 0.05, color = P.hue })
			end
			later(0.1, function()
				C.hit(if i % 3 == 1 then L else lighter(P, 2), spot + UP * 0.4, { dir = -UP })
				shake(P, 0.03 * P.weight)
			end)
		end)
	end
end

-- ══ what holds them ══
function SHAPE.bind(P, list, wait, C)
	for i, at in list do
		later(wait + (i - 1) * 0.05, function()
			local g = onFloor(P, at, 0)
			local n = if P.low then 3 else 4
			for j = 1, n do
				local d = round(j / n * 2 * pi + 0.4)
				local foot = g + d * (3 + P.s)
				if C.throw == "seed" or P.I.el == "life" then
					X.line(P, foot, at + UP * 0.6, 0.5, 0.16, 1.2, { grow = true, linger = true, bend = UP * 1.6 + across(d) * 1.2, color = P.hue, color1 = P.hot, bright = 2 })
				elseif C.throw == "arrow" then
					X.pins(P, foot, 0.1, 1, { dir = -d, life = 1.2 })
					X.line(P, foot + UP * 1.6, at + UP * 0.4, 0.07, 0.07, 1.1, { grow = true, linger = true })
				else
					X.chain(P, foot, at + UP * 0.5, { hold = 0.8, mat = if C.throw == "shard" then M_.Neon else nil })
				end
			end
			X.core(P, at, 1.6 + P.weight * 0.3, { rays = 0.6 })
			X.ring(P, g, 3 + P.weight * 0.5)
			X.seal(P, g, 2.6 + P.weight * 0.3, 1.2, { figure = C.figure, draw = 0.12 })
			X.ground(P, g, 3 + P.s, { n = 0.5, from = 0.5, life = 0.9 })
		end)
	end
	later(wait, function()
		shake(P, 0.05 * P.weight)
	end)
end
-- a kindness, a shout or a curse is no blow, but whose it is still shows: something of the class's
-- own round the one it falls on. inward: it closes in on them
local GRACE: { [string]: (any, Vector3, number, boolean) -> () } = {
	rock = function(P, at, R, inward) -- stones jump round your feet
		X.spikes(P, at, R, "stone", { inward = inward, rings = { { 0.85, 6, 0.55 } }, life = 0.7 })
		X.dust(P, at, R, { n = 5 })
	end,
	shard = function(P, at, R, inward) -- two hard figures turn against each other
		X.frame(P, at + UP * 0.3, R * 0.8, { n = 6, life = 0.8, normal = UP, w = 0.1, spin = if inward then -1.2 else 1.2 })
		X.frame(P, at + UP * 1.1, R * 0.55, { n = 3, life = 0.7, normal = UP, w = 0.08, spin = if inward then 1.2 else -1.2, color = P.hot, t0 = 0.06 })
	end,
	knife = function(P, at, R, inward) -- quick thin strokes, crossing
		for i = 0, 2 do
			X.cut(P, at + UP * (0.3 + i * 0.5), (across(P.dir) + UP * (i - 1) * 0.7).Unit, R * 1.1, 0.16, 0.22, { t0 = i * 0.05 })
		end
	end,
	plate = function(P, at, R, inward) -- plates stand up round them
		X.plates(P, at, P.dir, 5, { life = 0.8, radius = R * 0.8, spread = 72 })
	end,
	arrow = function(P, at, R, inward) -- four marks point in, or out
		local g = onFloor(P, at, 0.14)
		for i = 0, 3 do
			local d = round(i * pi / 2 + pi / 4)
			local tip = g + d * R * (if inward then 0.55 else 1.15)
			for side = -1, 1, 2 do
				X.line(P, tip, tip + (d * (if inward then 1 else -1) + across(d) * side).Unit * R * 0.36, 0.26, 0.06, 0.6, { t0 = i * 0.03, grow = true, linger = true })
			end
		end
	end,
	seed = function(P, at, R, inward) -- petals
		X.petals(P, at, R * 0.8, 7, { rise = if inward then 1.4 else 3.6, inward = inward })
	end,
}
local function graced(P: any, C: any, at: Vector3, R: number, inward: boolean?)
	local f = GRACE[C.throw]
	if f then
		f(P, at, R, inward == true)
	end
end
function SHAPE.curse(P, list, wait, C)
	for i, at in list do
		later(wait + (i - 1) * 0.06, function()
			-- (a mark comes down on them and stays over their head)
			local over = at + UP * 4.2
			X.frame(P, over, 1.1 * P.s, { n = if C.throw == "shard" then 3 else 4, life = 1.3, normal = UP, w = 0.1 })
			X.frame(P, over, 0.7 * P.s, { n = 3, life = 1.2, normal = UP, w = 0.08, spin = -1, color = P.hot, t0 = 0.08 })
			for j = 1, X.count(P, 6, 3) do
				local d = round(j * 1.05)
				X.line(P, over + d * 0.9, onFloor(P, at, 0.2) + d * 1.6, 0.22, 0.03, 0.7, { grow = true, linger = true, t0 = j * 0.02, color = P.hue, color1 = P.deep, bend = d * 0.8 })
			end
			X.spikes(P, at, 2.4 + P.weight * 0.3, "thorn", { inward = true, rings = { { 0.9, 7, 0.9 } }, life = 0.9 })
			X.core(P, at, 1.8, { rays = 0.6 })
			X.mark(P, at, 2.4, 1.6)
			graced(P, C, at, 2.8, true)
		end)
	end
end
function SHAPE.taunt(P, list, wait, C)
	later(wait, function()
		-- (a shout: three walls of air, one after another, and everyone's eyes come round)
		for i = 0, 2 do
			X.ring(P, P.at, P.R * (0.7 + i * 0.35), { t0 = i * 0.09 })
		end
		X.ring(P, P.at + UP, P.R * 0.6, { up = true, t0 = 0.02 })
		X.core(P, P.at + UP * 1.2, 2.4 + P.weight * 0.5, { soft = true })
		X.shockwall(P, P.at, P.R * 0.8, { h = 0.7 })
		if P.weight >= 4 then
			X.ground(P, P.at, 3 + P.weight, { n = 0.5 })
		end
		X.plates(P, P.at, P.dir, 3, { life = 0.6, radius = 2.4 })
		for i, at in list do
			X.line(P, at + UP * 5, at + UP * 2.6, 0.5, 0.05, 0.7, { t0 = 0.15 + i * 0.04, grow = true, linger = true, bright = 5 })
		end
		graced(P, C, P.at, 4 + P.weight * 0.4)
		shake(P, 0.09 * P.weight)
	end)
end
-- a piece of ground that is theirs for a while
function SHAPE.field(P, list, wait, C)
	local at = onFloor(P, if P.I.def.center == "self" then P.at else (list[1] or P.to), 0)
	local life = lasts(P)
	later(wait, function()
		local id = nameOf(P)
		if string.find(id, "smoke", 1, true) or string.find(id, "mist", 1, true) or string.find(id, "fog", 1, true) or string.find(id, "haze", 1, true) then
			-- (a pot of smoke: no light in it at all)
			X.dust(P, at, 4, { n = 8 })
			X.smoke(P, at, P.R * 0.95, life)
			return
		end
		X.core(P, at + UP * 0.8, P.R * 0.45, { rays = 0.4 })
		X.ring(P, at, P.R)
		X.seal(P, at, P.R * 0.92, life, { figure = C.figure, draw = 0.3, thick = 1.6 })
		if C.throw == "shard" then
			X.spikes(P, at, P.R * 0.95, if P.I.el == "frost" then "ice" else "crystal", { rings = { { 1, 9, 0.7 } }, life = life })
		elseif C.throw == "plate" then
			X.spikes(P, at, P.R * 0.95, "plate", { rings = { { 1, 8, 0.7 } }, life = life })
		elseif C.throw == "seed" then
			X.spikes(P, at, P.R * 0.95, "petal", { rings = { { 1, 12, 0.6 } }, life = life })
		elseif C.throw == "arrow" then
			X.pins(P, at, P.R * 0.95, 6 + P.weight, { life = life })
		elseif C.throw == "knife" then
			X.spikes(P, at, P.R * 0.95, "thorn", { rings = { { 1, 12, 0.6 } }, inward = true, life = life })
		else
			X.ground(P, at, P.R, { from = 0.8, life = life })
		end
		-- (it breathes once a second: that it is still there, and how far it goes)
		for i = 1, floor(life) - 1 do
			later(i, function()
				X.ring(P, at, P.R * 0.82, { life = 0.6 })
				local c = X.count(P, 4, 2)
				for j = 1, c do
					local spot = at + round(j / c * 2 * pi + i) * P.R * (0.3 + (j % 3) * 0.2)
					if C.throw == "seed" then
						X.petals(P, spot, 1.6, 3, { rise = 2.6 })
					else
						X.line(P, spot, spot + UP * (2 + P.s), 0.3, 0.03, 0.5, { grow = true, linger = true })
					end
				end
			end)
		end
	end)
end
function SHAPE.wall(P, list, wait, C)
	local at = list[1] or (P.at + P.dir * 8)
	local d = toward(P, at)
	local side = across(d)
	local wide = clamp(tonumber(P.I.def.width) or 14, 8, 26)
	local life = lasts(P)
	local n = X.count(P, clamp(floor(wide / 2.2), 5, 10), 5)
	local kind = if C.throw == "plate" then "plate" elseif C.throw == "seed" then "petal" elseif P.I.el == "frost" then "ice" elseif C.throw == "shard" then "crystal" elseif C.throw == "arrow" then "blade" elseif C.throw == "knife" then "thorn" else "stone"
	later(wait, function()
		for i = 1, n do
			local slot = i - (n + 1) / 2
			X.spikes(P, at + side * slot * wide / n, 0.9, kind, { t0 = math.abs(slot) * 0.03, life = life, rings = { { 0.4, 3, 2.2 } }, tall = 2.2 })
		end
		X.split(P, at - side * wide / 2, at + side * wide / 2, { w = 1, life = 0.8 })
		X.ring(P, at, wide * 0.5)
		X.stroke(P, onFloor(P, at - side * wide / 2, 0.12) - d * 1.4, onFloor(P, at + side * wide / 2, 0.12) - d * 1.4, 0.16, { draw = 0.15, hold = life - 0.4, fade = 0.3, flat = 0.3 })
		shake(P, 0.06 * P.weight)
	end)
end

-- ══ for themselves and their own ══
-- what goes round a caster while a guard is up: C.guard
local GUARD: { [string]: (any, number) -> () } = {}
FxMoves.GUARD = GUARD
function GUARD.ribs(P, life)
	X.satellites(P, me(P), if P.low then 3 else 5, { kind = "shard", life = life, R = 3, turns = 0.5, h = 0.4 })
end
function GUARD.shade(P, life)
	X.satellites(P, me(P), 3, { kind = "knife", life = life, R = 2.6, turns = 1.1, h = 0.3 })
end
function GUARD.stone(P, life)
	X.satellites(P, me(P), if P.low then 3 else 5, { kind = "rock", life = life, R = 3, turns = 0.35, h = 0.2, size = 0.8 })
end
function GUARD.plates(P, life)
	X.plates(P, P.at + UP * 0.2, P.dir, 6, { life = life, spread = 60, radius = 2.8, follow = me(P), at = P.at, turns = 0.12, clear = 0.45 })
end
function GUARD.marks(P, life)
	X.satellites(P, me(P), 4, { kind = "arrow", life = life, R = 2.8, turns = 0.6, h = 1 })
end
function GUARD.petals(P, life)
	X.satellites(P, me(P), if P.low then 4 else 7, { kind = "seed", life = life, R = 2.8, turns = 0.4, h = 0.3, size = 0.8 })
end
-- those it reaches besides the caster (healed, guarded)
local function friends(P: any): { Vector3 }
	local list = {}
	for _, at in P.I.healed or {} do
		if (at - P.at).Magnitude > 2.5 and #list < (if P.low then 3 else 6) then
			table.insert(list, at)
		end
	end
	return list
end
local function selfBurst(P: any, C: any, k: number)
	X.core(P, P.at + UP * 0.4, 2 + P.weight * 0.5 * k, { soft = true })
	X.ring(P, P.at, (3 + P.weight) * k)
	X.seal(P, P.at, (2.4 + P.weight * 0.4) * k, 0.8, { figure = C.figure, draw = 0.15 })
end
function SHAPE.ward(P, list, wait, C)
	later(wait, function()
		selfBurst(P, C, 1)
		GUARD[C.guard](P, lasts(P))
		for _, at in friends(P) do
			X.ring(P, at, 3)
			X.line(P, P.at + UP, at + UP, 0.1, 0.3, 0.5, { grow = true, linger = true, bend = UP * 2 })
		end
	end)
end
function SHAPE.dome(P, list, wait, C)
	local at = if P.I.def.center == "aim" and list[1] then list[1] else P.at
	local life = lasts(P)
	local R = clamp(tonumber(P.I.radius) or 10, 6, 24)
	later(wait, function()
		selfBurst(P, C, 1.2)
		X.dome(P, at, R, life, { w = if C.throw == "plate" then 0.24 elseif C.throw == "knife" then 0.08 else 0.14, tr = 0.4 })
		X.ring(P, at, R * 0.9)
		if C.throw == "plate" then
			X.spikes(P, at, R, "plate", { rings = { { 1, 10, 0.9 } }, life = life })
		elseif C.throw == "seed" then
			X.spikes(P, at, R, "petal", { rings = { { 1, 12, 0.8 } }, life = life })
		elseif C.throw == "shard" then
			X.spikes(P, at, R, if P.I.el == "frost" then "ice" else "crystal", { rings = { { 1, 8, 0.7 } }, life = life })
		elseif C.throw == "rock" then
			X.ground(P, at, R, { from = 0.9, life = life })
		elseif C.throw == "arrow" then
			X.pins(P, at, R, 8, { life = life })
		end
		shake(P, 0.05 * P.weight)
	end)
end
-- it comes up out of them, and stays round their feet
function SHAPE.aura(P, list, wait, C)
	later(wait, function()
		local life = lasts(P, 6)
		selfBurst(P, C, 1.15)
		local at = me(P)
		for i = 1, X.count(P, 7 + P.weight, 5) do
			local d = round(i * 2.4)
			local f = onFloor(P, P.at, 0) + d * (1.4 + (i % 3) * 0.7)
			X.line(P, f, f + UP * (4 + (i % 4) * 1.6) * P.s, if C.throw == "rock" or C.throw == "plate" then 0.8 else 0.4, 0.04, 0.5, { t0 = i * 0.02, grow = true, linger = true, bend = across(d) * 0.8 })
		end
		if C.throw == "rock" or C.throw == "plate" then
			X.ground(P, P.at, 3 + P.weight * 0.8, { n = 0.8 })
		elseif C.throw == "seed" then
			X.petals(P, P.at, 4, 12, { rise = 5, life = 1.5 })
		end
		if P.weight >= 4 then
			X.shafts(P, P.at, 5 + P.weight)
			X.ring(P, P.at + UP, 4 + P.weight, { up = true, t0 = 0.06 })
		end
		GUARD[C.guard](P, life)
		-- (and a wisp now and then, wherever they go)
		for i = 1, floor(life / 0.9) do
			later(i * 0.9, function()
				local c = at()
				local f = V(c.X, c.Y - 2.9, c.Z)
				for j = 1, 2 do
					local d = round(i * 2 + j * 3.1) * 1.3
					X.line(P, f + d, f + d + UP * 3, 0.25, 0.03, 0.5, { grow = true, linger = true, tr = 0.3 })
				end
			end)
		end
		shake(P, 0.05 * P.weight)
	end)
end
function SHAPE.haste(P, list, wait, C)
	later(wait, function()
		X.core(P, P.at, 2 + P.weight * 0.4, { soft = true })
		X.ring(P, P.at, 3 + P.weight)
		X.clones(P, 3, { life = 0.4, every = 0.07 })
		local back = -flat(P.dir)
		for i = 1, X.count(P, 9, 5) do
			local off = across(P.dir) * ((i % 5) - 2) * 0.6 + UP * ((i % 4) * 0.7 - 1.2)
			X.line(P, P.at + off + back * 0.6, P.at + off + back * (5 + (i % 3) * 1.5), 0.24, 0.01, 0.34, { t0 = i * 0.015, grow = true, fold = true, bright = 5 })
		end
		X.satellites(P, me(P), 2, { kind = "line", life = min(lasts(P), 4), R = 1.7, turns = 1.6, h = -2.2 })
		X.dust(P, P.at, 3.4, { n = 6 })
		graced(P, C, P.at, 3)
	end)
end
-- light climbs slowly, on everyone it reaches
local function mending(P: any, C: any, at: Vector3, big: boolean)
	local g = onFloor(P, at, 0)
	for j = 1, X.count(P, if big then 6 else 4, 3) do
		local o = round(j * 2.1) * (0.9 + (j % 3) * 0.4)
		X.line(P, g + o, g + o + UP * (4.6 + (j % 3) * 1.3) * P.s, 0.34, 0.04, 1, { t0 = j * 0.05, grow = true, linger = true, bend = across(round(j * 2.1)) * 0.6, tr = 0.2, bright = 3 })
	end
	if P.soft then
		X.blessed(P, at)
	else
		X.petals(P, g + UP * 0.4, 2.4, if big then 8 else 4, { rise = 4, life = 1.4 })
	end
	X.seal(P, g, 2.2 + P.weight * 0.2, 1.1, { figure = "healer", draw = 0.25 })
end
function SHAPE.renew(P, list, wait, C)
	later(wait, function()
		X.core(P, P.at + UP * 0.4, 1.8 + P.weight * 0.4, { soft = true })
		X.ring(P, P.at, P.R * 0.8)
		graced(P, C, P.at, 3)
		mending(P, C, P.at, true)
		if P.weight >= 5 then
			-- (the room fills with it: one column down on the caster, light standing up all round, and it stays)
			X.beam(P, P.at + UP * 46, P.at - UP * 2, 1.5 + P.weight * 0.35, { hold = 0.7 })
			X.shafts(P, P.at + UP * 2, 13, { t0 = 0.1, alpha = 0.7, life = 1.6 })
			for i = 1, X.count(P, 10, 5) do
				local g = onFloor(P, P.at + round(i * 2.4) * (6 + i % 4 * 3.4), 0)
				X.line(P, g, g + UP * (9 + i % 3 * 5), 0.7, 0.05, 1.5, { t0 = 0.14 + i * 0.035, grow = true, linger = true, tr = 0.25, bright = 3 })
			end
			X.petals(P, P.at + UP * 0.6, 12, 26, { rise = 6, life = 2 })
			X.ring(P, P.at, P.R * 1.5, { t0 = 0.12 })
		end
		for i, at in friends(P) do
			X.line(P, P.at + UP * 1.4, at + UP * 0.6, 0.1, 0.4, 0.6, { t0 = i * 0.05, grow = true, linger = true, bend = UP * 2.4 })
			later(0.12 + i * 0.05, function()
				mending(P, C, at, false)
			end)
		end
	end)
end
function SHAPE.motes(P, list, wait, C)
	-- (seeds of light: they leap out of the hands, one to each friend and the rest about the floor, and
	-- something opens where each comes down)
	later(wait, function()
		X.core(P, P.at + UP * 0.8, 1.6 + P.weight * 0.3, { soft = true })
		graced(P, C, P.at, 2.4)
		local ends = { P.at }
		for _, at in friends(P) do
			table.insert(ends, at)
		end
		for i = 1, X.count(P, P.tier * 2 + (if P.weight >= 4 then 1 else 0), 2) do
			table.insert(ends, P.at + round(i * 2.4 + 0.6) * (4 + (i % 3) * (1.4 + P.weight * 0.7)))
		end
		for i, at in ends do
			local g = onFloor(P, at, 0.3)
			local time = 0.32 + i * 0.03
			X.missile(P, P.at + UP * 1.4, g, time, "seed", { size = 0.62 + P.tier * 0.07, arc = UP * (2.4 + P.tier * 0.7 + i % 3 * 1.4) })
			later(time, function()
				X.petals(P, g, 1.5 + P.weight * 0.25, 4 + P.weight, { rise = 3, life = 1.3 })
				X.line(P, g, g + UP * (2.6 + P.weight * 0.6), 0.3, 0.03, 0.8, { grow = true, linger = true, tr = 0.2, bright = 3 })
				if P.weight >= 3 then
					X.ring(P, g, 2 + P.weight * 0.3)
				end
				if i <= 1 + #friends(P) then
					X.blessed(P, at)
				end
			end)
		end
	end)
	later(wait, function()
		X.satellites(P, me(P), 5, { kind = "seed", life = lasts(P, 6), R = 3.4, turns = 0.35, h = 1.2, size = 0.7 })
	end)
end
-- everything wrong is thrown off them, outward and up
function SHAPE.cleanse(P, list, wait, C)
	later(wait, function()
		X.core(P, P.at + UP * 0.4, 2.4, { soft = true })
		X.ring(P, P.at, P.R * 0.9)
		X.ring(P, P.at + UP * 1.5, P.R * 0.5, { up = true })
		local all = { P.at }
		for _, at in friends(P) do
			table.insert(all, at)
		end
		for _, at in all do
			for j = 1, X.count(P, 6, 3) do
				local d = round(j * 1.05)
				X.line(P, at + d * 0.8 - UP, at + d * 3.4 + UP * 2.4, 0.3, 0.02, 0.5, { grow = true, fold = true, bend = UP * -0.8, t0 = j * 0.015 })
			end
			X.petals(P, at, 2.6, 5, { rise = 4.4 })
			graced(P, C, at, 3)
		end
	end)
end
-- what goes round them, and bites
function SHAPE.orbit(P, list, wait, C)
	local life = lasts(P)
	local R = clamp(tonumber(P.I.radius) or 7, 4, 12) * 0.7
	later(wait, function()
		selfBurst(P, C, 1.2)
		X.satellites(P, me(P), X.count(P, clamp(tonumber(P.I.def.count) or 5, 3, 7), 3), { kind = C.throw, life = life, R = R, turns = 0.75, h = 0.4, size = 1.25, tail = true })
		if P.weight >= 4 and C.throw ~= "knife" then
			X.satellites(P, me(P), 3, { kind = C.throw, life = life, R = R * 0.6, turns = -0.9, h = 1.7, size = 0.8, tail = true })
		end
	end)
end
-- those who come when they're called: client/SkillFx builds them, this is only their coming
local function arrival(P, list, wait, C)
	local at = P.at + P.dir * 5
	-- (what comes says how it comes: birds out of the sky, a rank of shields, soldiers up out of a seal each)
	local made = P.I.def.construct
	local style = if type(made) == "table" then made.style else nil
	local army = clamp(tonumber(P.I.def.army) or 1, 1, if P.low then 3 else 6)
	if style == "hawk" and army > 1 then
		for i = 1, army do
			local off = across(P.dir) * (i - (army + 1) / 2) * 2.8
			local down = at + off + P.dir * (i % 2) * 2
			local high = down + UP * (17 + (i % 3) * 3) - P.dir * 9 + off * 0.6
			X.line(P, high, onFloor(P, down, 1.6), 0.05, 0.75, 0.34, { t0 = max(0, wait - 0.1) + i * 0.06, grow = true, fold = true, bend = P.dir * 4 - UP * 3, color = P.hue, color1 = P.hot, bright = 4 })
			later(wait + i * 0.06 + 0.16, function()
				X.core(P, onFloor(P, down, 1.4), 1.3, { rays = 0.4 })
				X.dust(P, down, 2.4, { n = 4 })
			end)
		end
		later(wait + 0.2, function()
			X.petals(P, at + UP * 3, 5, if P.low then 5 else 12)
			shake(P, 0.05 * P.weight)
		end)
		return
	elseif army > 1 and (style == "knight" or style == "sentinel" or style == "horde") then
		for i = 1, army do
			local row = if style == "horde" then (i - 1) % 2 else 0
			local spot = at + across(P.dir) * (i - (army + 1) / 2) * (if style == "horde" then 2.2 else 3) - P.dir * row * 3
			later(wait + math.abs(i - (army + 1) / 2) * 0.06, function()
				X.seal(P, spot, 1.7, 1.1, { figure = C.figure, draw = 0.14 })
				X.line(P, onFloor(P, spot, 0.1), onFloor(P, spot, 0.1) + UP * 6, 1.1, 0.1, 0.4, { grow = true, linger = true, color = P.hot, color1 = P.hue, tr = 0.25 })
				X.dust(P, spot, 2, { n = 3 })
			end)
		end
		later(wait + 0.18, function()
			if style == "sentinel" then
				-- (the shields lock: one wall of them, and the clap of it)
				X.plates(P, at + P.dir * 1.6 + UP * 0.6, P.dir, army + 1, { life = 1.1, radius = army * 0.9, size = 1.7 * P.s })
				X.shockwall(P, at + P.dir * 1.6, 4)
			elseif style == "horde" then
				X.split(P, at - across(P.dir) * army * 1.2, at + across(P.dir) * army * 1.2, { w = 0.5, speed = 120, life = 0.9 })
				X.ring(P, at, 7 + P.weight)
			else
				X.cut(P, at + UP * 2.4, across(P.dir), army * 1.5, 0.3, 0.24)
				X.ring(P, at, 4 + P.weight)
			end
			if P.weight >= 5 then
				X.dim(P, 0.6, 0.5)
				X.shafts(P, at, 10)
			end
			shake(P, 0.07 * P.weight)
		end)
		return
	end
	later(wait, function()
		X.seal(P, at, 4 + P.weight * 0.5, 1.3, { figure = C.figure, draw = 0.2, thick = 1.5 })
		X.core(P, at, 2.4 + P.weight * 0.4, { rays = 0.45 })
		X.ring(P, at, 5 + P.weight)
		X.spikes(P, at, 4 + P.weight * 0.6, if C.throw == "seed" then "petal" elseif C.throw == "plate" then "plate" elseif C.throw == "shard" then "crystal" elseif C.throw == "knife" then "thorn" else "stone", { rings = { { 0.95, 10, 0.9 } }, life = 0.9 })
		X.dust(P, at, 6)
		if P.weight >= 5 then
			X.dim(P, 0.6, 0.5)
			X.shafts(P, at, 10)
			X.sparks(P, onFloor(P, at, 0.6), 9)
		end
		shake(P, 0.06 * P.weight)
	end)
end
SHAPE.construct, SHAPE.legion = arrival, arrival

-- ══ the body goes ══
function SHAPE.dash(P, list, wait, C)
	local to = list[1] or P.to
	local d = toward(P, to)
	local past = V(to.X, P.at.Y, to.Z) + d * 3
	X.smear(P, P.at, past, { t0 = max(0, wait - 0.06), w = 0.3 + P.weight * 0.1, n = 9, life = 0.24 })
	X.clones(P, 3, { life = 0.3, color = if C.throw == "knife" then P.dark else nil })
	X.dust(P, P.at, 3, { n = 6 })
	if string.find(nameOf(P), "lantern") then
		-- (lanterns light along the road, one after another, and stay lit a while)
		local s = X.sprites("glow")
		for i = 1, if P.low then 2 else 4 do
			local spot = onFloor(P, P.at:Lerp(past, i / 5) + across(d) * (if i % 2 == 0 then 1.6 else -1.6), 1.9)
			X.frame(P, spot, 0.55, { n = 4, life = 1.6, t0 = i * 0.07, normal = UP, w = 0.09, color = P.hot })
			X.frame(P, spot + UP * 0.8, 0.4, { n = 4, life = 1.5, t0 = i * 0.07 + 0.03, normal = UP, w = 0.07, color = P.hue })
			if s then
				s.emit("glow", { own = P.me, at = spot + UP * 0.4, delay = i * 0.07, life = 1.7, size = { { 0, 0.4 }, { 0.1, 2.4 }, { 0.8, 2 }, { 1, 0.6 } }, alpha = { { 0, 0 }, { 0.08, 0.9 }, { 0.8, 0.6 }, { 1, 0 } }, color = P.hot, color1 = P.hue, bright = 2.4 })
			end
		end
	end
	if C.throw == "rock" or C.throw == "plate" then
		later(wait, function()
			X.split(P, P.at + d * 2, past, { w = 0.7 + P.weight * 0.12, speed = 160, life = 0.7 })
		end)
	end
	if C.throw == "plate" then
		X.plates(P, to - d * 2, d, 3, { t0 = max(0, wait - 0.1), life = 0.5, out = true, radius = 1.4 })
	end
	later(wait, function()
		C.hit(P, to, { dir = d })
		shake(P, 0.07 * P.weight, d)
	end)
	for i = 2, #list do
		later(wait + i * 0.03, function()
			C.hit(lighter(P, 2), list[i], { dir = d, side = -1 })
		end)
	end
end
-- here, then there: a shape shuts where they were and the same one opens where they are
function SHAPE.blink(P, list, wait, C)
	local to = P.I.to
	local strikes = P.I.def.power ~= nil and P.I.def.kind ~= "blink" and #P.targets > 0
	local function door(at: Vector3, closing: boolean, t0: number)
		if C.throw == "shard" or C.throw == "arrow" then
			X.frame(P, at, 2.6 * P.s, { n = if C.throw == "shard" then 6 else 4, life = 0.34, normal = P.dir, t0 = t0, w = 0.12, spin = if closing then -1 else 1 })
			X.ring(P, at, 3 + P.s, { up = true, normal = P.dir, lift = 0, t0 = t0, life = 0.4 })
		elseif C.throw == "seed" then
			X.petals(P, at, 2.6, 9, { inward = closing, rise = 3, t0 = t0, life = 0.7 })
			X.seal(P, at, 2.4, 0.7, { figure = "healer", t0 = t0, draw = 0.1 })
		else
			X.cut(P, at, (UP + across(P.dir) * 0.2).Unit, 3.4 * P.s, 0.3, 0.3, { t0 = t0 })
		end
		X.core(P, at, 2 + P.s, { rays = 0.6, t0 = t0 })
		X.sparks(P, at, 3, { t0 = t0, n = 12 * P.q })
	end
	door(P.at, true, 0)
	door(to, false, 0.07)
	X.clones(P, 2, { life = 0.3, color = P.dark })
	X.line(P, P.at, to, 0.02, 0.24, 0.24, { t0 = 0.03, grow = true, fold = true })
	later(0.09, function()
		graced(P, C, to, 2.6)
	end)
	if strikes then
		later(max(0.1, wait), function()
			C.hit(P, list[1], { dir = P.dir })
		end)
	end
end
-- up, and down on them
function SHAPE.leap(P, list, wait, C)
	local to = list[1] or P.to
	local d = toward(P, to)
	X.ring(P, P.at, 3 + P.weight)
	X.dust(P, P.at, 4, { n = 7 })
	X.ground(P, P.at, 2.6 + P.s, { n = 0.5, life = 0.6 })
	local top = P.at:Lerp(to, 0.55) + UP * 9
	X.smear(P, P.at, top, { w = 0.4, n = 6, life = 0.24, bend = UP * 1.5 })
	X.smear(P, top, to, { t0 = max(0, wait - 0.07), w = 0.5 + P.weight * 0.08, n = 8, life = 0.2, bend = d * 1.5 })
	later(wait, function()
		C.hit(P, onFloor(P, to, 0.8), { dir = if C.throw == "rock" then nil else d })
		if C.throw == "arrow" then
			for i = 1, 5 do
				throw(P, C, top, onFloor(P, to + round(i * 1.26) * P.R * 0.5, 0.3), 0.16, { t0 = i * 0.03, size = 0.8 })
			end
		end
		shake(P, 0.1 * P.weight, -UP)
	end)
end
return FxMoves
