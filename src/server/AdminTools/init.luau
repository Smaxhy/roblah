--[[
	THE MOD MENU'S TOOLS (server). server/Admin asks who may, and hands over here.

		Guard      what may be sent, how often, and what is asked about first
		Actions    what the menu offers, as data (only an admin is sent it)
		Snapshot   "put my life back"

		AdminTools.install(env) -> {
			ops        op -> fn(who, payload) -> error?, words?, data?      who = { admin, target, session, data }
			snap       the copies of lives (Snapshot)
			counted    runs a gift and remembers how much it gave
			left       a player went: the switches they had on end, and the copies of their lives go
		}
]]

local Tools = {}

Tools.Guard = require(script:WaitForChild("Guard")) :: any
Tools.Actions = require(script:WaitForChild("Actions")) :: any
Tools.Snapshot = require(script:WaitForChild("Snapshot")) :: any
Tools.Presets = require(script:WaitForChild("Presets")) :: any
Tools.Climb = require(script:WaitForChild("Climb")) :: any
Tools.Fight = require(script:WaitForChild("Fight")) :: any
Tools.Gates = require(script:WaitForChild("Gates")) :: any
Tools.World = require(script:WaitForChild("World")) :: any
Tools.Checks = require(script:WaitForChild("Checks")) :: any
Tools.Latest = require(script:WaitForChild("Latest")) :: any

function Tools.install(env: any): any
	local S = env.S
	local ops: { [string]: any } = {}
	local snap = Tools.Snapshot.new()
	-- (tests: these change what a life is or how it fights, so it is copied and marked first)
	local T: any = { ops = ops, snap = snap, env = env, tests = {}, own = {} }
	env.tools = T
	env.mod = env.hunterMod

	-- the life on their screen and in the city again, after the save changed under it
	function T.refresh(player: any, session: any, words: string?)
		local HL = S.HunterLive
		if HL and HL.progress and HL.progress.refresh then
			pcall(HL.progress.refresh, player, session)
		end
		if HL and HL.refreshGear then
			pcall(HL.refreshGear, player)
		end
		env.pushLife(player, session, nil, words)
	end

	-- a gift to the account: what it gave is remembered, so it can be taken back by itself
	local FIELD = { rolls = "rolls", glow = "glow", lunacy = "lunacy" }
	function T.counted(player: any, data: any, op: string, run: () -> string?): string?
		local field = FIELD[op]
		local n0 = if field then tonumber(data[field]) or 0 else 0
		local had = { cosmetics = table.clone(data.cosmetics or {}), unlocked = table.clone(data.unlocked or {}) }
		local words = run()
		if field then
			snap.gift(player, field, (tonumber(data[field]) or 0) - n0)
		else
			for name, before in had do
				for key in data[name] or {} do
					if not before[key] then
						snap.unlocked(player, name, key)
					end
				end
			end
		end
		return words
	end

	function ops.restore(who: any, _a: any): (string?, string?)
		if not snap.has(who.target, who.data) then
			return if snap.has(who.target) then "This life wasn't changed. The one that was is in MY LIVES." else "Nothing was changed yet."
		end
		snap.restore(who.target, who.data)
		if T.latest and T.latest.restored then
			T.latest.restored(who)
		end
		if T.fight then
			T.fight.off(who.target)
		end
		T.refresh(who.target, who.session, "Your life is back as it was.")
		return nil, "Your life is back as it was."
	end

	-- ── presets, fights, Gates (BitLeveling) ──
	if env.Content.hunterWorld and env.mod("Progression") then
		T.presets = Tools.Presets.new(env)
		T.fight = Tools.Fight.new(env)
		T.gates = Tools.Gates.new(env)
		T.climb = Tools.Climb.new(env, T.presets)
		for _, part in { T.fight, T.gates } do
			for op, fn in part.ops do
				ops[op] = fn
				T.tests[op] = true
			end
		end
		T.world = Tools.World.new(env)
		for op, fn in T.world.ops do
			ops[op] = fn
			T.tests[op] = T.world.tests[op]
		end
		T.latest = Tools.Latest.new(env)
		for op, fn in T.latest.ops do
			ops[op] = fn
			T.tests[op] = T.latest.tests[op]
		end
		T.tests.switchOff, T.tests.foesClear, T.tests.bounty, T.tests.gateNext = nil, nil, nil, true
		local function mine(who: any): any
			local s = S.sessions[who.admin]
			return s and s.profile.Data
		end
		local function done(who: any, err: string?, words: string?): (string?, string?)
			if err then
				return err, nil
			end
			local life = who.data.life
			life.pending, life.battle = nil, nil
			T.refresh(who.target, who.session, words)
			return nil, words
		end
		local function inGate(who: any): boolean
			local D = S.HunterLive and S.HunterLive.dungeons
			local inst = D and D.of(who.target)
			return inst ~= nil and not inst.done
		end
		function ops.preset(who: any, a: any): (string?, string?)
			if inGate(who) then
				return "Not inside a Gate. Leave it first (Gates, Leave)."
			end
			return done(who, T.presets.wear(tostring(a.id), who.data.life, who.data, a.class or env.classOf(who.data.life)))
		end
		function ops.presetLoad(who: any, a: any): (string?, string?)
			if inGate(who) then
				return "Not inside a Gate. Leave it first (Gates, Leave)."
			end
			return done(who, T.presets.load(a.id, mine(who), who.data.life, who.data))
		end
		function ops.presetSave(who: any, a: any): (string?, string?)
			local life = who.data.life
			if not life then
				return "Start a life first."
			end
			local r = env.rankOf(life) or 0
			local sub = (if r > 0 then string.sub("EDCBAS", r, r) .. "-rank" else "Unawakened") .. (if env.classOf(life) then "  ·  " .. env.classOf(life) else "")
			return T.presets.save(a.name, life, who.data, mine(who), sub)
		end
		function ops.presetDrop(who: any, a: any): (string?, string?)
			return T.presets.drop(a.id, mine(who))
		end
		T.tests.preset, T.tests.presetLoad = true, true
		-- (what a life is past S: put on like a preset)
		for op, fn in T.climb.ops do
			T.tests[op] = true
			ops[op] = function(who: any, a: any): (string?, string?)
				if op == "difficulty" then
					-- (nothing on the screen changes: what waits there, waits on)
					return fn(who, a)
				elseif inGate(who) then
					return "Not inside a Gate. Leave it first (Gates, Leave)."
				end
				return done(who, fn(who, a))
			end
		end
		for _, op in { "switch", "switchOff", "foe", "foesClear", "foeHealth", "myHealth", "dummy", "tryMove", "presetSave", "presetDrop" } do
			T.own[op] = true
		end
		T.checks = Tools.Checks.new(env)
		for op, fn in T.checks.ops do
			ops[op] = fn
		end
		for _, op in T.checks.own do
			T.own[op] = true
		end
	end

	-- the names these work with, for the menu's lists and its search
	function T.catalog(cat: any)
		if not T.presets then
			return
		end
		local HW = S.Engine.HunterWorld
		cat.presets, cat.presetsClass = T.presets.list(), T.presets.list("class")
		cat.foes = {}
		local Monsters = env.mod("Monsters")
		for _, id in (Monsters and Monsters.ORDER) or {} do
			local d = Monsters.DEFS[id]
			local fam = Monsters.FAMILIES[d.family]
			table.insert(cat.foes, { id = id, name = d.name or id, sub = HW.rankLetter(d.rank) .. "-rank" .. (if type(fam) == "table" and fam.name then "  ·  " .. fam.name else ""), r = d.rank })
		end
		cat.fights = {}
		local Battle = S.Engine.Battle
		for id, b in env.Content.bosses or {} do
			if type(b) == "table" and b.name and b.kind ~= "halls" and Battle and Battle.def(env.sim, id) then
				table.insert(cat.fights, { id = id, name = b.name, sub = b.title })
			end
		end
		table.sort(cat.fights, function(a, b)
			return if a.name ~= b.name then a.name < b.name else a.id < b.id
		end)
		cat.switches = Tools.Fight.SWITCH
		T.world.catalog(cat)
		T.climb.catalog(cat)
		T.gates.catalog(cat)
		T.latest.catalog(cat)
	end

	-- what the menu shows that changes: their saved presets, the switches that are on
	function T.view(player: any): any
		local s = S.sessions[player]
		return {
			mine = if T.presets and s then T.presets.mine(s.profile.Data) else nil,
			on = if T.fight then T.fight.state(player) else nil,
			marks = s and s.profile.Data.modTools and s.profile.Data.modTools.marks or nil,
			favs = s and s.profile.Data.modTools and s.profile.Data.modTools.favs or nil,
		}
	end

	-- a player goes: the switches they had on are off again. WHAT THE MENU GAVE STAYS GIVEN: nothing here or
	-- anywhere else takes it back (only ops.restore does, when it's pressed). A preset, a Monarch or a difficulty
	-- used to come off here, and the whole life with it was put back to before the first press of that visit
	function T.left(player: any, _session: any)
		if T.fight then
			pcall(T.fight.off, player)
		end
		snap.forget(player)
	end
	S.adminLeft = T.left
	return T
end

return Tools
