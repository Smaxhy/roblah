--[[
	FOUR HUNTERS CASTING AT ONCE ON A LOW DEVICE (docs/DEVICES.md). Every round four classes loose their
	biggest moves in the same frame, yours among them; it counts what is on the screen:
	  - lights, beams, emitters and solid pieces stay inside the Low caps
	  - the particles alive stay under MOST
	  - your own move draws nearly what it draws alone: the others' thin out, not yours
	  - nothing is left out afterwards
	Run: lune run tests/party_fx_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")
local V = roblox.Vector3.new
local MOST = 420 -- (particles alive at once)
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local h = H.new({ tier = "low", step = 1 / 30, noImages = true })
local Shipped = h.optional("FxShipped")
local alive = {}
h.onEmit = function(pe, n)
	table.insert(alive, { till = h.now() + pe.Lifetime.Max, n = n or 1 })
end
local function particles(): number
	local n = 0
	for i = #alive, 1, -1 do
		if alive[i].till <= h.now() then
			table.remove(alive, i)
		else
			n += alive[i].n
		end
	end
	return n
end
local byClass = {}
for _, ab in h.Abilities.list do
	if ab.shape and not ab.play and ab.class ~= "any" and (ab.slot == "G" or ab.slot == "T") then
		byClass[ab.class] = byClass[ab.class] or {}
		table.insert(byClass[ab.class], ab)
	end
end
local classes = {}
for c in byClass do
	table.insert(classes, c)
end
table.sort(classes)
local function P(v: any)
	return { v.X, v.Y, v.Z }
end
local function message(ab: any, player: number): any
	local at = V((player - 2.5) * 7, 3, 6)
	local to = V((player - 2.5) * 2, 3, -8)
	return { fx = "abilityCast", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = ab.class, player = player, rank = 5,
		at = P(at), dir = { 0, 0, -1 }, floor = 0, radius = ab.radius, range = ab.range, duration = math.min(ab.duration or 1, 1), to = P(to), targets = { P(to) }, healed = {}, cast = 0.3, grade = 0 }
end
local worst = { particles = 0, emitters = 0, beams = 0, parts = 0, lights = 0 }
local at: { [string]: string } = {}
local function round(list: { any }): number
	table.clear(alive)
	local name = {}
	for i, ab in list do
		table.insert(name, ab.id)
		h.SkillFx.cast(message(ab, i))
	end
	h.advance(h.now() + 0.3)
	for i, ab in list do
		local d = message(ab, i)
		d.fx = "ability"
		if i == 1 then
			h.SkillFx.play(d)
		else
			h.CombatFx.asTheirs(h.SkillFx.play, d) -- (as client/HunterLive hands on another player's)
		end
	end
	local sum = 0
	for _ = 1, 75 do
		h.advance(h.now() + 1 / 30)
		local s, c = Shipped.counts(), h.CombatFx.counts()
		local now = { particles = particles(), emitters = s.emitters, beams = s.beams, parts = c.parts, lights = c.lightsOn + c.spotsOn }
		sum += now.particles + now.beams * 4 + now.parts * 2
		for k, v in now do
			if v > worst[k] then
				worst[k] = v
				at[k] = table.concat(name, " + ")
			end
		end
	end
	return sum
end
h.advance(h.now() + 3) -- (the pictures are asked for once, unseen, before anybody fights)
local rounds = 0
local left = 0
for i = 1, 10 do
	local list = {}
	for k = 0, 3 do
		local c = byClass[classes[(i + k * 2) % #classes + 1]]
		table.insert(list, c[(i * 7 + k * 3) % #c + 1])
	end
	rounds += 1
	round(list)
	h.advance(h.now() + 14) -- (marks on the floor cool for a while)
	local s = Shipped.counts()
	left = math.max(left, s.emitters + s.beams)
	h.reset()
end
local caps = Shipped.CAPS.low
local function say(k: string): string
	return worst[k] .. ", " .. tostring(at[k])
end
check(worst.emitters <= caps.emitters and worst.beams <= caps.beams, string.format("%d rounds of four big moves stay inside the Low caps (%d emitters, %d beams)", rounds, worst.emitters, worst.beams))
check(worst.particles <= MOST, string.format("at most %d particles alive", worst.particles), say("particles"))
check(worst.parts <= 60, string.format("at most %d solid pieces", worst.parts), say("parts"))
check(worst.lights <= 4, string.format("at most %d lights", worst.lights), say("lights"))
check(left == 0, "nothing is left out afterwards", left)

-- yours, alone and in the crowd: how many pieces your own move was refused
local Watch = h.optional("FxWatch")
local mineLost = 0
for i = 1, 6 do
	local c = byClass[classes[i % #classes + 1]]
	local ab = c[(i * 5) % #c + 1]
	local took = 0
	local emit = h.FxSprites.emit
	h.FxSprites.emit = function(tex, o)
		local ok = emit(tex, o)
		if o.own == true and not ok then
			took += 1
		end
		return ok
	end
	round({ ab, byClass[classes[(i + 1) % #classes + 1]][1], byClass[classes[(i + 2) % #classes + 1]][1], byClass[classes[(i + 3) % #classes + 1]][1] })
	h.FxSprites.emit = emit
	mineLost += took
	h.reset()
end
check(mineLost == 0, "no piece of your own move is refused in the crowd", mineLost)
print(string.format("        others' pieces with no room: %d emitters, %d beams", Watch.report().lost["an emitter"] or 0, Watch.report().lost["a beam"] or 0))
print(if failed == 0 then "\nfour at once: all good" else "\nfour at once: " .. failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
