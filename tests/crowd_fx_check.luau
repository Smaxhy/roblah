--[[
	YOUR MOVE IN A FULL ROOM. Every pool of the effects has a cap, and all who fight share it. Here six
	monsters throw and strike, a boss brings its big blows down and two other Hunters cast their
	largest moves, all without a stop, while you cast one move after another, four of each class:
	  - not one piece of yours is refused (client/FxWatch counts them)
	  - your lines and shapes are as many as when you stand alone
	  - and the caps hold
	Run: lune run tests/crowd_fx_check FILE-of-beats [--low] [id,id]   (ids: only those, and who asked for what was refused)
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("../tools/vfx/fx_harness")
local V = roblox.Vector3.new
local low = table.find(process.args, "--low") ~= nil
local file, only = nil, nil :: { string }?
for _, a in process.args do
	file = if string.find(a, "%.json$") then a else file
	if string.match(a, "^[%w_,]+$") then
		only = string.split(a, ",")
	end
end
if not file then
	file = (process.env.TMPDIR or "/tmp") .. "/play_beats.json"
	local run = process.exec("lune", { "run", "tests/move_play_check", "beats", file })
	if not run.ok then
		print("  FAIL  the server's side: " .. run.stdout .. run.stderr)
		process.exit(1)
	end
end
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	failed += if ok then 0 else 1
end
local tier = if low then "low" else "high"
local h = H.new({ tier = tier, step = 1 / 30, noImages = true, random = true })
local C = require("../tools/vfx/cast_move").new(h, file)
local Watch, Shipped, Pieces, MonsterAnim = h.optional("FxWatch"), h.optional("FxShipped"), h.optional("FxPieces"), h.optional("MonsterAnim")
h.camera.CFrame = h.lookAt(V(0, 10, 20), V(0, 4.5, 6))
local errors = {}
h.onError = function(e)
	errors[string.sub(tostring(e), 1, 160)] = true
end
h.onWarn = h.onError

-- four moves of each class: those cast most often (Q, E), a big one (R or T) and one of a high rank
local byClass = {}
for _, ab in C.list do
	local c = C.classOf(ab)
	if ab.slot ~= "G" then
		byClass[c] = byClass[c] or {}
		table.insert(byClass[c], ab)
	end
end
local mine = {}
for _, class in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
	local list = byClass[class]
	for i = 1, 4 do
		table.insert(mine, list[math.floor(#list * (i - 0.5) / 4) + 1])
	end
end
if only then
	mine = {}
	for _, ab in C.list do
		if table.find(only, ab.id) then
			table.insert(mine, ab)
		end
	end
	local lost, asked = Watch.lost, {}
	Watch.lost = function(what)
		if string.sub(what, 1, 8) == "your own" then
			local w = {}
			for f, l in string.gmatch(debug.traceback("", 2), "/(%w+)%.luau\"%]:(%d+)") do
				table.insert(w, f .. ":" .. l)
			end
			local k = what .. "  " .. table.concat(w, " < ", 1, math.min(#w, 7))
			asked[k] = (asked[k] or 0) + 1
		end
		return lost(what)
	end
	ASKED = asked
end
local big = {}
for _, ab in C.list do
	if ab.slot == "T" and not ab.play and (ab.tier or 1) >= 4 then
		table.insert(big, ab)
	end
end
if #big == 0 then -- (every ultimate has a way to play of its own by now: then the largest of those)
	for _, ab in C.list do
		if ab.slot == "T" and (ab.tier or 1) >= 4 then
			table.insert(big, ab)
		end
	end
end

local function P(v: any)
	return { v.X, v.Y, v.Z }
end
local tick = 0
local BLOWS = { "burst", "bolt", "quake", "cone", "tele_ring", "tele_line" }
local function crowd()
	tick += 1
	for i = 1, 6 do
		if (tick + i * 3) % 12 == 0 then
			local at = V(-12 + i * 4, 3, -9 + (i % 3) * 4)
			local w = BLOWS[(tick // 12 + i) % #BLOWS + 1]
			MonsterAnim.fx({ fx = "monster", what = w, at = P(at), to = { 0, 3, 6 }, dir = { 0, 0, 1 }, r = 6, len = 14, angle = 40, t = 0.6, c = { 255, 110, 60 }, points = { { 2, 3, 2 } } })
		end
	end
	if tick % 25 == 0 then
		MonsterAnim.fx({ fx = "monster", what = "quake", at = { 0, 3, -14 }, to = { 0, 3, 6 }, dir = { 0, 0, 1 }, r = 18, len = 26, angle = 60, t = 0.8, c = { 200, 60, 255 }, big = true, boss = true })
		MonsterAnim.fx({ fx = "monster", what = "meteor", at = { 4, 3, 0 }, to = { 4, 3, 0 }, r = 10, t = 0.7, c = { 200, 60, 255 } })
	end
	if tick % 14 == 0 then
		for who = 2, 3 do
			local ab = big[(tick // 14 * 5 + who * 11) % #big + 1]
			local at = V(if who == 2 then -9 else 9, 3, 4)
			h.CombatFx.asTheirs(h.SkillFx.play, { fx = "ability", ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, casterClass = C.classOf(ab), player = who, rank = 6,
				at = P(at), dir = { 0, 0, -1 }, floor = 0, radius = ab.radius, range = ab.range, duration = 2, to = { 0, 3, -9 }, targets = { { 0, 3, -9 }, { 5, 3, -7 } }, healed = {} })
		end
	end
end
-- how much of yours is out at its best: lines, and what the pools say was refused you
local kinds: { [string]: number } = {}
local lines = 0
local line = Pieces.line
local function cast(ab: any, full: boolean): (number, number)
	h.advance(h.now() + 6) -- (what the last one left has gone)
	local m = C.begin(ab)
	Watch.clear()
	lines = 0
	if full then
		for _ = 1, 20 do -- (the room is full before you begin)
			crowd()
			h.advance(h.now() + 1 / 30)
		end
	else
		h.advance(h.now() + 20 / 30) -- (the same time gone by: what stands for a while is watched as long)
	end
	m.run(1, if full then crowd else nil)
	local no = 0
	for what, n in Watch.report().lost do
		if string.sub(what, 1, 8) == "your own" then
			no += n
			kinds[(if full then "full " else "alone ") .. what] = (kinds[(if full then "full " else "alone ") .. what] or 0) + n
		end
	end
	local out = lines
	return out, no
end
Pieces.line = function(p, ...)
	if p and p.me and not Watch.theirs then
		lines += 1
	end
	return line(p, ...)
end
local _ = Shipped
local refused, fewer, worst = {}, {}, 0
local hundred = 0
for _, ab in mine do
	local alone, no0 = cast(ab, false)
	local crowded, no = cast(ab, true)
	if no > no0 + 12 then -- (a stroke or two of a hundred and more)
		table.insert(refused, string.format("%s %d (alone %d)", ab.id, no, no0))
	end
	hundred += no0
	if crowded < alone * 0.85 and alone - crowded > 1 then
		table.insert(fewer, string.format("%s %d of %d", ab.id, crowded, alone))
	end
	local c = Shipped.counts()
	worst = math.max(worst, c.emitters + c.beams)
end
if process.env.WHO then
	-- (the crowd by itself: nothing it draws may pass for yours)
	h.advance(h.now() + 6)
	Watch.clear()
	local owns = {}
	local lost = Watch.lost
	Watch.lost = function(what)
		if string.sub(what, 1, 8) == "your own" then
			local w = {}
			for f, l in string.gmatch(debug.traceback("", 2), "/(%w+)%.luau\"%]:(%d+)") do
				table.insert(w, f .. ":" .. l)
			end
			local k = what .. " " .. table.concat(w, " < ", 1, math.min(#w, 9))
			owns[k] = (owns[k] or 0) + 1
		end
		return lost(what)
	end
	lines = 0
	for _ = 1, 60 do
		crowd()
		h.advance(h.now() + 1 / 30)
	end
	print("lines passing for yours", lines)
	for w, n in owns do
		print(w, n)
	end
end
for what, n in (ASKED :: any) or {} do
	print(string.format("        %3d  %s", n, what))
end
for what, n in kinds do
	print("        " .. what .. ": " .. n)
end
local caps = Shipped.CAPS[tier]
check(#refused == 0, string.format("%s: %d moves of yours in a full room, next to none of it refused", tier, #mine), table.concat(refused, ", "))
check(hundred <= 40, tier .. ": nor when you stand alone (" .. hundred .. " in all)", hundred)
check(#fewer == 0, tier .. ": and they draw as much as alone", table.concat(fewer, ", "))
check(worst <= caps.emitters + caps.beams, string.format("%s: inside the caps (%d of %d)", tier, worst, caps.emitters + caps.beams))
local e = {}
for what in errors do
	table.insert(e, what)
end
check(#e == 0, tier .. ": nothing fails", table.concat(e, "\n          ", 1, math.min(#e, 8)))
print(if failed == 0 then "ALL OK" else failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
