-- everything in the pack that gives a rank, a licence, a class, or a walked fight, and the youngest age it can
-- come at:  lune run tools/bench/who_gives_a_rank
local V = require("../../tests/variety_lib")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local ranked = {}
for id, f in pack.forms do
	if (f.hunterRank or 0) > 0 then ranked[id] = true end
end
local FL = { licensed = true, awakened = true, aw_done = true, rank_day = true, leveler = true }
local function gives(r: any): string?
	if type(r) ~= "table" then return nil end
	local out = {}
	if r.form and ranked[r.form] then table.insert(out, "form " .. r.form) end
	for _, f in r.setFlags or {} do
		if FL[f] or string.sub(tostring(f), 1, 6) == "class_" then table.insert(out, "flag " .. f) end
	end
	return if #out > 0 then table.concat(out, ",") else nil
end
local sched = {}
local function minAge(e: any): any
	local w = e.when or {}
	return w.minAge or e.minAge or 0
end
local rows, fights = {}, {}
for _, e in pack.events do
	for i, c in e.choices or {} do
		for _, k in { "result", "win", "lose", "fled" } do
			local g = gives(c[k])
			if g then table.insert(rows, string.format("%-26s min %s weight %s form %s flags %s  -> %s %s", e.id, tostring(minAge(e)), tostring(e.weight), type((e.when or {}).form) == "table" and "list" or tostring((e.when or {}).form), table.concat((e.when or {}).flags or {}, "+"), k, g)) end
		end
		if (c.battle or c.go or c.story or c.gate or c.walk) and minAge(e) < 12 then
			table.insert(fights, string.format("%-26s min %s max %s weight %s flags %s form %s tags %s [%s] battle=%s go=%s story=%s", e.id, tostring(minAge(e)), tostring((e.when or {}).maxAge), tostring(e.weight), table.concat((e.when or {}).flags or {}, "+"), type((e.when or {}).form) == "table" and "list" or tostring((e.when or {}).form), table.concat(e.tags or {}, ","), c.label, tostring(c.battle), tostring(c.go), tostring(c.story)))
		end
	end
	local g = gives(e)
	if g then table.insert(rows, e.id .. " (event) " .. g) end
end
print("== results that give a rank or a licence: " .. #rows)
for _, r in rows do print(r) end
print("== fights in cards that can come before 12: " .. #fights)
local seen = {}
for _, r in fights do
	local id = string.match(r, "^%S+")
	if not seen[id] then seen[id] = true print(r) end
end
print("== activities under 12 with a fight or a rank")
for _, a in pack.activities or {} do
	local w = a.when or {}
	local m = a.minAge or w.minAge or 0
	if m < 12 then
		local g = gives(a.result) or gives(a.win) or (a.battle and "battle " .. tostring(a.battle)) or (a.story and "story " .. tostring(a.story)) or (a.go and "go")
		if g then print(a.id, m, g) end
	end
end
print("== starts, origins with a form")
for _, s in pack.starts or {} do print("start", s.id, s.age, s.form, table.concat(s.flags or {}, "+")) end
for _, o in pack.origins or {} do if o.form then print("origin", o.id, o.form) end end
for id, m in pack.modes or {} do if type(m) == "table" and (m.form or m.start) then print("mode", id, m.form, m.start) end end
