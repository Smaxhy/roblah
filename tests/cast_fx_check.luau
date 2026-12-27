--[[
	EVERY MOVE CAST WHOLE, WITHOUT OUR OWN PICTURES AND MESHES: its wind-up, then the messages the server
	really sends for it, and every other frame of it looked at (tests/block_census): no lit shape, no plain
	block, ball or board, no bare band, and something to see from the first tenth of a second on.
	(tests/plain_fx_check plays one of each kind and looks twice; this is for a slot, a class or a pack.)
		lune run tests/move_play_check beats FILE
		lune run tests/cast_fx_check FILE [low|high] [part/of] [slot=G] [class=mage] [element=earth] [id,id] [all] [table]
	Without `all`: one move of each play, form and element (they draw the same shapes).
]]
local process = require("@lune/process")
local H = require("../tools/vfx/fx_harness")
local file, tier, part, of, slot, class, ids, all, TABLE = nil, "high", 1, 1, nil, nil, nil, false, false
local matter: string? = nil
for _, a in process.args do
	local p, n = string.match(a, "^(%d+)/(%d+)$")
	if p then
		part, of = tonumber(p) :: number, tonumber(n) :: number
	elseif string.find(a, "%.json$") then
		file = a
	elseif a == "low" or a == "high" or a == "base" then
		tier = a
	elseif string.sub(a, 1, 5) == "slot=" then
		slot = string.sub(a, 6)
	elseif string.sub(a, 1, 6) == "class=" then
		class = string.sub(a, 7)
	elseif string.sub(a, 1, 8) == "element=" then
		matter = string.sub(a, 9)
	elseif a == "all" then
		all = true
	elseif a == "table" then
		TABLE = true
	elseif a ~= "--" then
		ids = {}
		for _, w in string.split(a, ",") do
			ids[w] = true
		end
	end
end
local h = H.new({ tier = tier, step = 1 / 30, noImages = true, random = true })
local faults: { [string]: number } = {}
local function fault(t: any)
	local s = string.sub(tostring(t), 1, 200)
	faults[s] = (faults[s] or 0) + 1
end
h.onWarn, h.onError = fault, fault
local census = require("./block_census")(h, function(d: any): boolean
	return d:GetAttribute("Who") ~= nil or d.Name == "Figure"
end)
h.onEmit = function(pe)
	census.emitted(pe)
end
local C = require("../tools/vfx/cast_move").new(h, file or error("a file of beats is needed"))
local had, n, played = {}, 0, 0
local dark, late = {}, {}
for _, ab in C.list do
	if (matter and ab.element ~= matter) or (slot and ab.slot ~= slot) or (class and C.classOf(ab) ~= class) or (ids and not ids[ab.id]) or not (ab.play or ab.shape) then
		continue
	end
	local key = if all or ids then ab.id elseif ab.play then ab.play .. "/" .. tostring(ab.form) .. "/" .. tostring(ab.element) else tostring(ab.shape) .. "/" .. tostring(ab.element) .. "/" .. C.classOf(ab)
	if had[key] then
		continue
	end
	had[key] = true
	n += 1
	if n % of ~= part - 1 then
		continue
	end
	played += 1
	h.step = 0.25 -- (what the last one left runs out in big steps: nobody looks at it)
	local m = C.begin(ab, {})
	h.step = 1 / 30
	local i, first = 0, nil
	local function look(t: number)
		i += 1
		if i % 2 == 0 then
			census.look(ab.id, 1 / 15)
			if not first and census.seen[ab.id] then
				first = t
			end
		end
	end
	m.run(0.8, look)
	for _, q in m.later do
		if q.t < 6 then
			m.run(q.t + 0.4, look)
		end
	end
	for _, e in m.errors do
		fault(ab.id .. ": " .. e)
	end
	if not first then
		table.insert(dark, ab.id)
	elseif first > 0.2 then
		table.insert(late, string.format("%s %.2f", ab.id, first))
	end
end
h.reset()
local failed = 0
local function check(ok: boolean, name: string, extra: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if ok then "" else " (" .. tostring(extra) .. ")"))
	failed += if ok then 0 else 1
end
print(string.format("%d moves cast (%s%s), %.0f s", played, tier, if slot then ", slot " .. slot else "", os.clock()))
local list = {}
for f, c in faults do
	table.insert(list, c .. "x " .. f)
end
check(#list == 0, "nothing fails", table.concat(list, "; "))
check(#dark == 0, "every move shows something", table.concat(dark, ", "))
check(#late == 0, "and within a fifth of a second of the server's word", table.concat(late, ", "))
local rows = census.rows()
if TABLE then
	for _, r in rows do
		print(string.format("%-6s %-60s %-10s %-9s %-13s %-12s %-16s x%-3d %5.2f s  %s", r.kind, r.who, string.sub(r.name, 1, 10), r.shape, r.material, r.color, r.size, r.n, r.seconds, table.concat(r.at, ", ", 1, math.min(#r.at, 4)) .. (if #r.at > 4 then " +" .. #r.at - 4 else "")))
	end
end
check(#rows == 0, "nothing in any of them is a block, a lit shape or a bare sheet", #rows .. " kinds")
print(if failed == 0 then "cast fx: all good" else "cast fx: " .. failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
