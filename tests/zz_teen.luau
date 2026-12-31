local process = require("@lune/process")
local V = require("./variety_lib")
local Loader = require("./loader")
local ctx = V.boot()
local sim, pack, root = ctx.sim, ctx.pack, ctx.root
local HW = sim.HW or Loader.require(root.Engine.HunterWorld)
local a, b = tonumber(process.args[1]) or 1, tonumber(process.args[2]) or 3
local full = process.args[3] == "full"
local tally, lives = {}, 0
for i = a, b do
	lives += 1
	local prof = V.newProfile("Yoon")
	local life = V.startLife(ctx, prof, 2100 + i * 37, {})
	local gates = 0
	local function clear(show)
		local n = 0
		for _ = 1, 30 do
			local id = life.pending
			if not id then break end
			n += 1
			local v = sim:view(life).pending
			local k
			local line = ""
			for _, c in (v and v.choices) or {} do
				if c.enabled then
					k = k or c.index
				end
				line ..= "\n          [" .. tostring(c.label) .. (if c.hint then " | " .. tostring(c.hint) else "") .. "]"
			end
			if show then
				print(string.format("    age %d g%d  %-26s %s", life.age, gates, id, tostring(v and v.title)))
				if full then print("        " .. tostring(v and v.text) .. line) end
				local r = tally[id] or 0
				tally[id] = r + 1
			end
			-- (a different answer each life)
			local picks = {}
			for _, c in (v and v.choices) or {} do if c.enabled then table.insert(picks, c.index) end end
			k = picks[(i + n) % math.max(#picks, 1) + 1]
			if not k or not sim:choose(life, k) then life.pending = nil end
			if life.battle then life.battle.hp = 1 Loader.finishBattle(sim, life) end
			if life.run then Loader.finishRun(sim, life) end
			life.duel = nil
		end
		return n
	end
	clear(false)
	while life.alive and life.age < 11 do
		life.stats.vitality = math.max(life.stats.vitality, 60)
		Loader.ageUp(sim, life)
		clear(false)
	end
	print("LIFE " .. i)
	while life.alive and life.age < 18 do
		life.stats.vitality = math.max(life.stats.vitality, 60)
		local rep = sim:ageUp(life)
		local e = {}
		for _, x in (rep and rep.entries) or {} do table.insert(e, tostring(x.text)) end
		print(string.format("  == age %d (%s) %s", life.age, tostring(life.form), if full then table.concat(e, " / ") else ""))
		clear(true)
		if life.age == 12 then life.form = "hunter_e" life.flags.licensed = true end
		for _ = 1, 3 do
			gates += 1
			local counts = HW.state(life).counts
			counts.raids = (counts.raids or 0) + 1
			life.stats.strength = math.min(sim:statCap(life, "strength"), (life.stats.strength or 0) + 3)
			if HW.reassess then HW.reassess(sim, life) end
			sim:advance(life, sim.newReport(), true)
			clear(true)
		end
	end
end
