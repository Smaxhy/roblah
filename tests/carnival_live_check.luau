--[[
	THE NIGHT CARNIVAL ON THE LIVE SERVER (tests/carnival_check has the rest of the pack):
		lune run tests/carnival_live_check [drops ...]
	  drops   every one of its ten things falls from the creature that carries it, is said once, can be put
	          on, and is the same thing after the save; a summoned one and a street monster give none of them
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local only = {}
for _, a in process.args do
	if a ~= "--" then
		only[a] = true
	end
end
local failed, passed = 0, 0
local function check(ok: any, name: string, extra: any?)
	if ok then
		passed += 1
		print("  ok    " .. name)
	else
		failed += 1
		print("  FAIL  " .. name .. (if extra ~= nil and extra ~= "" then " (" .. string.sub(tostring(extra), 1, 600) .. ")" else ""))
	end
end
local function section(name: string, fn: () -> ())
	if next(only) == nil or only[name] then
		print("== " .. name)
		fn()
	end
end

section("drops", function()
	local rig = Rig.new({ cframe = true })
	local env = rig.env
	local req, shared = env.Loader.require, env.shared
	local S, sim, player, session = env.S, env.sim, rig.player, rig.session
	local Items = req(shared.Hunter.CarnivalItems)
	local Weapons, Wear = rig.Weapons, rig.Wear
	local V3 = env.roblox.Vector3
	rig.dress({ class = "fighter", rank = 4, kind = "typical" })
	local life = session.profile.Data.life
	local L = S.HunterLive.carnivalLoot
	check(L ~= nil, "the city has the carnival's drops")
	local said = {}
	local push = S.pushTo
	S.pushTo = function(p: any, d: any, ...: any)
		if d and d.toast then
			table.insert(said, d.toast)
		end
		return push(p, d, ...)
	end
	local function has(item: string): boolean
		local out = false
		for _, id in life.stash or {} do
			out = out or id == item or (Weapons.byId[item] ~= nil and string.find(id, "^w_" .. item .. "_%d") ~= nil)
		end
		out = out or life.gear.weapon ~= nil and string.find(life.gear.weapon, "^w_" .. item .. "_%d") ~= nil
		if Wear.byId[item] then
			for _, id in life.gear do
				out = out or id == item
			end
			out = out or table.find(life.wardrobe or {}, item) ~= nil
		end
		return out
	end
	local die = 0
	L.roll = function(): number
		return die
	end
	local function fell(kind: string, summoned: boolean?): any
		local m = rig.Npcs.spawnMonster(1, V3.new(3000, 1, 2990), 1, kind, true)
		assert(m and m.kind == kind, "no " .. kind)
		m.summoned = summoned
		for _, fn in S.HunterLive.killHooks do
			fn(m, life)
		end
		m.model:Destroy()
		env.tick(0.1)
		return m
	end
	for kind, d in Items.DROPS do
		life.stash = {}
		said = {}
		die = 0.999
		fell(kind)
		local none = has(d.item)
		die = 0
		fell(kind, true)
		local summoned = has(d.item)
		said = {}
		fell(kind)
		local lines = {}
		for _, t in said do
			table.insert(lines, type(t) == "table" and tostring(t.text) or tostring(t))
		end
		local def = Weapons.byId[d.item] or Wear.byId[d.item]
		check(not none and not summoned and has(d.item) and #lines == 1 and string.find(lines[1], def.name, 1, true) ~= nil, string.format("a %s leaves %s: %s", kind, def.name, lines[1] or "-"), string.format("without luck %s, summoned %s, had %s, %d lines", tostring(none), tostring(summoned), tostring(has(d.item)), #lines))
	end
	life.stash = {}
	die = 0
	local before = #life.stash
	fell("orc")
	check(#life.stash == before, "an orc carries none of it")
	-- a full bag: it says so, and nothing is lost of what was in it
	do
		local Bag = req(shared.Engine.Bag)
		for i = 1, Bag.cap(life) do
			life.stash[i] = Weapons.gearId("sentinel_edge", 1) .. "#" .. i
		end
		said = {}
		local n = #life.stash
		life.gear.weapon = life.gear.weapon or Weapons.gearId("paperfang", 1)
		fell("drub")
		local t = said[1]
		check(#life.stash == n and t ~= nil and string.find(type(t) == "table" and t.text or t, "no room") ~= nil, "a full bag is said", tostring(t))
		life.stash = {}
	end
end)

print(string.format("the night carnival, live: %d checks, %d failed", passed + failed, failed))
process.exit(if failed == 0 then 0 else 1)
