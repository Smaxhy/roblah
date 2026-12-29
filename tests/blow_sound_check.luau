--[[
	WHAT A BLOW SOUNDS LIKE, HEARD NAME BY NAME (client/HitSfx through client/HitFeel, WorldSfx):
		lune run tests/blow_sound_check
	  1. every name a blow or a moment asks for is in the bank
	  2. each thing struck sounds of what it is made of, and no two alike
	  3. a light blow has no thump, a heavy one has; the last of a string is the loudest and has
	     something none before it had
	  4. a parry, a perfect dodge, a guard break, a kill and a block share no whole set of sounds
	  5. ten Hunters hitting at once never go past the voices there are, and yours are always heard
	  6. the hand feels a heavy blow more than a light one, and nothing with the shake turned off
	  7. before your own ultimate lands the world goes quiet, and comes back as it does
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local H = require("../tools/vfx/fx_harness")
local V = roblox.Vector3.new
local fails = 0
local function check(ok: any, what: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if detail ~= nil and (not ok) then ": " .. tostring(detail) else ""))
	if not ok then
		fails += 1
	end
end
local me = { UserId = 1, Character = nil }
local h = H.new({ tier = "high", noImages = true, livePlayer = me, sounds = true })
for _, m in { "Play", "Stop" } do
	pcall(roblox.implementMethod, "Sound", m, function() end)
end
local warned = {}
h.onWarn = function(t)
	table.insert(warned, t)
end
local HS, W, Ab = h.optional("HitSfx"), h.optional("WorldSfx"), h.optional("AbilitySfx")
HS._now = function()
	return h.now()
end
local heard: { any } = {}
local real = W.play
local through = false
W.play = function(name, at, o)
	table.insert(heard, { name = name, vol = (o and o.volume) or 1, pitch = (o and o.pitch) or 1, delay = (o and o.delay) or 0, prio = o and o.prio })
	return if through then real(name, at, o) else true
end
local function hear(f: () -> ()): { any }
	h.advance(h.now() + 1)
	table.clear(heard)
	f()
	return table.clone(heard)
end
local function set(list: { any }): string
	local out = {}
	for _, x in list do
		table.insert(out, x.name)
	end
	table.sort(out)
	return table.concat(out, " ")
end
local function known(name: string): boolean
	local t = string.split(name, ".")
	if t[1] == "weapon" then
		return W.weaponCue(t[2], t[3]) ~= nil
	elseif t[1] == "magic" then
		return W.magicCue(t[2], t[3]) ~= nil
	end
	return W.has(name)
end

print("1. the names")
local missing = {}
for id, s in HS.SURFACE do
	for _, l in { s.hit, s.big } do
		if not known(l[1]) then
			table.insert(missing, id .. ": " .. l[1])
		end
	end
end
for id, list in HS.MOMENT do
	for _, l in list do
		if not known(l[1]) then
			table.insert(missing, id .. ": " .. l[1])
		end
	end
end

print("2. what is struck")
local seen, alike = {}, {}
for id in HS.SURFACE do
	local got = hear(function()
		HS.blow(V(0, 3, 0), { weight = 1, family = "blade", on = id })
	end)
	for _, x in got do
		if not known(x.name) then
			table.insert(missing, x.name)
		end
	end
	local k = ""
	for _, x in got do
		k ..= string.format("%s %.2f ", x.name, x.pitch)
	end
	if seen[k] then
		table.insert(alike, id .. " and " .. seen[k])
	end
	seen[k] = id
	check(#got >= 2 and #got <= 3, id .. " is the weapon and the body", #got)
end
check(#missing == 0, "all of it is in the bank", table.concat(missing, ", "))
check(#alike == 0, "no two sound alike", table.concat(alike, ", "))
local loader = require("./loader")
local Mon = loader.require(h.shared.Hunter.Monsters)
local made, odd = {}, {}
for kind in Mon.DEFS do
	local s = HS.surfaceOf({ GetAttribute = function()
		return kind
	end })
	made[s] = (made[s] or 0) + 1
	if not HS.SURFACE[s] then
		table.insert(odd, kind)
	end
end
local n = 0
local parts = {}
for s, c in made do
	n += 1
	table.insert(parts, s .. " " .. c)
end
print("        " .. table.concat(parts, ", "))
check(#odd == 0 and n >= 7, "every monster is made of something, and not all of the same", n)

local B = h.optional("BlowFx")
local blind, broke = {}, {}
for id in HS.SURFACE do
	if not B.MATTER[id] then
		table.insert(blind, id)
	end
	for _, f in { 0.5, 2 } do
		local okS, err = pcall(B.struck, V(0, 3, 0), { on = id, force = f, dir = V(0, 0, -1), mine = true })
		if not okS then
			table.insert(broke, id .. ": " .. tostring(err))
		end
	end
	h.advance(h.now() + 1)
end
check(#blind == 0 and #broke == 0, "and each is seen to be struck, by what flies off it", table.concat(blind, " ") .. (broke[1] or ""))

print("3. light, heavy, last")
local light = hear(function()
	HS.blow(V(0, 3, 0), { weight = 0.5, family = "blade", on = "flesh" })
end)
local heavy = hear(function()
	HS.blow(V(0, 3, 0), { weight = 2, family = "blunt", on = "flesh" })
end)
local last = hear(function()
	HS.blow(V(0, 3, 0), { weight = 2, family = "blade", on = "flesh", last = true })
end)
local function sum(l: { any }): number
	local s = 0
	for _, x in l do
		s += x.vol
	end
	return s
end
check(not string.find(set(light), "pound") and string.find(set(heavy), "pound") ~= nil, "the thump is a heavy blow's only")
check(string.find(set(last), "ab.hit.heavy", 1, true) ~= nil and sum(last) > sum(heavy) and sum(heavy) > sum(light) * 1.3, "each is louder than the one before", string.format("%.2f %.2f %.2f", sum(light), sum(heavy), sum(last)))
local late = 0
for _, l in { light, heavy, last } do
	for _, x in l do
		late = math.max(late, x.delay)
	end
end
check(late <= 0.03, "and all of it on the frame of the blow", late)

print("4. the moments")
local sets, same = {}, {}
for _, id in { "parry", "perfect", "guardBreak", "kill", "block" } do
	local got = hear(function()
		HS.moment(id, V(0, 3, 0), true)
	end)
	local k = got[1].name .. " " .. string.format("%.2f", got[1].pitch)
	if sets[k] or #got < 2 then
		table.insert(same, id)
	end
	sets[k] = true
end
check(#same == 0, "each begins with a sound of its own", table.concat(same, " "))
local twice = hear(function()
	HS.moment("kill", V(0, 3, 0), true)
	HS.moment("kill", V(1, 3, 0), true)
	HS.moment("kill", V(2, 3, 0), true)
end)
local note, falls = {}, 0
h.advance(h.now() + 7)
for i = 1, 5 do
	h.advance(h.now() + 1.2)
	local got = hear(function()
		HS.moment("kill", V(0, 3, 0), true)
	end)
	note[i] = got[#got].pitch
	falls += if i > 1 and note[i] <= note[i - 1] + 0.01 then 1 else 0
end
h.advance(h.now() + 7)
local rested = hear(function()
	HS.moment("kill", V(0, 3, 0), true)
end)
check(falls == 0 and rested[#rested].pitch < note[1] + 0.001, "one kill after another climbs a scale, and it starts again after a rest", table.concat(note, " "))
check(#twice == #HS.MOMENT.kill, "three foes felled by one blow are one note", #twice)

print("5. ten Hunters at once")
through = true
W.start()
local okOne = W.play("fist.hit", nil, {})
if not okOne then
	print("        (no sound can be made here: " .. W.stats.failed .. " failed)")
end
local peak, yours, asked = 0, 0, 0
for f = 1, 240 do
	h.advance(h.now() + 1 / 60)
	for i = 1, 10 do
		if (f + i * 3) % 24 == 0 then
			table.clear(heard)
			local r = HS.blow(nil, { weight = if f % 48 == 0 then 2.2 else 1, family = if i % 2 == 0 then "blade" else "blunt", on = "flesh", element = if i % 3 == 0 then "fire" else nil, mine = i == 1, last = f % 72 == 0 })
			if i == 1 then
				asked += 1
				yours += if r >= 2 then 1 else 0
			end
		end
	end
	peak = math.max(peak, W.activeCount())
end
through = false
check(peak <= W.MAX_VOICES, "never past the voices there are", peak)
check(yours == asked and asked >= 8, "your own are heard every time", yours .. " of " .. asked)

print("6. the hand")
local felt = {}
HS.touched = function(s, d)
	table.insert(felt, { s, d })
end
for _, w in { 0.4, 1.2, 2.4 } do
	h.advance(h.now() + 1)
	HS.touch(w)
end
check(#felt == 3 and felt[1][1] < felt[2][1] and felt[2][1] < felt[3][1] and felt[3][2] < 0.2, "a heavier blow is felt more, and none for long", #felt)
local Kit = h.optional("UI/Kit") or h.optional("Kit")
table.clear(felt)
local okKit = pcall(function()
	local K = require("./loader").require(h.client.UI.Kit)
	local was = K.shakeScale
	K.shakeScale = 0
	h.advance(h.now() + 1)
	HS.touch(3)
	K.shakeScale = was
end)
if okKit then
	check(#felt == 0, "and with the camera shake off, not at all", #felt)
end
local _ = Kit

print("7. the breath before")
if Ab and W.breath then
	local breaths = {}
	W.breath = function(s)
		table.insert(breaths, { t = h.now(), s = s })
	end
	local lib = loader.require(h.shared.Hunter.Abilities)
	local ult = nil
	for _, a in lib.list do
		if a.tier and a.tier >= 5 and a.kind ~= "projectile" and (a.delay == nil or a.delay > 0.2) then
			ult = a
			if a.delay then
				break
			end
		end
	end
	local _, wait = Ab.landing({ ab = ult, at = V(0, 3, 0), to = V(0, 3, -10), targets = {} })
	local t0 = h.now()
	Ab.init({ me = 1 })
	Ab.play({ ability = ult.id, player = 1, slot = "G", at = { 0, 3, 0 }, to = { 0, 3, -10 }, tier = ult.tier })
	for _ = 1, 120 do
		h.advance(h.now() + 1 / 60)
	end
	if wait >= 0.09 then
		check(#breaths == 1 and math.abs(breaths[1].t + breaths[1].s - (t0 + wait)) < 0.04, "it ends as the blow lands", string.format("%s: %d", ult.id, #breaths))
	else
		print("        (" .. ult.id .. " lands at once)")
	end
end
check(#warned == 0, "no errors", warned[1])
print(if fails == 0 then "blow_sound_check: every blow is heard for what it is" else "blow_sound_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
