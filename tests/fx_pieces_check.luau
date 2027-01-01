--[[
	EVERY MOVE IS DRAWN, AND THE SHARED EFFECT PIECES KEEP THEIR LIMITS (client/FxPieces, FxMoves,
	FxHands through the real client/SkillFx on the offline effect rig):
	  - every shape an ability can have, in each of the six classes' hands: its wind-up draws, its
	    landing draws, nothing fails, and nothing is left when it is over
	  - the six hands are told apart: no two draw one shape out of the same things
	  - one move is told from the next: the last touches are all used, and no one of them by most
	  - size follows the blow: a light one draws less than a skill, a skill less than an ultimate
	  - the white middle is small and gone in a quarter of a second
	  - one black frame at most in two seconds, only for your own, never with the setting off; the
	    world's dimming comes back up
	  - sixteen people's ultimates at once: everything under its cap on High and on Low, Low lighter
	Run: lune run tests/fx_pieces_check [numbers]      (numbers: also print what they cost)
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("../tools/vfx/fx_harness")
local V = roblox.Vector3.new
local NUMBERS = process.args[1] == "numbers"
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil and extra ~= "" then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local function P(v: any)
	return { v.X, v.Y, v.Z }
end
local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
local WEAPON = { fighter = "plain_katana", mage = "mana_staff", assassin = "shadowglass", tanker = "riot_shield", healer = "medic_scepter", ranger = "yew_longbow" }

local at, to = V(0, 3, 5), V(0, 3, -7)
local function message(ab: any, class: string, o: any?): any
	o = o or {}
	return {
		fx = "ability", ability = ab.id, element = o.element or ab.element, kind = ab.kind, shape = ab.shape, tier = o.tier or ab.tier, slot = o.slot or ab.slot, casterClass = class,
		grade = o.grade, player = o.player or 1, rank = 6, at = P(o.at or at), dir = { 0, 0, -1 }, floor = 0, radius = ab.radius, range = ab.range, duration = math.min(ab.duration or 2, 2), to = P(o.to or to),
		targets = { P(o.to or to), P((o.to or to) + V(5, 0, 2)) }, healed = { P(o.at or at) },
	}
end
-- ── sixteen people's ultimates together ──
local function crowd(tier: string, people: number): any
	local g = H.new({ tier = tier, step = 1 / 30 })
	local GX, GF, GS = g.optional("FxPieces"), g.CombatFx, g.SkillFx
	local ults = {}
	for _, class in CLASSES do
		for _, ab in g.Abilities.list do
			if ab.slot == "G" and ab.class == class and ab.tier == 6 and ab.kind ~= "construct" then
				table.insert(ults, { ab, class })
				break
			end
		end
	end
	local emitted, window = 0, {}
	g.onEmit = function(_, n)
		emitted += n or 1
		table.insert(window, { g.now(), n or 1 })
	end
	local fault = nil
	g.onError = function(e)
		fault = fault or tostring(e)
	end
	g.onWarn = g.onError
	g.casterModel = g.rig("plain_katana", V(0, 3, 12), 2)
	g.player = { Character = g.casterModel, UserId = 1 }
	local top = { parts = 0, sprites = 0, planes = 0, lines = 0, lights = 0, particles = 0 }
	local worst, total, frames = 0, 0, 0
	for i = 1, people do
		local u = ults[(i - 1) % #ults + 1]
		local a = i / people * 2 * math.pi
		local from = if i == 1 then V(0, 3, 12) else V(math.cos(a) * 24, 3, math.sin(a) * 24 - 10)
		local goal = V(math.cos(a) * 7, 3, math.sin(a) * 7 - 10)
		g.at(0.02 + i * 0.03, function()
			local m = message(u[1], u[2], { player = i, at = from, to = goal, grade = 3 })
			m.fx, m.cast = "abilityCast", 0.4
			GS.cast(m)
		end)
		g.at(0.45 + i * 0.03, function()
			GS.play(message(u[1], u[2], { player = i, at = from, to = goal, grade = 3 }))
		end)
	end
	local made0 = GX.made
	while g.now() < 4 do
		local c0 = os.clock()
		g.advance(g.now() + 1 / 30)
		local ms = (os.clock() - c0) * 1000
		worst, total, frames = math.max(worst, ms), total + ms, frames + 1
		local c = GF.counts()
		top.parts = math.max(top.parts, c.forms)
		top.sprites = math.max(top.sprites, c.sprites or 0)
		top.planes = math.max(top.planes, c.planes or 0)
		top.lights = math.max(top.lights, c.lightsOn or 0)
		top.lines = math.max(top.lines, GX.linesOut())
		local sum = 0
		for k = #window, 1, -1 do
			if g.now() - window[k][1] <= 1 then
				sum += window[k][2]
			else
				table.remove(window, k)
			end
		end
		top.particles = math.max(top.particles, sum)
	end
	g.advance(g.now() + 14)
	local c = GF.counts()
	return { top = top, fault = fault, left = c.parts + c.forms + (c.sprites or 0) + (c.planes or 0), worst = worst, mean = total / frames, pieces = GX.made - made0, solid = GX.SOLID[tier], line = GX.LINES[tier], caps = g.FxSprites.caps() }
end
-- (each in a process of its own: one rig to a process)
if process.args[1] == "crowd" then
	print(serde.encode("json", crowd(process.args[2], tonumber(process.args[3]) or 1)))
	process.exit(0)
end

local h = H.new({ tier = "high", step = 1 / 30 })
local SkillFx, X, Hands, Moves = h.SkillFx, h.optional("FxPieces"), h.optional("FxHands"), h.optional("FxMoves")
local CombatFx, PostFx, Sprites = h.CombatFx, h.optional("PostFx"), h.FxSprites
check(X and Hands and Moves, "client/FxPieces, FxHands and FxMoves load")
local errors: { string } = {}
h.onError = function(e)
	table.insert(errors, tostring(e))
end
h.onWarn = function(t)
	table.insert(errors, tostring(t))
end

-- ── the black frame and the dimming ──
do
	h.casterModel = h.rig("plain_katana", at, 2)
	h.player = { Character = h.casterModel, UserId = 1 }
	h.advance(3)
	local p = X.look({ at = at, dir = V(0, 0, -1), element = "void", me = true, floor = 0, tier = 6, ult = true })
	local n = 0
	for _ = 1, 40 do -- (eight seconds, five blows a second)
		if X.impactFrame(p, to, {}) then
			n += 1
		end
		h.advance(h.now() + 0.2)
	end
	check(n >= 3 and n <= 4, string.format("forty big blows in eight seconds: %d black frames", n))
	h.advance(h.now() + 3)
	local other = X.look({ at = at, dir = V(0, 0, -1), element = "void", me = false, floor = 0, tier = 6, ult = true })
	check(not X.impactFrame(other, to, {}), "none for somebody else's")
	local q = CombatFx.quality
	CombatFx.quality = function(...)
		local r = table.clone(q(...))
		r.effects = false
		return r
	end
	check(not X.impactFrame(p, to, {}), "none with \"Screen shake and flashes\" off")
	CombatFx.quality = q
	-- (the last blow's film stands close to a body: its white shape was one blot over the whole picture)
	h.advance(h.now() + 3)
	local Cin = h.optional("Cinematics") :: any
	local was = Cin.active
	Cin.active = function()
		return true
	end
	check(not X.impactFrame(p, to, {}), "none while a film has the camera")
	Cin.active = was
	check(X.impactFrame(p, to, {}), "and one again after it")
	h.advance(h.now() + 1)
	X.dim(p, 1, 0.3)
	h.advance(h.now() + 0.15)
	local low = PostFx.state().dim or 0
	h.advance(h.now() + 1.6)
	check(low > 0.3 and (PostFx.state().dim or 0) < 0.02, string.format("the world dims for a big blow and comes back (%.2f, then %.2f)", low, PostFx.state().dim or 0))
end

-- ── what is drawn, by the piece's own name ──
local seen: { [string]: number } = {}
local names = {}
for k, f in X do
	if type(f) == "function" and k ~= "look" and k ~= "later" and k ~= "heat" and k ~= "count" and k ~= "onFloor" and k ~= "flat" and k ~= "round" and k ~= "sprites" and k ~= "_load" then
		table.insert(names, k)
	end
end
for _, k in names do
	local f = X[k]
	X[k] = function(...)
		local a = { ... }
		local key = k
		if k == "spikes" then
			key ..= ":" .. tostring(a[4])
		elseif k == "missile" then
			key ..= ":" .. tostring(a[6])
		elseif k == "seal" then
			key ..= ":" .. tostring(a[5] and a[5].figure)
		elseif k == "satellites" then
			key ..= ":" .. tostring(a[4] and a[4].kind)
		end
		seen[key] = (seen[key] or 0) + 1
		return f(...)
	end
end

local shapes, one = {}, {}
for _, ab in h.Abilities.list do
	if ab.shape and not one[ab.shape] then
		one[ab.shape] = ab
		table.insert(shapes, ab.shape)
	end
end
table.sort(shapes)
local missing = {}
for _, s in shapes do
	if not Moves.SHAPE[s] then
		table.insert(missing, s)
	end
end
check(#missing == 0, string.format("each of the %d shapes an ability has is drawn", #shapes), table.concat(missing, ", "))

local function cast(ab: any, class: string, o: any?)
	local m = message(ab, class, o)
	m.fx, m.cast, m.targets, m.to = "abilityCast", 0.4, nil, nil
	SkillFx.cast(m)
end
local function out(): (number, string)
	local c = CombatFx.counts()
	return c.parts + c.forms + (c.sprites or 0) + (c.planes or 0), string.format("%d parts, %d sprites, %d planes", c.parts + c.forms, c.sprites or 0, c.planes or 0)
end

-- ── every shape in every hand ──
local noWind, noBody, bad, left, kits = {}, {}, {}, {}, {}
for _, class in CLASSES do
	h.reset()
	h.casterModel = h.rig(WEAPON[class], at, 2)
	h.player = { Character = h.casterModel, UserId = 1 }
	kits[class] = {}
	for _, s in shapes do
		local ab = one[s]
		table.clear(errors)
		table.clear(seen)
		cast(ab, class)
		h.advance(h.now() + 0.4)
		if next(seen) == nil then
			table.insert(noWind, class .. " " .. s)
		end
		table.clear(seen)
		local before = X.made
		SkillFx.play(message(ab, class))
		h.advance(h.now() + 2)
		if X.made == before then
			table.insert(noBody, class .. " " .. s)
		end
		local list = {}
		for k in seen do
			table.insert(list, k)
		end
		table.sort(list)
		kits[class][s] = table.concat(list, " ")
		if ab.kind == "construct" then
			SkillFx.tick({ fx = "abilityTick", ability = ab.id, player = 1, done = true })
		end
		if #errors > 0 then
			table.insert(bad, class .. " " .. s .. ": " .. errors[1])
		end
	end
	h.advance(h.now() + 12)
	local n, what = out()
	if n > 0 then
		table.insert(left, class .. " " .. what)
	end
end
local function said(list: { string }): string
	return #list .. ": " .. table.concat(list, " | ", 1, math.min(6, #list))
end
check(#bad == 0, "every shape in every class's hand draws without a fault", said(bad))
check(#noWind == 0, "each winds up first", said(noWind))
check(#noBody == 0, "each has its body where it lands", said(noBody))
check(#left == 0, "and nothing is left of any of them", said(left))
-- (a move's own figure, client/FxFigure, comes in place of the class's thin lines: so what two classes make of
-- one shape is told by the moves each has of its own, by figure, how it is carried, and element)
local Figure = h.optional("FxFigure")
local own: { [string]: { [string]: string } } = {}
for _, ab in h.Abilities.list do
	if ab.shape and table.find(CLASSES, ab.class) then
		own[ab.class] = own[ab.class] or {}
		local f = Figure.of(ab)
		own[ab.class][ab.shape] = own[ab.class][ab.shape] or (f.fig .. " " .. tostring(f.carry) .. " " .. tostring(ab.element))
	end
end
for _, class in CLASSES do
	for _, s in shapes do
		kits[class][s] = (own[class] or {})[s] or (class .. "'s: none of this shape")
	end
end
local same = {}
for _, s in shapes do
	for i = 1, #CLASSES do
		for j = i + 1, #CLASSES do
			if kits[CLASSES[i]][s] == kits[CLASSES[j]][s] then
				table.insert(same, string.format("%s %s=%s", s, CLASSES[i], CLASSES[j]))
			end
		end
	end
end
check(#same <= #shapes * 15 * 0.06, string.format("two classes draw one shape out of different things (%d of %d pairs share the same list)", #same, #shapes * 15), said(same))
if process.env.SAME then
	for _, s in same do
		print(s, kits[string.match(s, "=(%a+)")][string.match(s, "^%a+")])
	end
end

-- ── the last touches ──
do
	-- full: other people's pieces stop short of the caps, and your own still come
	do
		local FS = h.FxSprites
		h.advance(h.now() + 12)
		for _ = 1, 400 do
			FS.emit("glow", { own = false, at = V(0, 3, 0), life = 3, size = 1 })
		end
		local Sh = h.optional("FxShipped")
		local function out(): number
			local n = Sh.counts()
			return n.emitters + n.beams
		end
		local caps = Sh.caps()
		local most = caps.emitters + caps.beams
		local c, mine = out(), 0
		for _ = 1, 40 do
			if FS.emit("glow", { own = true, at = V(0, 3, 0), life = 3, size = 1 }) then
				mine += 1
			end
		end
		-- (what isn't said to be somebody else's is yours: a room full of your own gives up what has nearly gone)
		h.advance(h.now() + 2.2)
		local more = 0
		for _ = 1, 40 do
			if FS.emit("glow", { own = true, at = V(0, 3, 0), life = 3, size = 1 }) then
				more += 1
			end
		end
		check(c > 20 and c <= most * 0.65 + 1 and mine == 40 and more == 40 and out() <= most, string.format("full: others' pictures stop at %d of %d, and all 40 of your own still come (%d out)", c, most, out()))
		h.advance(h.now() + 12)
	end
	-- the class upgrades (client/FxGrade): each one draws more than the last, in a second colour, by class
	do
		local Grade = h.optional("FxGrade")
		local best = {}
		for _, ab in h.Abilities.list do
			if ab.slot == "G" and not ab.play and not ab.upTier and not ab.monarch and WEAPON[ab.class] and not best[ab.class] then
				best[ab.class] = ab
			end
		end
		local bad, lines = {}, {}
		for class, ab in best do
			local last, says = 0, {}
			for g = 0, 3 do
				local model = h.rig(WEAPON[class], V(0, 3, 5), 2)
				if g > 0 then
					h.unwrap(model):SetAttribute("UpTier", g)
				end
				local before = X.made
				local I = { at = V(0, 3, 5), to = V(0, 3, -6), dir = V(0, 0, -1), floor = 0, model = model, def = ab, slot = "G", tier = ab.tier or 4, me = true, class = class, el = ab.element, targets = { V(0, 3, -6) }, radius = 10, caster = function() return V(0, 3, 5) end }
				Hands.cast(I, 0.6)
				Hands.play(I, { V(0, 3, -6) }, 0.05)
				h.advance(h.now() + 6)
				local n = X.made - before
				table.insert(says, n)
				if g > 0 and n <= last or (g > 0 and I.grade ~= g) then
					table.insert(bad, string.format("%s %s grade %d: %d after %d", class, ab.id, g, n, last))
				end
				last = n
			end
			table.insert(lines, class .. " " .. table.concat(says, "/"))
		end
		table.sort(lines)
		check(#bad == 0, "every class upgrade draws more of a move than the one before (pieces: " .. table.concat(lines, ", ") .. ")", said(bad))
		check(Grade.CROWN.fighter and Grade.CROWN.mage and Grade.CROWN.assassin and Grade.CROWN.tanker and Grade.CROWN.ranger and Grade.CROWN.healer, "and has the class's own shape")
	end
	local taken, twice = {}, {}
	for _, ab in h.Abilities.list do
		local touch, manner, side = Hands.wayOf(ab.id)
		local own = if ab.play then ab.play .. " " .. tostring(ab.form) else tostring(ab.shape)
		-- (two with the same body, element and class: they must differ in how they land)
		local k = string.format("%s|%s|%s|%d|%d|%d", own, tostring(ab.class), tostring(ab.element), touch, manner, side)
		if taken[k] then
			table.insert(twice, taken[k] .. "=" .. ab.id)
		end
		taken[k] = ab.id
	end
	check(#twice == 0, string.format("no two of the %d moves share their play, class, element and way of landing (%d touches x %d manners x 2 sides)", #h.Abilities.list, #Hands.TOUCH, #Hands.MANNER), said(twice))
end

-- ── by weight ──
do
	local rows = {}
	for w = 1, 6 do
		h.reset()
		local p = X.look({ at = at, dir = V(0, 0, -1), element = "physical", me = true, floor = 0, tier = math.min(6, w + 1), ult = w >= 5 })
		local before, em = X.made, 0
		local old = h.onEmit
		h.onEmit = function(_, n)
			em += n or 1
		end
		X.blow(p, to, w)
		local top = 0
		for _ = 1, 12 do
			h.advance(h.now() + 1 / 30)
			top = math.max(top, (out()))
		end
		h.onEmit = old
		rows[w] = { top, em, X.made - before }
		h.advance(h.now() + 10)
	end
	local up = true
	for w = 2, 6 do
		up = up and rows[w][1] + rows[w][2] > rows[w - 1][1] + rows[w - 1][2]
	end
	local say = {}
	for w = 1, 6 do
		table.insert(say, string.format("%d+%d", rows[w][1], rows[w][2]))
	end
	check(up, "a heavier blow is a bigger one, step by step (things at once + sparks: " .. table.concat(say, ", ") .. ")")
end

-- ── the white middle ──
do
	h.reset()
	local p = X.look({ at = at, dir = V(0, 0, -1), element = "fire", me = true, floor = 0, tier = 6, ult = true })
	X.core(p, to, 18)
	local widest, last = 0, 0
	local t0 = h.now()
	for _ = 1, 20 do
		h.advance(h.now() + 1 / 60)
		for _, e in Sprites.live() do
			local white = math.min(e.color[1], e.color[2], e.color[3])
			if e.tex ~= "needles" and e.tex ~= "rays" and white > 0.85 and (e.alpha or 1) > 0.5 then
				widest = math.max(widest, type(e.size) == "number" and e.size or 0)
				last = h.now() - t0
			end
		end
	end
	check(last <= 0.27 and widest <= X.WHITE * 2.4, string.format("a Monarch's biggest blow goes white for %.2f s at most, %.1f studs wide", last, widest))
end

local rows = {}
for _, tier in { "high", "base", "low" } do
	for _, people in { 1, 16 } do
		local r = process.exec("lune", { "run", "tests/fx_pieces_check", "crowd", tier, tostring(people) })
		local text = string.match(r.stdout, "(%b{})%s*$")
		if not r.ok or not text then
			print("  FAIL  the crowd: " .. r.stdout .. r.stderr)
			process.exit(1)
		end
		rows[tier .. people] = serde.decode("json", text)
	end
end
for _, tier in { "high", "base", "low" } do
	local r = rows[tier .. 16]
	check(r.fault == nil, tier .. ": sixteen ultimates at once draw without a fault", r.fault)
	check(r.top.parts <= r.solid and r.top.lines <= r.line and r.top.sprites <= r.caps.sprites and r.top.planes <= r.caps.planes,
		string.format("%s: under every cap (solids %d of %d, lines %d of %d, sprites %d of %d, on the floor %d of %d)", tier, r.top.parts, r.solid, r.top.lines, r.line, r.top.sprites, r.caps.sprites, r.top.planes, r.caps.planes))
	check(r.left == 0, tier .. ": and nothing is left after", r.left)
end
local hi, lo = rows.high16.top, rows.low16.top
check(lo.parts <= hi.parts * 0.45 and lo.particles <= hi.particles * 0.45 and lo.lines <= hi.lines * 0.45, string.format("Low draws less than half of it (solids %d for %d, lines %d for %d, sparks in a second %d for %d)", lo.parts, hi.parts, lo.lines, hi.lines, lo.particles, hi.particles))
if NUMBERS then
	print("        quality people  solids lines sprites floor lights sparks/s   script ms a frame (mean, worst; Lune, 30 fps)")
	for _, tier in { "high", "base", "low" } do
		for _, people in { 1, 16 } do
			local r = rows[tier .. people]
			local t = r.top
			print(string.format("        %-7s %6d  %6d %5d %7d %5d %6d %8d   %.2f, %.2f", tier, people, t.parts, t.lines, t.sprites, t.planes, t.lights, t.particles, r.mean, r.worst))
		end
	end
end
print(if failed == 0 then "\nfx_pieces_check: all passed" else "\nfx_pieces_check: " .. failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
