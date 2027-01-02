--[[
	A RIVAL CHALLENGES YOUR GUILD (BitLeveling, server; part of GuildWars).

		local C = GuildChallenge.new(GuildWars, L)        L = GuildWars.install's, and L.keyOf / L.sideFor
		C.step(now)                        now and then a guild of the Guild Quarter picks a fight
		C.open                             the one that is open: { id, key, from, till, told }
		C.of(player)                       it, if it is for this player to answer
		C.answer(player, alert, yes)       from the ALERTS page or the war screen -> { ok, toast | error }
		C.tidy(life)                       a line in ALERTS whose challenge is over says "Closed"

	It is a line on the ALERTS page and the News, never a card on the screen; one is open at a time on a
	server, and it waits TEN MINUTES. In a guild of the world any member can take it up (the guild's own
	people fight beside them); in a player's guild only its leader is asked.
	NO ends it, and costs nothing. NO ANSWER gives them the win: a loss on the record of whoever was
	asked, a little of their guild's standing gone (a loss on the season's board for a player's guild),
	and one notice that says so.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local pack = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling")
local GW = require(pack:WaitForChild("GuildWars")) :: any
local Guilds = require(pack:WaitForChild("Guilds")) :: any
local Money = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Engine"):WaitForChild("Money")) :: any

local GuildChallenge = {}
GuildChallenge.FIRST = 300 -- seconds in the city before a server's first one
GuildChallenge.EVERY = 1200 -- between the end of one and the next
GuildChallenge.WAITS = 600 -- how long it stands
GuildChallenge.AGE = 17 -- (the age a guild takes you at)

function GuildChallenge.new(GuildWars: any, L: any): any
	local self: any = { open = nil, nextAt = nil }
	local S = L.S
	local n = 0

	local function lifeOf(p: Player): any
		local ok, life = pcall(L.lifeOf, S.sessions[p])
		return if ok then life else nil
	end
	-- who could be asked now: { key = { players } } (in the city, not in a Gate, their guild at peace)
	local function asked(): { any }
		local by, list = {}, {}
		for p, w in L.walking do
			local life = not w.dungeon and p.Parent and lifeOf(p)
			local key = life and life.alive and (life.age or 0) >= GuildChallenge.AGE and L.keyOf(p)
			if key and not GuildWars.warOf(key) and Guilds.wants(Guilds.state(life), "challenge") and (type(key) == "string" or key.owner == p) then
				if not by[key] then
					by[key] = { key = key, players = {} }
					table.insert(list, by[key])
				end
				table.insert(by[key].players, p)
			end
		end
		return list
	end
	-- who picks the fight: a rival of theirs first, then anybody of the Quarter who isn't a friend; a
	-- guild you beat last time wants it back
	local function from(o: any): any
		local own = if type(o.key) == "string" then Guilds.byId[o.key] else nil
		local life = lifeOf(o.players[1])
		local best, score = nil, -1
		for _, g in GW.rivalsFor() do
			local tie = own and Guilds.people.tie(own, g)
			if g.id ~= o.key and tie ~= "friend" and not GuildWars.warOf(g.id) and life.gd.guild ~= g.id then
				local past = GW.against(life, g.id)
				local v = math.random() + (if tie == "rival" then 1 else 0) + (if past and past.last == "w" then 0.6 else 0)
				if v > score then
					best, score = g, v
				end
			end
		end
		return best
	end
	local function alertOf(p: Player): any
		local life = lifeOf(p)
		local id = self.open and self.open.told[p]
		return if life and id then Guilds.alertById(life, id) else nil
	end
	-- nobody answered in time: the win is theirs, and whoever left it lying hears so, once
	local function late(p: Player, c: any)
		local life = lifeOf(p)
		if not life then
			return
		end
		GW.forfeit(life, c.from.id)
		local what = string.format("Nobody answered %s: the win is theirs.", c.from.short)
		if type(c.key) == "string" then
			local def, Rec = Guilds.byId[c.key], Guilds.record
			local was = Rec.place(life, def)
			Rec.shift(life, def, -GuildWars.STANDING)
			Rec.shift(life, c.from, GuildWars.STANDING)
			local place = Rec.place(life, def)
			what ..= string.format(" %s loses standing%s.", def.short, if place > was then string.format(", down to No. %d in the world", place) else "")
			Guilds.hear(life, "stayed", { vs = c.from.short })
		else
			what ..= " It counts as a loss this season."
			if S.World and S.World.war and life.tested ~= true then
				pcall(S.World.war, c.key, 0, "lost", c.id)
			end
		end
		pcall(S.pushTo, p, { toast = what, toastTitle = "NO ANSWER", toastLevel = "warning" })
	end
	local function close(now: number, how: string?)
		local c = self.open
		if not c then
			return
		end
		for p in c.told do
			local a = p.Parent and alertOf(p)
			if a and not a.done then
				a.action = "none"
				a[if how == "taken" then "done" else "expired"] = true
				a.text = if how == "taken" then "Your guild took them on." elseif how == "late" then "Nobody answered. The win is theirs." else "They stopped waiting."
				if how == "late" and L.keyOf(p) == c.key then
					late(p, c)
				end
			end
		end
		self.open = nil
		self.nextAt = now + GuildChallenge.EVERY
	end

	function self.step(now: number)
		local c = self.open
		if c then
			-- (over: too late, everybody it was for is gone, or one of the two is at war by now)
			local left = false
			for p in c.told do
				left = left or (p.Parent ~= nil and L.keyOf(p) == c.key)
			end
			if not left or GuildWars.warOf(c.key) or GuildWars.warOf(c.from.id) then
				close(now)
			elseif now >= c.till then
				close(now, "late")
			end
			return
		end
		if self.nextAt and now < self.nextAt then
			return
		end
		local list = asked()
		if #list == 0 then
			return
		elseif not self.nextAt then
			self.nextAt = now + GuildChallenge.FIRST
			return
		end
		local o = list[math.random(1, #list)]
		local g = from(o)
		if g then
			self.send(o, g, now)
		else
			self.nextAt = now + GuildChallenge.EVERY
		end
	end
	function self.send(o: any, g: any, now: number)
		n += 1
		local c = { id = string.format("%s:%d:%d", tostring(game.JobId), os.time(), n), key = o.key, from = g, till = now + GuildChallenge.WAITS, told = {} :: { [any]: number } }
		self.open = c
		for _, p in o.players do
			local life = lifeOf(p)
			local past = GW.against(life, g.id)
			local a = Guilds.addAlert(life, {
				kind = "challenge", live = true, war = c.id, guild = g.id, action = "war", tone = "danger",
				title = string.upper(g.short) .. (if past and past.last == "w" then " WANTS A REMATCH" else " CHALLENGES YOUR GUILD"),
				text = string.format("War at their tower. Win: %s and their Gates this season. No answer in %d minutes, and the win is theirs.", Money.say(GW.prize(g.tier)), GuildChallenge.WAITS // 60),
			})
			c.told[p] = a.id
			local gates = S.HunterLive and S.HunterLive.gates
			pcall(S.pushTo, p, {
				gateAlert = { id = a.id, title = a.title, text = a.text, tone = a.tone, action = a.action, live = true, quiet = true },
				guilds = if gates and gates.view then gates.view(p, life) else nil,
			})
		end
	end

	function self.of(p: Player): any
		local c = self.open
		local a = c and c.told[p] and alertOf(p)
		return if c and L.keyOf(p) == c.key and a and not a.done then c else nil
	end
	function self.tidy(life: any)
		for _, a in (life.gd and life.gd.alerts) or {} do
			if a.kind == "challenge" and a.action == "war" and not (self.open and a.war == self.open.id) then
				a.action, a.expired = "none", true
				a.text = "They stopped waiting."
			end
		end
	end
	function self.answer(p: Player, a: any?, yes: boolean): any
		local c = self.of(p)
		if not c or (a and a.war ~= c.id) then
			local life = lifeOf(p)
			if life then
				self.tidy(life)
			end
			return { ok = false, error = "They stopped waiting. There will be another time." }
		end
		local now = os.clock()
		if not yes then
			-- (in a guild of the world the others can still say yes)
			local mine = alertOf(p)
			mine.read, mine.done, mine.action = true, true, "none"
			mine.text = "You told them no."
			local left = false
			for q in c.told do
				left = left or self.of(q) ~= nil
			end
			if not left then
				close(now)
			end
			return { ok = true, toast = "You told " .. c.from.short .. " no." }
		end
		local w = L.walking[p]
		if not w or w.dungeon then
			return { ok = false, error = "Walk the city first (and leave any Gate)." }
		end
		local key, from_ = c.key, c.from
		if GuildWars.warOf(key) or GuildWars.warOf(from_.id) then
			close(now)
			return { ok = false, error = "One of you is already at war." }
		end
		close(now, "taken")
		GuildWars.start(L.sideFor(key), { kind = "npc", key = from_.id, name = from_.name, guild = from_ }, now)
		-- (and you are there: the fight is on)
		local r = S.handlers.gwGo(p, S.sessions[p])
		return { ok = true, toast = if r and r.ok then "The war with " .. from_.short .. " is on. Take the glowing points!" else "The war with " .. from_.short .. " is on. Go to their tower." }
	end
	return self
end

return GuildChallenge
