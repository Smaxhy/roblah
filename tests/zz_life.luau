local process = require("@lune/process")
local V = require("./variety_lib")
local Loader = require("./loader")
local ctx = V.boot()
local sim, pack, root = ctx.sim, ctx.pack, ctx.root
local HW = sim.HW or Loader.require(root.Engine.HunterWorld)
local seed = tonumber(process.args[1]) or 1
local prof = V.newProfile("Yoon")
local life, rep0 = V.startLife(ctx, prof, 5100 + seed * 37, {})
local gates, cards = 0, 0
local function feed(rep)
	for _, x in (rep and rep.entries) or {} do
		if x.text and x.kind ~= "year" and x.kind ~= "event" then print("      . [" .. tostring(x.kind) .. "] " .. (if x.title then tostring(x.title) .. ": " else "") .. tostring(x.text)) end
	end
end
local function clear()
	for _ = 1, 30 do
		local id = life.pending
		if not id then break end
		cards += 1
		local v = sim:view(life).pending
		print(string.format("\n  #%d age %d g%d <%s> **%s**\n     %s", cards, life.age, gates, id, tostring(v and v.title), tostring(v and v.text)))
		local picks = {}
		for _, c in (v and v.choices) or {} do
			print("       - " .. tostring(c.label) .. (if c.hint then "  (" .. tostring(c.hint) .. ")" else "") .. (if c.enabled then "" else " [no]"))
			if c.enabled then table.insert(picks, c.index) end
		end
		local k = picks[(seed + cards) % math.max(#picks, 1) + 1]
		local r = k and sim:choose(life, k)
		if not r then print("       !! cannot choose") life.pending = nil end
		print("     > " .. tostring(k))
		if type(r) == "table" then feed(r) end
		if life.battle then life.battle.hp = 1 Loader.finishBattle(sim, life) end
		if life.run then Loader.finishRun(sim, life) end
		life.duel = nil
		sim:advance(life, sim.newReport(), true)
	end
end
feed(rep0)
clear()
while life.alive and life.age < 18 do
	life.stats.vitality = math.max(life.stats.vitality, 60)
	local rep = sim:ageUp(life)
	print("\n==== AGE " .. life.age .. " (" .. tostring(life.form) .. ")")
	feed(rep)
	clear()
	if life.age == 12 and not life.flags.licensed then life.form = "hunter_e" life.flags.licensed = true end
	if life.age >= 12 then
		for _ = 1, 3 do
			gates += 1
			print("   -- Gate " .. gates .. " --")
			local counts = HW.state(life).counts
			counts.raids = (counts.raids or 0) + 1
			counts.won = (counts.won or 0) + 1
			life.stats.strength = math.min(sim:statCap(life, "strength"), (life.stats.strength or 0) + 3)
			if pack.afterSchool then
				if pack.afterSchool.ask(sim, life) then pack.afterSchool.result(life, gates % 3) end
				pack.afterSchool.gate(sim, life, true)
			end
			if HW.reassess then HW.reassess(sim, life) end
			sim:advance(life, sim.newReport(), true)
			clear()
		end
	end
end
