--[[
	THE AUTHORITY, ON THE SERVER (BitLeveling; Hunter/Authority has the numbers, docs/LEVELER.md part B the idea).

	THE ROLL. When THE SYSTEM falls, HunterLive/Beneath/Prize asks once for each Hunter who brought it down:

		Authority.roll(player, session, inst) -> boolean     won it just now?
		Authority.has(session) -> boolean                    is this player an heir (any life, for ever)?
		Authority.view(session) -> table | nil               all a screen needs, or nil

	How it is kept safe:
	  - it is rolled here, by a Random only this file holds. No handler, no remote and no payload leads to it;
	    the chance is read from shared/Beneath/Config.INHERIT at that moment, on the server.
	  - once for each Gate and Hunter: a second question about the same one is a no, without a roll.
	  - somebody who has it never rolls again.
	  - it is saved the moment it is won, and a line goes into the server's log.
	The record is profile.Data.authority: the PLAYER's own. A new life, another of their lives and the Hunter record
	starting over (server/init startHunterRecord) don't touch it, and nothing that comes from a client is written there.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LifeSim = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim"))
local Data = require(LifeSim:WaitForChild("Hunter"):WaitForChild("Authority")) :: any
local Config = require(LifeSim:WaitForChild("Beneath"):WaitForChild("Config")) :: any
local Progression = require(LifeSim:WaitForChild("Hunter"):WaitForChild("Progression")) :: any

local Authority: any = { Data = Data }
local rng = Random.new()
-- (which Hunters have had their one roll in which Gate: gone with the Gate)
local asked: { [any]: { [number]: boolean } } = setmetatable({}, { __mode = "k" }) :: any

-- one throw (a field of its own only so that tests/authority_check can count what it is asked with)
Authority.draw = function(chance: number): boolean
	return rng:NextNumber() < chance
end
function Authority.chance(): number
	local c = tonumber(Config.INHERIT and Config.INHERIT.chance) or 0
	return if c ~= c then 0 else math.clamp(c, 0, 1)
end

-- ── the record ──
local clean: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
function Authority.record(session: any): any?
	local data = session and session.profile and session.profile.Data
	local raw = data and data.authority
	if type(raw) ~= "table" then
		return nil
	end
	if clean[session] ~= raw then
		raw = Data.clean(raw)
		data.authority = raw
		clean[session] = raw
	end
	return raw
end
function Authority.has(session: any): boolean
	return Authority.record(session) ~= nil
end
local function lifeOf(session: any): any
	local life = session and session.profile and session.profile.Data.life
	return if type(life) == "table" then life else nil
end
-- has the life they are living taken it up? (life.flags.sys_heir. Not flags.heir: that is a life somebody's child goes on)
function Authority.awake(session: any): boolean
	local life = lifeOf(session)
	return life ~= nil and type(life.flags) == "table" and life.flags.sys_heir == true and Authority.has(session)
end
-- saved at once: it is not something to lose to a server that goes down a minute later
function Authority.save(session: any)
	local ok, err = pcall(function()
		session.profile:Save()
	end)
	if not ok then
		warn("[Authority] not saved at once (it is saved with the next one): " .. tostring(err))
	end
end

-- this life walks as an heir from now on: the Leveler's rules are its rules (HunterLive/Leveler)
Authority.onTaken = {} :: { (any, any, boolean) -> () } -- (player, session, is it the first time)
function Authority.take(player: any, session: any, first: boolean?): boolean
	local life, rec = lifeOf(session), Authority.record(session)
	if not life or not rec then
		return false
	end
	life.flags = if type(life.flags) == "table" then life.flags else {}
	if life.flags.sys_heir ~= true and not first then
		rec.lives = math.min(1e6, rec.lives + 1)
	end
	life.flags.sys_lev = if life.flags.leveler then life.flags.sys_lev else true -- (the Leveler only because of this)
	life.flags.sys_heir, life.flags.leveler, life.flags.heir_asked = true, true, true
	for _, fn in Authority.onTaken do
		local ok, err = pcall(fn, player, session, first == true)
		if not ok then
			warn("[Authority] " .. tostring(err))
		end
	end
	return true
end

-- what makes an heir. Nothing calls this but the roll below and the mod menu's own button (server, admins only)
function Authority.grant(player: any, session: any, by: string): boolean
	local data = session and session.profile and session.profile.Data
	if not data or Authority.has(session) then
		return false
	end
	data.authority = Data.clean({ at = os.time(), by = by, step = 0, lives = 1 })
	clean[session] = data.authority
	Authority.take(player, session, true)
	Authority.save(session)
	-- (whoever is about hears that it happened, and not to whom)
	if by == "system" and Authority.heard then
		pcall(Authority.heard, "Something under the world has changed hands.")
	end
	return true
end

local function told(player: any, inst: any, won: boolean)
	if Config.INHERIT and Config.INHERIT.log then
		print(string.format("[Authority] %s (%d) brought down THE SYSTEM, Gate %s: one roll, %s", tostring(player.Name), player.UserId, tostring(inst.id or "?"), if won then "CHOSEN" else "no"))
	end
end
-- chance: only the mod menu's own roll gives one (server/AdminTools, after it has asked who is pressing)
local function rollOnce(player: any, session: any, inst: any, chance: number, by: string): boolean
	local id = player and tonumber(player.UserId)
	if not id or type(inst) ~= "table" or not (session and session.profile and session.profile.Data) then
		return false
	end
	local of = asked[inst] or {}
	asked[inst] = of
	if of[id] then
		return false
	end
	of[id] = true
	if Authority.has(session) then
		return false
	end
	local won = chance > 0 and Authority.draw(chance) == true
	if by == "system" then
		told(player, inst, won)
	end
	return won and Authority.grant(player, session, by)
end
function Authority.roll(player: any, session: any, inst: any): boolean
	return rollOnce(player, session, inst, Authority.chance(), "system")
end
function Authority.rollWith(player: any, session: any, chance: number): boolean
	return rollOnce(player, session, {}, math.clamp(tonumber(chance) or 0, 0, 1), "test")
end

-- ── the mod menu's own hand (server/AdminTools/Latest `heir`) ──
-- An heir made there stays on the account, as a real one does. What was there before is kept beside it until it is
-- given back: nothing, or a record somebody really earned
function Authority.borrow(session: any)
	local data = session.profile.Data
	if data.authorityWas == nil then
		local rec = Authority.record(session)
		data.authorityWas = { rec = if rec then Data.clean(rec) else false, awake = Authority.awake(session) }
	end
end
function Authority.borrowed(data: any): boolean
	return type(data) == "table" and type(data.authorityWas) == "table"
end
function Authority.giveBack(session: any): boolean
	local data = session.profile.Data
	local was = data.authorityWas
	if type(was) ~= "table" then
		return false
	end
	data.authority, data.authorityWas = Data.clean(was.rec), nil
	local life = lifeOf(session)
	local fl = life and life.flags
	if type(fl) == "table" and not (data.authority and was.awake) then
		for _, k in { "sys_heir", "heir_asked", "heir_yes", "heir_later", "heir_no", "heir_wait" } do
			fl[k] = nil
		end
		if fl.sys_lev then
			fl.leveler, fl.sys_lev = nil, nil
			local st = data.hlProg
			if type(st) == "table" then
				st.lev = nil
			end
		end
	end
	session.heirTest, session.heirMission = nil, nil
	Authority.save(session)
	return true
end

-- ── what a screen is told ──
function Authority.view(session: any): any?
	local rec = Authority.record(session)
	if not rec then
		return nil
	end
	local own, health = Data.share(rec)
	local out: any = { step = rec.step, at = rec.at, lives = rec.lives, pick = rec.pick, awake = Authority.awake(session), own = own, health = health, abilities = {}, missions = {} }
	for n, a in Data.ABILITIES do
		local f = Data.form(rec, n)
		local ready, missing = Data.ready(rec, n)
		out.abilities[n] = { id = a.id, form = f, use = rec.use[a.id], need = a.uses[f + 1], ready = ready or nil, missing = missing }
	end
	for _, m in Data.MISSIONS do
		out.missions[m.id] = tonumber(rec.done[m.id]) or 0
	end
	local trial = Data.TRIALS[rec.step + 1]
	out.trial = if trial then { id = trial.id, name = trial.name, level = trial.level, line = trial.line } else nil
	local st = session.profile.Data.hlProg
	out.level = (Progression.levelOf(type(st) == "table" and tonumber(st.xp) or 0))
	out.back = if session.heirTest then Data.STEPS else Data.back(out.level)
	return out
end

-- ══ on the live server ══════════════════════════════════════════════════════
--[[	Handler hwHeir { op, n?, aim? }, for an heir alone; what comes back always has ok:
		use    one of the five (HunterLive/AuthorityArts asks everything again)
		pick   which of them the key means
		trial  the next step's Gate: its card comes up in the life
		wake   a later life takes it up
		view   what the page shows
	Nothing in here makes an heir of somebody who isn't one.
	A LATER LIFE is asked once by a card, after its license: yes, not yet (again five years on), or not in this life. ]]
function Authority.install(L: any): any
	local S, sim = L.S, L.sim
	local Arts = (require(script.Parent:WaitForChild("AuthorityArts")) :: any).install(L, Authority)
	local PW, D = S.HunterLive.power, L.dungeons
	local W: any = { Authority = Authority, arts = Arts, kill = Arts.kill, gateEnd = Arts.gateEnd }
	if PW then
		PW.heir = Arts
	end
	if D and D.classTrial then
		D.classTrial.heir = Arts.rule
	end
	function Authority.heard(text: string)
		L.event:FireAllClients({ fx = "story", who = "", line = text, tone = "strange" })
	end

	local function push(player: any, session: any, report: any)
		if S.pushTo and S.lifeResponse then
			pcall(function()
				S.pushTo(player, S.lifeResponse(session, report))
			end)
		end
	end
	local OPS: { [string]: (any, any, any) -> any } = {}
	function OPS.use(player, session, payload)
		local res = Arts.use(player, session, payload)
		res.cools = Arts.cools(player) -- (all five: Four Seconds may have moved the others on)
		return res
	end
	function OPS.view(player, session)
		return { ok = true, heir = Authority.view(session), cools = Arts.cools(player) }
	end
	function OPS.pick(_, session, payload)
		local rec, n = Authority.record(session), tonumber(payload.n)
		if not Authority.awake(session) or not n or n ~= math.floor(n) or n < 1 or n > rec.step then
			return { ok = false, error = "That one isn't yours yet." }
		end
		rec.pick = n
		return { ok = true, heir = Authority.view(session) }
	end
	function OPS.trial(player, session)
		local rec, life = Authority.record(session), lifeOf(session)
		local t = Data.TRIALS[rec.step + 1]
		if not Authority.awake(session) or not life or not t then
			return { ok = false, error = "There is no door left." }
		end
		local v = Authority.view(session)
		if v.level < t.level and not session.heirTest then
			return { ok = false, error = string.format("This door opens at Hunter Level %d.", t.level) }
		end
		local report, err = sim:forceEvent(life, "bl_" .. t.id)
		if not report then
			return { ok = false, error = err or "The door stays shut right now." }
		end
		push(player, session, report)
		return { ok = true, toast = t.name .. ": the door is waiting in your life." }
	end
	function OPS.wake(player, session)
		local life = lifeOf(session)
		if not life or Authority.awake(session) then
			return { ok = false, error = "It is awake already." }
		end
		if life.flags.licensed ~= true then
			return { ok = false, error = "First this life needs its Hunter License." }
		end
		Authority.take(player, session, false)
		Authority.save(session)
		return { ok = true, heir = Authority.view(session), toast = "It was waiting for you." }
	end
	function S.handlers.hwHeir(player: any, session: any, payload: any): any
		local op = type(payload) == "table" and type(payload.op) == "string" and OPS[payload.op] or nil
		if not op or not Authority.has(session) then
			return { ok = false, error = "Nothing answers." }
		end
		return op(player, session, payload)
	end

	-- a later life: asked by a card, and what it said
	local nextAsk = 0
	local function ask(now: number)
		if now < nextAsk then
			return
		end
		nextAsk = now + 3
		for player, session in S.sessions do
			local life = lifeOf(session)
			if not life or life.alive == false or type(life.flags) ~= "table" or life.flags.sys_heir or not Authority.has(session) then
				continue
			end
			local fl = life.flags
			if fl.heir_yes then
				fl.heir_yes = nil
				Authority.take(player, session, false)
				Authority.save(session)
			elseif fl.heir_later then
				fl.heir_later, fl.heir_asked = nil, nil
				fl.heir_wait = (tonumber(life.year) or 0) + 5
			elseif fl.licensed and not fl.heir_no and not fl.heir_asked and (fl.heir_wait == nil or (tonumber(life.year) or 0) >= (tonumber(fl.heir_wait) or 0)) then
				fl.heir_asked = true
				life.queue = if type(life.queue) == "table" then life.queue else {}
				table.insert(life.queue, 1, "bl_heir_again")
			end
		end
	end
	function W.step(now: number)
		Arts.step(now)
		ask(now)
	end
	-- (tests and the mod menu: an heir who has opened the first n steps. Never for somebody who isn't one)
	function W.testStep(player: any, session: any, n: number)
		local rec = Authority.record(session)
		if not rec then
			return
		end
		n = math.clamp(math.floor(n), 0, Data.STEPS)
		rec.step, rec.pick = n, if n > 0 then n else nil
		for i, a in Data.ABILITIES do
			rec.form[a.id] = if i <= n then math.max(1, rec.form[a.id] or 1) else nil
		end
		session.heirTest = true
		if PW and PW.sync then
			PW.sync(session)
		end
		Authority.save(session)
	end
	-- (the mod menu: the next mission, all but its last time done and everything before it behind them)
	function W.testMission(player: any, session: any): any?
		local rec = Authority.record(session)
		if not rec then
			return nil
		end
		local n = (tonumber(session.heirMission) or 0) % #Data.MISSIONS + 1
		session.heirMission = n
		local m = Data.MISSIONS[n]
		local a = Data.byId[m.ability]
		W.testStep(player, session, math.max(rec.step, a.n))
		rec.pick = a.n
		rec.form[a.id], rec.use[a.id] = m.form - 1, a.uses[m.form]
		for _, o in Data.MISSIONS do
			if o.ability == m.ability then
				rec.done[o.id] = if o.form < m.form then o.need elseif o == m and m.need > 1 then m.need - 1 else nil
			end
		end
		if PW and PW.sync then
			PW.sync(session)
		end
		Authority.save(session)
		return m
	end
	return W
end

return Authority
