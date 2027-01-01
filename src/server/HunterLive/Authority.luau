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
local LifeSim = ReplicatedStorage:WaitForChild("LifeSim")
local Data = require(LifeSim:WaitForChild("Hunter"):WaitForChild("Authority")) :: any
local Config = require(LifeSim:WaitForChild("Beneath"):WaitForChild("Config")) :: any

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
-- has the life they are living taken it up?
function Authority.awake(session: any): boolean
	local life = lifeOf(session)
	return life ~= nil and type(life.flags) == "table" and life.flags.heir == true and Authority.has(session)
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
	if life.flags.heir ~= true and not first then
		rec.lives = math.min(1e6, rec.lives + 1)
	end
	life.flags.heir, life.flags.leveler, life.flags.heir_asked = true, true, true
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
	return out
end

return Authority
