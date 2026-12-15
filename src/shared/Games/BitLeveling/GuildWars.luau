--[[
	GUILD WARS (BitLeveling, ORIGINAL GAME CONTENT; shared and pure: no Roblox services).
	The owner: "full on guild wars but properly implemented", "guild wars where you fight other
	guilds or strong hunters who are actually able to kill S ranks".

	A war is between a PLAYER GUILD of this server (the owner's guilds: server/HunterLive/
	Residences) and either an NPC GUILD of the Guild Quarter (Games/BitLeveling/GuildList: its
	members, its master) or another player guild. It runs as:

	  DECLARED  the leader declares (only a leader, one war at a time, a cooldown between two
	            wars on the same rival). Against a player guild its leader must ACCEPT; until
	            then nothing happens, and a refusal ends it.
	  LIVE      a BATTLE in the city: three objective points round the rival's tower forecourt
	            (a neutral square for two player guilds). Stand on a point to capture it; a point
	            held scores every second. The rival's Hunters come in waves (NPC Hunters with their
	            real moves: server/HunterLive/NpcHunters), and once the score is close to the end or
	            the clock runs low, their GUILD MASTER comes out as a boss. Two player guilds never
	            hurt each other: they race for the points while hired Hunters defend them.
	  OVER      the master falls (a win), the score reaches the target, the clock runs out (the
	            higher score wins) or a side offers PEACE (terms: a truce, a tribute paid, or a
	            surrender).
	  AFTER     consequences on every member's life: the war's SEASON SCORE, money, the guild's
	            standing (reputation), TERRITORY (the district's Gate rights for the season: the
	            rival's licences in its own district are yours to bid on first), members GAINED (a
	            rival Hunter who saw you win asks to join you, as an NPC ally) or LOST (one of yours
	            walks), news in the city and in every member's life story.

		GW.SEASON_DAYS, GW.RULES, GW.TERMS
		GW.seasonOf(unixTime) -> { id, name, endsIn }
		GW.rivalsFor(district?) -> { guild }            NPC guilds you can declare on
		GW.canDeclare(o) -> ok, why                    o = { leader, atWar, lastWar, rivalId, now, members }
		GW.new(o) -> war                               o = { id, a = side, b = side, now, points? }
		GW.step(war, presence, dt) -> events           presence[i] = { a = n, b = n } on each point
		GW.score(war, side, n, why) -> events          (a wave's Hunter down, the master down)
		GW.ended(war, now) -> winner?, why?
		GW.finish(war, winner, why) -> war
		GW.peace(war, term, bySide) -> ok, why          a side asks for peace on these terms
		GW.outcome(war, side, member) -> outcome        what one member of a side gets
		GW.applyOutcome(life, outcome, season)           onto a life (its record, money, news)
		GW.news(kind, war) -> string                    the city's headline for a moment of it
		GW.view(war, side, now) -> table                 what the HUD and the war screen show
]]

local GW = {}

GW.SEASON_DAYS = 7
GW.RULES = {
	points = 3, -- objective points on the field
	captureTime = 5, -- seconds of standing on a point alone to take it
	holdScore = 1, -- score a second for each point held
	waveEvery = 22, -- seconds between the rival's waves
	waveSize = { 2, 3, 3, 4 }, -- Hunters a wave, by wave number (then the last)
	kill = 4, -- score for one of the rival's Hunters down
	down = 10, -- score for the rival when one of yours is carried off the field
	masterScore = 60, -- score for its master down
	target = 300, -- the score that ends it
	length = 300, -- seconds the battle lasts at most
	masterAt = 0.55, -- the master comes when a side is this far to the target, or this far through the clock
	cooldown = 600, -- seconds before a guild may declare on the same rival again
	acceptFor = 60, -- seconds a player guild's leader has to accept
	minMembers = 1, -- a guild of one may fight (a solo guild: the spotlight is on you)
	maxPerSide = 8, -- who counts on a side (the server holds 16)
}
local R = GW.RULES

-- the peace terms (simple words: what each costs)
GW.TERMS = {
	truce = { name = "Truce", text = "Both sides stop. Nobody wins, nobody pays.", scoreA = 0, scoreB = 0, pay = 0 },
	tribute = { name = "Pay tribute", text = "You pay to end it. They keep their ground.", scoreA = -20, scoreB = 20, pay = 0.1 },
	surrender = { name = "Surrender", text = "You give up the war. They win.", surrender = true },
}

-- the season: a week; its number counts from the game's first week
function GW.seasonOf(t: number?): any
	local now = t or os.time()
	local week = GW.SEASON_DAYS * 86400
	local id = math.floor(now / week) - 2900
	return { id = id, name = "Season " .. tostring(id), endsIn = week - (now % week) }
end

local Guilds: any = nil
local function guilds(): any
	if Guilds == nil then
		Guilds = require(script.Parent:WaitForChild("Guilds"))
	end
	return Guilds
end

-- the NPC guilds of the live city's Guild Quarter (their towers stand in the street)
GW.QUARTER = { "skyforge", "azure_tide", "ironvale", "silver_lynx", "morning_star", "crimson_kite" }
function GW.rivalsFor(_district: string?): { any }
	local out = {}
	local G = guilds()
	for _, id in GW.QUARTER do
		local g = G.byId[id]
		if g then
			table.insert(out, g)
		end
	end
	return out
end

-- a rival's strength, by its tier: the rank of its Hunters and its master
GW.STRENGTH = {
	top = { rank = 5, master = 6, masterStrength = 1.15, waveBonus = 1 },
	major = { rank = 4, master = 5, masterStrength = 1.1, waveBonus = 1 },
	mid = { rank = 3, master = 5, masterStrength = 1, waveBonus = 0 },
	small = { rank = 2, master = 4, masterStrength = 1, waveBonus = 0 },
}
-- the rank its Hunters come at: its own tier's, but never more than two over the strongest of
-- yours (a war is meant to be won) nor less than one under them (nor a pushover)
function GW.waveRank(tier: string?, yourRank: number): number
	local s = GW.STRENGTH[tier or "mid"] or GW.STRENGTH.mid
	return math.clamp(s.rank, math.max(1, yourRank - 1), math.min(6, yourRank + 2))
end
function GW.masterRank(tier: string?, yourRank: number): number
	local s = GW.STRENGTH[tier or "mid"] or GW.STRENGTH.mid
	return math.clamp(s.master, math.max(1, yourRank), math.min(6, yourRank + 2))
end

function GW.canDeclare(o: any): (boolean, string?)
	if not o.leader then
		return false, "Only the guild leader can declare a war."
	end
	if o.atWar then
		return false, "Your guild is already at war."
	end
	if o.rivalAtWar then
		return false, "That guild is already at war."
	end
	if (o.members or 0) < R.minMembers then
		return false, "Your guild needs a member."
	end
	if o.self then
		return false, "You can't declare war on your own guild."
	end
	local last = o.lastWar
	if last and o.now and o.now - last < R.cooldown then
		return false, string.format("Wait %d more seconds before another war on them.", math.ceil(R.cooldown - (o.now - last)))
	end
	return true, nil
end

-- a side: { kind = "player" | "npc", name, guild? (npc def), key (who it is), members = { key } }
function GW.new(o: any): any
	local war = {
		id = o.id or 1,
		a = o.a,
		b = o.b,
		state = if o.b and o.b.kind == "player" then "declared" else "live",
		declaredAt = o.now or 0,
		startedAt = if o.b and o.b.kind == "player" then nil else (o.now or 0),
		endsAt = if o.b and o.b.kind == "player" then nil else (o.now or 0) + R.length,
		score = { a = 0, b = 0 },
		points = {},
		wave = 0,
		nextWave = (o.now or 0) + 4,
		master = nil, -- "coming" | "out" | "down"
		kills = { a = 0, b = 0 },
		log = {},
	}
	for i = 1, R.points do
		war.points[i] = { owner = nil, progress = 0, by = nil, name = ({ "North Point", "Tower Steps", "South Point" })[i] or ("Point " .. i) }
	end
	return war
end

function GW.accept(war: any, now: number)
	if war.state == "declared" then
		war.state = "live"
		war.startedAt = now
		war.endsAt = now + R.length
		war.nextWave = now + 4
	end
end

local function other(side: string): string
	return if side == "a" then "b" else "a"
end
GW.other = other

local function event(list: { any }, war: any, e: any)
	table.insert(list, e)
	table.insert(war.log, e)
	if #war.log > 30 then
		table.remove(war.log, 1)
	end
end

-- a second (or dt) of the battle: who stands on each point. A point is taken by standing on it
-- with nobody of the other side there; taking a held point first undoes the holder's hold.
function GW.step(war: any, presence: { any }, dt: number): { any }
	local out = {}
	if war.state ~= "live" then
		return out
	end
	for i, p in war.points do
		local here = presence[i] or { a = 0, b = 0 }
		local na, nb = here.a or 0, here.b or 0
		local who = if na > 0 and nb == 0 then "a" elseif nb > 0 and na == 0 then "b" else nil
		if who then
			if p.owner == who then
				p.progress = 1
			else
				-- (more on it, quicker; never under the capture time for one)
				local rate = dt / R.captureTime * math.min(2, 1 + 0.25 * ((if who == "a" then na else nb) - 1))
				if p.by ~= who then
					p.progress = math.max(0, p.progress - rate * 2)
					if p.progress <= 0 then
						p.by = who
						if p.owner and p.owner ~= who then
							event(out, war, { kind = "lost", point = i, side = p.owner })
							p.owner = nil
						end
					end
				else
					p.progress = math.min(1, p.progress + rate)
					if p.progress >= 1 then
						p.owner = who
						event(out, war, { kind = "captured", point = i, side = who })
					end
				end
			end
		end
		if p.owner then
			war.score[p.owner] += R.holdScore * dt
		end
	end
	return out
end

function GW.score(war: any, side: string, n: number, why: string?): { any }
	local out = {}
	war.score[side] += n
	if why == "kill" then
		war.kills[side] += 1
	end
	event(out, war, { kind = why or "score", side = side, n = n })
	return out
end

-- is it over? (the master down, the target reached, the clock out)
function GW.ended(war: any, now: number): (string?, string?)
	if war.state ~= "live" then
		return nil, nil
	end
	if war.master == "down" then
		return "a", "master"
	end
	if war.score.a >= R.target then
		return "a", "target"
	end
	if war.score.b >= R.target then
		return "b", "target"
	end
	if war.endsAt and now >= war.endsAt then
		if math.abs(war.score.a - war.score.b) < 1 then
			return "draw", "time"
		end
		return if war.score.a > war.score.b then "a" else "b", "time"
	end
	return nil, nil
end

-- should its master come out now?
function GW.masterDue(war: any, now: number): boolean
	if war.master ~= nil or war.state ~= "live" or war.b.kind ~= "npc" then
		return false
	end
	local through = if war.startedAt and war.endsAt then (now - war.startedAt) / math.max(1, war.endsAt - war.startedAt) else 0
	return war.score.a >= R.target * R.masterAt or through >= R.masterAt
end

-- the next wave: how many, and of what
function GW.waveDue(war: any, now: number): number
	if war.state ~= "live" or now < war.nextWave then
		return 0
	end
	war.wave += 1
	war.nextWave = now + R.waveEvery
	return R.waveSize[math.min(war.wave, #R.waveSize)]
end

function GW.finish(war: any, winner: string?, why: string?): any
	war.state = "over"
	war.winner = winner
	war.why = why
	return war
end

-- a side asks for peace on these terms; against an NPC guild the rival agrees when it is losing
-- (or to a tribute or a surrender at any time); a player guild's leader agrees from the screen
function GW.peace(war: any, term: string, bySide: string): (boolean, string?)
	local T = GW.TERMS[term]
	if not T or war.state ~= "live" then
		return false, "There is no war to end."
	end
	if T.surrender then
		GW.finish(war, other(bySide), "surrender")
		return true, nil
	end
	if war.b.kind == "npc" and bySide == "a" and term == "truce" and war.score.a < war.score.b then
		return false, war.b.name .. " won't take a truce while it's winning. Offer tribute, or fight on."
	end
	war.peaceTerm = term
	war.peaceBy = bySide
	GW.finish(war, if term == "tribute" then other(bySide) else "draw", "peace")
	return true, nil
end

-- what one member of a side gets: { won, draw, season, money, rep, territory, gateRights,
-- gained, lost, line }
function GW.outcome(war: any, side: string, member: any?): any
	local won = war.winner == side
	local draw = war.winner == "draw"
	local mine = war.score[side] or 0
	local theirs = war.score[other(side)] or 0
	local rival = if side == "a" then war.b else war.a
	local tier = rival.guild and rival.guild.tier or "mid"
	local pay = ({ top = 40, major = 24, mid = 12, small = 6 })[tier] or 10
	local o: any = {
		won = won,
		draw = draw,
		rival = rival.name,
		season = math.floor(mine + (if won then 100 else 0)),
		money = if won then pay elseif draw then math.floor(pay / 4) else 0,
		rep = if won then 6 elseif draw then 1 else -3,
		territory = nil,
		gateRights = nil,
		gained = nil,
		lost = nil,
		kills = war.kills[side] or 0,
	}
	if war.why == "peace" and war.peaceTerm == "tribute" and war.peaceBy == side then
		o.money = -math.max(1, math.floor(pay * GW.TERMS.tribute.pay * 10))
		o.rep = -1
	end
	if won and rival.kind == "npc" and rival.guild then
		local g = rival.guild
		o.territory = g.home
		o.gateRights = g.home
		if (war.kills[side] or 0) >= 3 or war.why == "master" then
			o.gained = string.format("A Hunter of %s asks to join you", g.short or g.name)
		end
	elseif not won and not draw and war.why ~= "peace" then
		if mine < theirs * 0.5 then
			o.lost = "One of your guild's NPC Hunters walks out"
		end
	end
	o.line = if won then string.format("Your guild won the war against %s (%d to %d).", rival.name, math.floor(mine), math.floor(theirs))
		elseif draw then string.format("The war with %s ended even.", rival.name)
		else string.format("Your guild lost the war against %s (%d to %d).", rival.name, math.floor(mine), math.floor(theirs))
	local _ = member
	return o
end

-- onto a life: its war record (life.gw), its money, its standing, news in its story. Returns
-- the record.
function GW.applyOutcome(life: any, o: any, season: any?): any
	if type(life) ~= "table" then
		return nil
	end
	local s = season or GW.seasonOf()
	life.gw = life.gw or { wins = 0, losses = 0, draws = 0, seasons = {}, territory = {}, rights = {}, recruits = 0, wars = 0 }
	local gw = life.gw
	gw.wars = (gw.wars or 0) + 1
	if o.won then
		gw.wins = (gw.wins or 0) + 1
	elseif o.draw then
		gw.draws = (gw.draws or 0) + 1
	else
		gw.losses = (gw.losses or 0) + 1
	end
	gw.seasons = gw.seasons or {}
	local key = tostring(s.id)
	gw.seasons[key] = (gw.seasons[key] or 0) + math.max(0, o.season or 0)
	gw.season = s.id
	if o.territory then
		gw.territory = gw.territory or {}
		gw.territory[o.territory] = s.id
	end
	if o.gateRights then
		gw.rights = gw.rights or {}
		gw.rights[o.gateRights] = s.id
	end
	if o.gained then
		gw.recruits = (gw.recruits or 0) + 1
	end
	if o.lost then
		gw.recruits = math.max(0, (gw.recruits or 0) - 1)
	end
	if type(life.money) == "number" and o.money and o.money ~= 0 then
		life.money = math.max(0, life.money + o.money)
	end
	-- (the guild's standing: the life's guild favour, where it has one)
	if type(life.gd) == "table" and o.rep then
		life.gd.favour = (life.gd.favour or 0) + o.rep
	end
	life.log = life.log or {}
	table.insert(life.log, { age = life.age, text = o.line, kind = "guild_war" })
	return gw
end

-- Gate rights held this season in a district (the war's prize): first bid on its licences
function GW.hasRights(life: any, district: string?, t: number?): boolean
	local gw = type(life) == "table" and life.gw
	if not gw or not district or not gw.rights then
		return false
	end
	return gw.rights[district] == GW.seasonOf(t).id
end

function GW.news(kind: string, war: any): string
	local a, b = war.a and war.a.name or "A guild", war.b and war.b.name or "a guild"
	if kind == "declared" then
		return string.format("GUILD WAR: %s has declared war on %s.", a, b)
	elseif kind == "accepted" then
		return string.format("GUILD WAR: %s accepted. The battle is on.", b)
	elseif kind == "refused" then
		return string.format("%s turned down %s's war.", b, a)
	elseif kind == "master" then
		return string.format("%s's guild master has come out to fight.", b)
	elseif kind == "masterDown" then
		return string.format("%s's guild master is down!", b)
	elseif kind == "captured" then
		return "A point was taken."
	elseif kind == "over" then
		if war.winner == "draw" then
			return string.format("The war between %s and %s ended even.", a, b)
		end
		local w = if war.winner == "a" then a else b
		local l = if war.winner == "a" then b else a
		return string.format("GUILD WAR OVER: %s beat %s.", w, l)
	end
	return ""
end

function GW.view(war: any, side: string?, now: number): any
	local pts = {}
	for i, p in war.points do
		pts[i] = { name = p.name, owner = p.owner, progress = math.floor(p.progress * 100) / 100, by = p.by }
	end
	return {
		id = war.id,
		state = war.state,
		side = side,
		a = { name = war.a.name, kind = war.a.kind, score = math.floor(war.score.a) },
		b = { name = war.b.name, kind = war.b.kind, score = math.floor(war.score.b) },
		target = R.target,
		left = if war.endsAt then math.max(0, math.ceil(war.endsAt - now)) else nil,
		points = pts,
		wave = war.wave,
		master = war.master,
		winner = war.winner,
		why = war.why,
	}
end

return GW
