--[[
	READ A LIFE: plays seeded lives with the real engine, as the server starts them, and prints
	what the player meets year by year: every card, the choice taken, what came of it, and the
	goal on the screen. For reading, not for pass or fail.
		lune run tests/_life <outDir|-> <maxAge> <seed>:<class> [<seed>:<class> ...]
	class: e, d, c, b, a, s (the orb's answer is fixed), civ (says no to the licence), any.
	With a folder, each life goes to <outDir>/<class>_<seed>.txt.
]]
local process = require("@lune/process")
local V = require("./variety_lib")
local ctx = V.boot()
local sim = ctx.sim
local fs = require("@lune/fs")
local outDir = process.args[1] or "-"
local maxAge = tonumber(process.args[2]) or 70
local short = false
local want = "any"

local function classOf(life: any): string
	return string.match(tostring(life.form), "^hunter_(%a)$") or "civ"
end
local function clean(t: any): string
	return (string.gsub(tostring(t or ""), "\n", " / "))
end

local quiet = false
local lines = {}
local function out(s: string)
	if not quiet then
		table.insert(lines, s)
	end
end
local SKIP = { stat = true, deltas = true }
local function feed(report: any)
	if type(report) ~= "table" then
		return
	end
	for _, e in report.entries or report do
		if type(e) == "table" and not SKIP[e.kind] and e.kind ~= "year" then
			local t = clean(e.title or "")
			local x = clean(e.text or "")
			if t ~= "" or x ~= "" then
				out("    [" .. tostring(e.kind) .. "] " .. t .. (if x ~= "" and t ~= "" then ": " else "") .. x)
			end
		end
	end
end
local ageUp, choose, act = sim.ageUp, sim.choose, sim.doActivity
sim.ageUp = function(self: any, life: any, ...)
	local r, e = ageUp(self, life, ...)
	out(string.format("\n== AGE %d (Gate Year %s) %s  money %s  %s", life.age, tostring(life.year), classOf(life), tostring(life.money and math.floor(life.money)), if life.career then "job " .. tostring(life.career.id) else ""))
	local ok, v = pcall(self.view, self, life)
	if ok and v and v.opening and v.opening.next then
		out("   NEXT GOAL: " .. clean(v.opening.next.text or v.opening.next.title or v.opening.next))
	end
	if ok and v and v.nextGoal then
		out("   NEXT GOAL: " .. clean(if type(v.nextGoal) == "table" then v.nextGoal.text else v.nextGoal))
	end
	if not short then
		feed(r)
	end
	return r, e
end
sim.choose = function(self: any, life: any, index: number, approach: any)
	local ev = self.eventsById[life.pending]
	local v = self:view(life)
	if ev and v.pending then
		out("  * " .. clean(v.pending.title) .. "   <" .. ev.id .. " " .. tostring(ev.source) .. ">")
		if not short then
			out("      " .. clean(v.pending.text))
			local ls = {}
			for _, c in v.pending.choices do
				table.insert(ls, (if c.index == index then ">>" else "") .. clean(c.label) .. (if c.enabled then "" else " (locked)"))
			end
			out("      [ " .. table.concat(ls, " | ") .. " ]")
		else
			for _, c in v.pending.choices do
				if c.index == index then
					out("      > " .. clean(c.label))
				end
			end
		end
	end
	local r, e = choose(self, life, index, approach)
	if not short then
		feed(r)
	end
	return r, e
end
sim.doActivity = function(self: any, life: any, id: string, ...)
	local r, e = act(self, life, id, ...)
	if r then
		out("  - did: " .. id)
	end
	return r, e
end

local weights = ctx.pack.hunterWorld.awakening.rankDay.weights
local stock = table.clone(weights)
local LET = { "e", "d", "c", "b", "a", "s" }
-- (a civilian is someone who was read by the orb and said no to the licence)
-- (every card that would hand out a licence: a civilian here says no to all of them)
local function licenceWay(life: any, index: number): boolean
	local e = sim.eventsById[life.pending]
	local c = e and e.choices and e.choices[index]
	for _, r in { (c and c.result) or false, (c and c.win) or false, (c and c.lose) or false } do
		if type(r) == "table" and r.setFlags and table.find(r.setFlags, "licensed") then
			return true
		end
	end
	return false
end
local isEnabledView = sim.cardView
local state = sim.activityState
sim.activityState = function(self: any, life: any, act: any)
	if want == "civ" and act.id == "bl_register" then
		return true, false, "Not this life"
	end
	return state(self, life, act)
end
for i = 3, #process.args do
	local seedS, class = string.match(process.args[i], "^(%d+):(%a+)$")
	local s = tonumber(seedS) or 1
	want = class or "any"
	for k = 1, 6 do
		weights[k] = if table.find(LET, want) then (if LET[k] == want then 1 else 0) else stock[k]
	end
	sim.cardView = function(self: any, life: any)
		local v = isEnabledView(self, life)
		if want == "civ" and v.pending then
			for _, c in v.pending.choices do
				if licenceWay(life, c.index) then
					c.enabled = false
				end
			end
		end
		return v
	end
	local data = V.newProfile("Yoon")
	lines = {}
	local life = V.startLife(ctx, data, s, {})
	out(string.format("SEED %d (%s)  %s %s, origin %s, %s", s, want, life.first, life.last, tostring(life.origin), tostring(life.district)))
	for _, rel in life.relations do
		out(string.format("   %s: %s %s, %s", rel.kind, tostring(rel.first), tostring(rel.last or ""), tostring(rel.age)))
	end
	V.playLife(ctx, life, s, { maxAge = maxAge, people = true })
	out("\nEND age " .. life.age .. " " .. tostring(life.cause) .. " fate " .. tostring(life.fate))
	for _, l in ctx.pack.story.epilogue(sim, life) do
		out("   " .. l)
	end
	if outDir == "-" then
		print(table.concat(lines, "\n"))
	else
		fs.writeFile(outDir .. "/" .. want .. "_" .. s .. ".txt", table.concat(lines, "\n"))
		print("wrote", want, s, "age", life.age, #lines)
	end
end
