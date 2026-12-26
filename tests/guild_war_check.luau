--[[
	GUILD WARS (BitLeveling): declared, fought, scored, ended, with consequences.
		lune run tests/guild_war_check

	  1. the rules (Games/BitLeveling/GuildWars, pure): who may declare, points taken by
	     standing on them, score, the master's moment, the end, peace terms, the outcome on a
	     life (season score, money, standing, territory and Gate rights, a recruit), the news
	  2. live (server/HunterLive/GuildWars): a player guild declares on an NPC guild of the
	     Guild Quarter; the battle starts at its tower forecourt with three points it holds; its
	     Hunters come in waves with real moves and fight only the guild at war; a guild of one
	     gets NPC allies; points are taken; the master comes out and falls; the war ends won and
	     every member's life carries it
	  3. two player guilds: the other leader must accept; a refusal ends it; accepted, the
	     defending guild holds the points with NPC guards on them (real movesets, fighting the
	     attackers only); a guard down scores and is replaced; a surrender ends it
	  (and a recruit won in a war is a real NPC ally: on the roster, in your Gates)
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local LiveRig = require("./live_rig")

local env = LiveRig.boot({ players = 3 })
local check, roblox, Loader, S = env.check, env.roblox, env.Loader, env.S
local shared, server = env.shared, env.server
local V3 = roblox.Vector3
local GW = Loader.require(shared.Games.BitLeveling.GuildWars)

-- ── 1. rules ──
print("1. the rules")
do
	local ok1 = GW.canDeclare({ leader = false })
	local ok2, why2 = GW.canDeclare({ leader = true, atWar = true })
	local ok3, why3 = GW.canDeclare({ leader = true, members = 1, lastWar = 100, now = 200 })
	local ok4 = GW.canDeclare({ leader = true, members = 1, now = 200 })
	check(not ok1 and not ok2 and not ok3 and ok4, "only a leader declares, one war at a time, with a cooldown on the same rival", tostring(why2) .. " / " .. tostring(why3))
	local rivals = GW.rivalsFor()
	check(#rivals == 6, "the Guild Quarter's six NPC guilds can be declared on", #rivals)
	local G = Loader.require(shared.Games.BitLeveling.Guilds)
	local sky = G.byId.skyforge
	local war = GW.new({ id = 1, a = { kind = "player", name = "Jade", key = "jade" }, b = { kind = "npc", name = sky.name, key = sky.id, guild = sky }, now = 0 })
	check(war.state == "live" and #war.points == 3, "a war on an NPC guild starts at once, with three points")
	-- standing on a point takes it
	local t = 0
	for _ = 1, 30 do
		t += 0.25
		GW.step(war, { { a = 1, b = 0 }, { a = 0, b = 0 }, { a = 0, b = 0 } }, 0.25)
	end
	check(war.points[1].owner == "a", "standing on a point alone takes it")
	GW.step(war, { { a = 1, b = 1 }, {}, {} }, 5)
	check(war.points[1].owner == "a", "a contested point doesn't change hands")
	local s0 = war.score.a
	GW.step(war, { {}, {}, {} }, 10)
	check(war.score.a >= s0 + 9.9, "a point held scores every second")
	GW.score(war, "a", GW.RULES.kill, "kill")
	check(war.kills.a == 1, "a rival Hunter down scores")
	check(GW.masterDue(war, GW.RULES.length * 0.6) and not GW.masterDue(GW.new({ id = 2, a = war.a, b = war.b, now = 0 }), 1), "its master comes out once the war turns, not at the start")
	war.master = "down"
	local winner, why = GW.ended(war, 50)
	check(winner == "a" and why == "master", "the master down ends it, won")
	GW.finish(war, winner, why)
	local o = GW.outcome(war, "a")
	check(o.won and o.money > 0 and o.rep > 0 and o.territory == sky.home and o.gateRights == sky.home and o.season >= 100, "a win: money, standing, the season's score, territory and Gate rights in its district")
	local life = { money = 10, age = 20, gd = { favour = 0 }, log = {} }
	GW.applyOutcome(life, o)
	check(life.gw.wins == 1 and life.money > 10 and life.gd.favour > 0 and GW.hasRights(life, sky.home) and #life.log == 1, "onto a life: the record, the money, the standing, the rights, a line in its story")
	-- the recruit: a real Hunter with a name, a class and a rank, kept on the roster
	GW.score(war, "a", GW.RULES.kill, "kill")
	GW.score(war, "a", GW.RULES.kill, "kill")
	local oR = GW.outcome(war, "a")
	local rec = oR.recruit
	check(rec ~= nil and type(rec.name) == "string" and #rec.name > 3 and table.find({ "fighter", "tanker", "mage", "healer", "assassin", "ranger" }, rec.class) ~= nil and rec.rank >= 1 and rec.rank <= 6 and rec.from == sky.short, "a win with their master down: a Hunter of theirs asks to join, with a name, a class and a rank", rec and (rec.name .. ", " .. rec.letter .. "-rank " .. rec.class))
	check(string.find(oR.gained or "", rec and rec.name or "?", 1, true) ~= nil, "and the outcome names them", oR.gained)
	local same = GW.recruitFrom(war, "a")
	check(same.name == rec.name and same.class == rec.class and same.id == rec.id, "the same war gives the same Hunter")
	local lifeR = { money = 0, age = 20, log = {} }
	GW.applyOutcome(lifeR, oR)
	check(#GW.roster(lifeR) == 1 and GW.roster(lifeR)[1].name == rec.name and lifeR.gw.recruits == 1, "onto the life's roster")
	check(GW.addRecruit(lifeR, rec) == nil and #GW.roster(lifeR) == 1, "never the same Hunter twice")
	local raid = GW.raidAllies(lifeR, 2, { 160, 260, 420, 700, 1100, 2000 }, 4)
	check(#raid == 1 and raid[1].name == rec.name and raid[1].class == rec.class and raid[1].rank <= 3 and raid[1].hp == raid[1].maxHp and raid[1].hp > 0 and raid[1].key ~= nil and raid[1].rel == nil, "they come into a Gate as a party ally (never more than a rank over you)", raid[1] and raid[1].rank)
	check(#GW.raidAllies(lifeR, 2, nil, 0) == 0, "only when the party has room")
	for k = 1, 9 do
		local wk = GW.new({ id = 100 + k, a = war.a, b = war.b, now = k })
		GW.addRecruit(lifeR, GW.recruitFrom(wk, "a"))
	end
	local names, dup = {}, false
	for _, r in GW.roster(lifeR) do
		dup = dup or names[r.name] == true
		names[r.name] = true
	end
	check(#GW.roster(lifeR) == GW.RULES.rosterMax and not dup, "the roster holds six, no two of one name", #GW.roster(lifeR))
	check(#GW.raidAllies(lifeR, 6, nil, 4) == GW.RULES.raidRecruits, "two of them raid with you")
	-- a defending player guild's guards
	local plan = GW.guardPlan({ name = "Ember", rank = 5, foeRank = 2, roster = GW.roster(lifeR), points = 3 })
	local onPoint, tooStrong = {}, false
	for _, g in plan do
		onPoint[g.point] = true
		tooStrong = tooStrong or g.rank > 3
	end
	check(#plan == 3 + GW.RULES.guardExtra and onPoint[1] and onPoint[2] and onPoint[3] and not tooStrong and plan[1].recruit and plan[1].name == GW.roster(lifeR)[1].name, "a defending player guild: a guard on every point, its recruits among them, never more than a rank over the attackers", #plan)
	check(#GW.guardPlan({ name = "Ember", rank = 1, foeRank = 1, points = 3 }) == 3, "a guild with no recruits still has three guards")
	-- losing badly: a member walks
	local w2 = GW.new({ id = 3, a = war.a, b = war.b, now = 0 })
	w2.score.b = 200
	GW.finish(w2, "b", "time")
	local lost = GW.outcome(w2, "a")
	check(not lost.won and lost.lost ~= nil and lost.rep < 0, "a heavy loss costs standing, and an NPC Hunter of yours walks")
	local before = #GW.roster(lifeR)
	GW.applyOutcome(lifeR, lost)
	check(#GW.roster(lifeR) == before - 1 and lost.lostName ~= nil, "the newest recruit is the one who goes", lost.lostName)
	-- peace
	local w3 = GW.new({ id = 4, a = war.a, b = war.b, now = 0 })
	w3.score.b = 50
	local okT, whyT = GW.peace(w3, "truce", "a")
	check(not okT and whyT ~= nil, "an NPC guild won't take a truce while it's winning", whyT)
	local okP = GW.peace(w3, "tribute", "a")
	local paid = GW.outcome(w3, "a")
	check(okP and w3.state == "over" and paid.money < 0, "tribute ends it, and it costs you")
	local w4 = GW.new({ id = 5, a = war.a, b = { kind = "player", name = "Ember", key = "ember" }, now = 0 })
	check(w4.state == "declared", "a war on a player guild waits for its leader to accept")
	check(string.find(GW.news("declared", w4), "declared war", 1, true) ~= nil and string.find(GW.news("over", war), "beat", 1, true) ~= nil, "the city's news says so")
end

-- ── 2. live: against an NPC guild ──
print("2. live: a player guild against an NPC guild")
local okLive, errLive = env.install()
check(okLive, "the live server installs", errLive)
if not okLive then
	process.exit(1)
end
env.flush()
local Npcs = Loader.require(server.HunterLive.Npcs)
local HW = env.Engine.HunterWorld
local function licensed(seed0: number): any
	for seed = seed0, seed0 + 80 do
		local l = env.newLife(seed)
		local n = 0
		while l.alive and not l.flags.licensed and n < 400 do
			n += 1
			if l.pending then
				local ch = l.pending.choices and l.pending.choices[1]
				if not pcall(function()
					env.sim:choose(l, (ch and ch.id) or 1)
				end) then
					l.pending = nil
				end
			else
				-- (a dream's fight, a run: a card can start one, and no year passes until it is over)
				l.battle, l.battleWith, l.run = nil, nil, nil
				env.sim:ageUp(l)
			end
		end
		l.pending, l.battle, l.battleWith, l.run = nil, nil, nil, nil
		if l.alive and l.flags.licensed and HW.playerRank(env.sim, l) >= 1 then
			return l
		end
	end
	return nil
end
local P = env.players
local Logo = Loader.require(shared.Hunter.GuildLogo)
for i = 1, 3 do
	local life = licensed(i * 100)
	if life then
		env.setLife(i, life)
	end
	S.handlers.hwWalk(P[i], env.sessions[i], { on = true })
	env.advance(0.5)
end
local function guild(i: number, op: string, a: any?)
	env.advance(0.5)
	local payload = a or {}
	payload.op = op
	return S.handlers.hwGuildHome(P[i], env.sessions[i], payload)
end
local made = guild(1, "create", { name = "Amber Falcons", logo = Logo.default(1) })
check(made and made.ok and made.leader, "player 1 makes a guild (the owner's player guilds)", made and made.error)
local st0 = S.handlers.gwState(P[1], env.sessions[1])
check(st0.ok and st0.leader and #st0.rivals == 6 and st0.season and st0.season.name, "the war screen: your guild, its rivals, the season")
local notLeader = S.handlers.gwDeclare(P[2], env.sessions[2], { rival = "skyforge" })
check(not notLeader.ok, "someone without a guild can't declare", notLeader.error)
local dec = S.handlers.gwDeclare(P[1], env.sessions[1], { rival = "morning_star" })
check(dec.ok and dec.war and dec.war.state == "live", "the leader declares on Morning Star: the battle is on", dec.error)
local GuildWars = Loader.require(server.HunterLive.GuildWars)
local war = GuildWars.wars[#GuildWars.wars]
check(war and war.field ~= nil and war.folder ~= nil, "the field is its tower forecourt, with its three points", war and war.fieldName)
if not war then
	process.exit(1)
end
local held = 0
for _, p in war.points do
	if p.owner == "b" then
		held += 1
	end
end
check(held == 3, "the NPC guild holds all three at the start")
check(#war.friends == 3, "a guild of one gets three NPC allies", #war.friends)
local again = S.handlers.gwDeclare(P[1], env.sessions[1], { rival = "skyforge" })
check(not again.ok, "one war at a time", again.error)
-- go there
local go = S.handlers.gwGo(P[1], env.sessions[1])
check(go.ok, "the leader goes to the battle", go.error)
-- (on open ground: every guild's tower stands on one side of its own forecourt, and both the Hunters
-- who came to fight it and their allies were once put down inside its walls)
do
	local Map = Loader.require(server.HunterLive.Map)
	local inside = {}
	for i = 1, 8 do
		if i > 1 then
			S.handlers.gwGo(P[1], env.sessions[1])
		end
		local at = P[1].Character.PrimaryPart.Position
		if not Map.openAt(at, 1.5) or (at - war.field).Magnitude > 60 then
			table.insert(inside, tostring(at))
		end
	end
	for _, r in war.friends do
		if not Map.openAt(r.model.PrimaryPart.Position, 0.5) then
			table.insert(inside, r.model.Name)
		end
	end
	check(#inside == 0, "you and your allies stand on open ground there, never in a wall", table.concat(inside, " | "))
end
-- the first wave
env.advance(5)
check(#war.foes >= 2, string.format("the rival's first wave comes (%d Hunters)", #war.foes))
local foe = war.foes[1]
if foe then
	check(foe.npcHunter and #(foe.def.sp or {}) >= 2, "its Hunters fight with their real moves")
	check(foe.only("player", P[1]) and not foe.only("player", P[3]), "they fight only the guild at war, nobody else in the street")
	local life3 = env.lives[3]
	check(foe.hurtBy(env.lives[1]) and not foe.hurtBy(life3), "and only the guild at war can hurt them")
end
-- they are its own people: the ones on its page, dressed and named, its crest over them
local People = Loader.require(shared.Games.BitLeveling.GuildPeople)
local star = People.byId.morning_star
local byName = {}
for _, m in People.members(star) do
	byName[m.name] = m
end
local function strangers(list: { any }, from: any): { string }
	local bad = {}
	for _, m in list do
		local model = m.model
		local who = from[model.Name]
		if not who or model:GetAttribute("GuildPerson") ~= model.Name or model:GetAttribute("GuildLogo") == nil or model:GetAttribute("Class") ~= who.class then
			table.insert(bad, model.Name)
		end
	end
	return bad
end
check(#strangers(war.foes, byName) == 0, "each of them is one of the guild's own named people, of their own class, with its crest", table.concat(strangers(war.foes, byName), ", "))
local twice, met = 0, {}
for _, m in war.foes do
	twice += if met[m.model.Name] then 1 else 0
	met[m.model.Name] = true
end
check(twice == 0 and not met[star.master.name], "nobody twice at once, and its master isn't among them yet", twice)
do
	local all = {}
	for _, def in People.byId do
		for _, m in People.members(def) do
			all[m.name] = m
		end
	end
	local bad = strangers(war.friends, all)
	local from = war.friends[1] and war.friends[1].model:GetAttribute("Guild")
	check(#bad == 0 and war.helper ~= nil and from ~= star.id and People.turf(People.byId[from]) ~= nil, "who comes to help you is of another guild of this city", (war.helper or "nobody") .. " " .. table.concat(bad, ", "))
	-- (who: your own, else one that can't stand your rival, else one from the city; never the rival)
	local Folk = Loader.require(server.HunterLive.GuildFolk)
	local function helper(rival: string, own: string?): string
		local def = Folk.helpers("Amber Falcons", People.byId[rival], own, 3, 3)
		return def and def.id or "nobody"
	end
	check(helper("ironvale") == "skyforge" and helper("ironvale", "silver_lynx") == "silver_lynx" and helper("ironvale", "ironvale") == "skyforge", "your own guild if you are in one, else your rival's rival", helper("ironvale") .. " " .. helper("ironvale", "silver_lynx") .. " " .. helper("ironvale", "ironvale"))
	-- (carried off the field: back after a rest, and nobody new is made up)
	local book, seen, most = {}, {}, 0
	for t = 0, 300, 10 do
		local came = Folk.wave(book, star, 4, t)
		most = math.max(most, #came)
		for _, who in came do
			seen[who.name] = byName[who.name] ~= nil
			Folk.down(book, who, t)
		end
	end
	local n, odd = 0, 0
	for _, ok in seen do
		n += 1
		odd += if ok then 0 else 1
	end
	check(n == #People.members(star) - 1 and odd == 0 and most == 4 and not seen[star.master.name], "a whole war: everybody of the guild comes out, some of them again after a rest, the master never in a wave", n)
end
local pushed = 0
for _, e in env.pushed do
	if e.player == P[1] and type(e.payload) == "table" and e.payload.guildWar then
		pushed += 1
	end
end
check(pushed >= 1, "the HUD hears the war's score and points")
-- take a point: stand on it
local function standOn(i: number, k: number, w: any?)
	local ch = P[i].Character
	pcall(function()
		local h = ch:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = h.MaxHealth -- (kept standing: this checks the points, not the fight)
		end
		ch:PivotTo(roblox.CFrame.new((w or war).points[k].at + V3.new(0, 3, 0)))
	end)
end
-- (the defenders cleared off it first)
for _, m in war.foes do
	pcall(function()
		m.hum.Health = 0
	end)
end
env.advance(2)
local killsBefore = war.kills.a
check(killsBefore >= 1, "a rival Hunter down scores for you", killsBefore)
for _ = 1, 50 do
	standOn(1, 1)
	for _, m in war.foes do
		pcall(function()
			m.hum.Health = 0
		end)
	end
	env.tick(0.25)
end
check(war.points[1].owner == "a", "standing on a point takes it from them", war.points[1].owner)
-- the master
war.score.a = GW.RULES.target * 0.7
env.advance(2)
local masterM = nil
for _, m in war.foes do
	if m.warMaster then
		masterM = m
	end
end
check(war.master == "out" and masterM ~= nil and masterM.boss and masterM.model:GetAttribute("Boss") == true, "its guild master comes out as a boss", masterM and masterM.name)
check(masterM and masterM.model.Name == star.master.name and masterM.model:GetAttribute("GuildLogo") ~= nil, "the master on its page, in person", masterM and masterM.model.Name)
if masterM then
	check(masterM.hum.MaxHealth >= 3 * (war.foes[1] and war.foes[1] ~= masterM and war.foes[1].hum.MaxHealth or 0), "much tougher than its Hunters")
	masterM.hum.Health = 0
end
env.advance(3)
check(war.state == "over" and war.winner == "a" and war.why == "master", "its master falls: the war is won", tostring(war.winner) .. " " .. tostring(war.why))
local life1 = env.lives[1]
check(life1.gw and life1.gw.wins == 1 and life1.gw.territory and life1.gw.rights, "the leader's life carries it: a win, territory, Gate rights")
do
	local Gd = Loader.require(shared.Games.BitLeveling.Guilds)
	local district = life1.gw and life1.gw.rights and next(life1.gw.rights)
	local okA, acc = pcall(Gd.access, env.sim, life1, { id = 990001, owner = "morning_star", ownerName = "the Morning Star Guild", district = district, readRank = 1, rank = 1 })
	check(okA and acc.ok and acc.label == "War rights", "the Gate rights are real: its licensed Gates in that district are open to you this season", okA and acc.how or acc)
end
-- the recruit won in the war is a real NPC ally: on the roster, on the war screen, in your Gates
do
	local roster = GW.roster(life1)
	check(#roster == 1 and type(roster[1].name) == "string", "a Hunter of theirs joined your guild", roster[1] and roster[1].name)
	local st = S.handlers.gwState(P[1], env.sessions[1])
	check(st.roster and #st.roster == 1 and st.roster[1].name == (roster[1] and roster[1].name), "the war screen lists them")
	local Dg = S.HunterLive and S.HunterLive.dungeons
	check(Dg and Dg.bringRecruits and Dg.bringAllies, "the Dungeon brings a guild's recruits into its Gates")
	if Dg and Dg.bringRecruits and roster[1] then
		local saved = life1.battle
		life1.battle = { allies = {} }
		local at = roblox.CFrame.new(war.field + V3.new(60, 3, 60))
		local inst = { raid = true, hostLife = life1, id = 99001, layout = { entry = at } }
		check(Dg.bringRecruits({ raid = true, hostLife = life1, id = 99000 }, { allies = {} }) == 0, "nobody comes along until you ask them")
		local People = Loader.require(shared.Games.BitLeveling.GuildPeople)
		life1.gd = life1.gd or {}
		People.setBring(life1, HW.playerRank(env.sim, life1), { "won:" .. tostring(roster[1].id) })
		local n = Dg.bringRecruits(inst, life1.battle)
		check(n == 1 and life1.battle.allies[1].name == roster[1].name, "asked along on the Gate's card: the recruit is in the party", n)
		check(Dg.bringRecruits(inst, life1.battle) == 0, "once")
		Dg.bringAllies(inst)
		local r = inst.allies and inst.allies[1]
		check(r ~= nil and r.fighter and r.model and r.model.Name == roster[1].name and r.model:GetAttribute("Class") == roster[1].class and r.hum.MaxHealth > 100 and r.hostLife == life1, "and stands in the Gate as a Hunter of their class, on your side", r and r.model and r.model.Name)
		check(Dg.bringRecruits({ raid = true, hostLife = life1, id = 99002, story = true }, { allies = {} }) == 0, "never in a story's Gate")
		for _, rr in inst.allies or {} do
			pcall(Npcs.removeResponder, rr)
		end
		life1.battle = saved
	end
end
-- the title for a war won, on the player's record
do
	local Prog = S.HunterLive and S.HunterLive.progress
	local st = Prog and Prog.stateOf and Prog.stateOf(env.sessions[1])
	check(st ~= nil and (st.stats.warWins or 0) == 1 and st.titles.war_win_1 ~= nil, "and the leader's record holds the title War Banner", st and st.stats.warWins)
end
local over = nil
for _, e in env.pushed do
	if e.player == P[1] and type(e.payload) == "table" and e.payload.over then
		over = e.payload.over
	end
end
check(over and over.won and type(over.line) == "string", "the screen is told the outcome", over and over.line)
check(#war.foes == 0 and #war.friends == 0 and war.folder == nil, "the field clears")
local cool = S.handlers.gwDeclare(P[1], env.sessions[1], { rival = "morning_star" })
check(not cool.ok, "and the same rival can't be declared on again right away", cool.error)

-- ── 3. two player guilds ──
print("3. two player guilds")
local made2 = guild(2, "create", { name = "Winter Bells", logo = Logo.default(2) })
check(made2 and made2.ok, "player 2 makes a guild", made2 and made2.error)
local dec2 = S.handlers.gwDeclare(P[1], env.sessions[1], { guild = 2 })
check(dec2.ok and dec2.war.state == "declared", "player 1 declares on player 2's guild: it waits for an answer", dec2.error)
local offered = false
for _, e in env.pushed do
	if e.player == P[2] and type(e.payload) == "table" and e.payload.guildWarOffer then
		offered = true
	end
end
check(offered, "player 2's leader is asked")
local refused = S.handlers.gwRespond(P[2], env.sessions[2], { accept = false })
local w2 = GuildWars.wars[#GuildWars.wars]
check(refused.ok and w2.state == "over" and w2.why == "refused", "a refusal ends it, nothing happens")
env.advance(1)
-- (the cooldown is per pair: a refused war counts as none)
local dec3 = S.handlers.gwDeclare(P[1], env.sessions[1], { guild = 2 })
check(dec3.ok, "declared again", dec3.error)
local acc = S.handlers.gwRespond(P[2], env.sessions[2], { accept = true })
local w3 = GuildWars.wars[#GuildWars.wars]
check(acc.ok and w3.state == "live", "accepted: the battle is on", acc.error)
-- the defending guild's NPC members guard its points
do
	local held3, onPoint = 0, {}
	for _, p in w3.points do
		if p.owner == "b" then
			held3 += 1
		end
	end
	for _, m in w3.foes do
		for k, p in w3.points do
			if m.warGuard and (m.home - p.at).Magnitude < 1 then
				onPoint[k] = true
			end
		end
	end
	check(held3 == 3, "the defending guild holds all three points at the start", held3)
	check(#w3.foes >= 3 and onPoint[1] and onPoint[2] and onPoint[3], "with an NPC guard on each (its guild's Hunters)", #w3.foes)
	local g1 = w3.foes[1]
	check(g1 and g1.only("player", P[1]) and not g1.only("player", P[2]) and not g1.only("player", P[3]), "the guards fight the attackers only, never their own guild or a passer-by")
	check(g1 and g1.hurtBy(env.lives[1]) and not g1.hurtBy(env.lives[2]) and not g1.hurtBy(env.lives[3]), "and only the attackers' blows count on them")
	check(g1 and g1.npcHunter and type(g1.hunter) == "table" and type(g1.hunter.moves) == "table" and next(g1.hunter.moves) ~= nil and #g1.def.sp > 0, "each with a real moveset", g1 and g1.hunter and g1.hunter.class)
	check(#w3.friends == 3, "a guild of one attacking gets its three NPC allies here too", #w3.friends)
	-- (sent home for the rest: this checks the guards and the points, not who wins the fight)
	for _, r in table.clone(w3.friends) do
		pcall(Npcs.removeResponder, r)
	end
	env.tick(0.25)
	-- a point with its guard on it can't be walked onto and taken
	for _ = 1, 30 do
		standOn(1, 1, w3)
		env.tick(0.25)
	end
	check(w3.points[1].owner == "b", "a guarded point isn't taken by standing on it", w3.points[1].owner)
	-- the guard down: the attackers score, the point can be taken, and a replacement comes
	local k0 = w3.kills.a
	for _, m in w3.foes do
		if m.warGuard and (m.home - w3.points[1].at).Magnitude < 1 then
			m.hum.Health = 0
		end
	end
	env.advance(2)
	check(w3.kills.a == k0 + 1, "a guard down scores for the attackers", w3.kills.a)
	-- (a guard of another point comes over to help: it holds this one until it is put down too)
	local helpers, before = {}, w3.points[1].owner
	for _, m in w3.foes do
		local mr = m.model and m.model.PrimaryPart
		if m.warGuard and mr and m.hum.Health > 0 and (m.home - w3.points[1].at).Magnitude >= 1 and (mr.Position - w3.points[1].at).Magnitude < 20 then
			table.insert(helpers, m)
		end
	end
	if #helpers > 0 then
		for _ = 1, 8 do
			standOn(1, 1, w3)
			env.tick(0.25)
		end
		check(w3.points[1].owner == before, "a guard come over from another point keeps it from being taken", w3.points[1].owner)
	end
	for _, m in helpers do
		m.hum.Health = 0
	end
	for _ = 1, 50 do
		standOn(1, 1, w3)
		env.tick(0.25)
	end
	check(w3.points[1].owner == "a", "with every guard on it down, the point can be taken", w3.points[1].owner)
	local n0 = #w3.guards
	env.advance(GW.RULES.guardBack + 2)
	check(#w3.guards == n0 + 1 and (w3.guardsSent or 0) == 1, "a replacement walks in after a while", #w3.guards)
end
local h1 = P[1].Character and P[1].Character:FindFirstChildOfClass("Humanoid")
local h2 = P[2].Character and P[2].Character:FindFirstChildOfClass("Humanoid")
local hp1, hp2 = h1 and h1.Health, h2 and h2.Health
-- (whoever of this war hurts them: a wolf out of a Gate that broke down the road is nobody's guard)
local ours, wrong = {}, {}
for i = 1, 40 do
	standOn(2, 3, w3)
	env.tick(0.25)
	for _, m in w3.foes do
		if m.model then
			ours[m.model.Name] = true
		end
	end
	local hit = S.HunterLive.lastHurt[P[2]]
	if hit and hit.t ~= wrong.t and h2 and h2.Health < (hp2 or 0) then
		wrong.t = hit.t
		if hit.name == nil or ours[hit.name] then
			table.insert(wrong, tostring(hit.name))
		end
	end
end
check(w3.points[3].owner == "b", "the defenders' side takes a point too")
check(h2 and h2.Health > 0 and #wrong == 0, "the defenders aren't hurt by their own guards or by the attackers", string.format("%s Health before, %s after, by %s", tostring(hp2), tostring(h2 and h2.Health), tostring((S.HunterLive.lastHurt[P[2]] or {}).name)))
local _ = hp1
local sur = S.handlers.gwPeace(P[1], env.sessions[1], { term = "surrender" })
check(sur.ok and w3.state == "over" and w3.winner == "b", "player 1 surrenders: player 2's guild wins", sur.error)
check(#w3.foes == 0 and w3.guards == nil and #w3.friends == 0, "the guards leave the field")
check(env.lives[2].gw and env.lives[2].gw.wins == 1 and env.lives[1].gw.losses == 1, "both lives carry it")

-- ── 4. a Hunter-killer, fought in the street ──
print("4. a Hunter-killer, fought for real")
do
	local Killers = Loader.require(server.HunterLive.Killers)
	local Pvp = env.Engine.Pvp
	local sim = env.sim
	local function cardWithKiller(): (any, number?)
		for _, ev in sim.pack.events or {} do
			for i, ch in ev.choices or {} do
				if ch.spar and ch.spar.live then
					return ev, i
				end
			end
		end
		for id, ev in sim.eventsById do
			for i, ch in ev.choices or {} do
				if ch.spar and ch.spar.live then
					return ev, i
				end
			end
		end
		return nil, nil
	end
	local ev, ci = cardWithKiller()
	check(ev ~= nil, "a Hunter-killer's card fights for real (spar.live)", ev and ev.id)
	local player, session = P[3], env.sessions[3]
	local life = env.lives[3]
	local function begin(): any
		life.duel = { npc = true, state = Pvp.startNpc(sim, life, ev.choices[ci].spar, { eventId = ev.id, choice = ci }) }
		return Killers.start(player, session, life)
	end
	if ev then
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = h.MaxHealth
		end
		local live = begin()
		local k = Killers.active[player]
		check(live ~= nil and k and k.m and life.duel and life.duel.live, "walking the city, the killer appears in front of you", live and live.name)
		if k then
			local m = k.m
			local prank = HW.playerRank(sim, life)
			check(m.rank == math.min(6, prank + 1) and m.only("player", player) and not m.only("player", P[1]), string.format("a rank above you (%d against your %d), after you alone", m.rank, prank))
			local Monsters = Loader.require(shared.Hunter.Monsters)
			check(m.hum.MaxHealth > (Monsters.RANK_HP[m.rank] or 0) * 4, string.format("much tougher than a monster of its rank (%d Health)", m.hum.MaxHealth))
			local refused = S.handlers.duelAct and S.handlers.duelAct(player, session, { action = "attack" })
			check(refused == nil or refused.ok == false, "the screen in turns won't fight it for you")
			m.hum.Health = 0
			env.advance(2)
			check(life.duel == nil and Killers.active[player] == nil, "it falls: the card's win lands, the fight is over")
		end
		-- lost: a blow that would kill you leaves you on 1 Health, and the card's lose lands
		local alive0 = life.alive
		begin()
		local k2 = Killers.active[player]
		if k2 and h then
			local saved = k2.m.onLethal(k2.m, player, h)
			check(saved and h.Health == 1 and life.duel == nil and life.alive == alive0, "a lethal blow from it leaves you on 1 Health: lost, its mercy card next (no death in the street)")
		end
		-- ran away
		begin()
		local k3 = Killers.active[player]
		if k3 then
			player.Character:PivotTo(roblox.CFrame.new(k3.m.model.PrimaryPart.Position + V3.new(400, 3, 0)))
			env.advance(1)
			check(Killers.active[player] == nil and life.duel == nil, "running off counts as a loss")
		end
	end
end

print("5. a guild's own Gate breaks")
do
	local H = S.HunterLive
	local Weapons = Loader.require(shared.Hunter.Weapons)
	local GuildPeople = Loader.require(shared.Games.BitLeveling.GuildPeople)
	local folk = {}
	local def = GuildPeople.byId.skyforge
	for _, m in GuildPeople.members(def) do
		folk[m.name] = m
	end
	local opened, inc
	for _ = 1, 12 do -- (one that somebody saw: nobody guards a Gate nobody has read)
		opened = H.admin.open({ rank = 3, breaks = true }, nil, "a test")
		inc = H.incidents[#H.incidents]
		if opened.ok and not inc.unseen and inc.at.assoc and inc.at.assoc <= 19 then
			break
		end
	end
	check(opened.ok and inc ~= nil, "a C-rank Gate that is going to break", opened.error)
	local function here(test: (any) -> boolean): { any }
		local out = {}
		for _, r in inc.responders do
			if r.model and r.model.Parent and test(r) then
				table.insert(out, r)
			end
		end
		return out
	end
	-- (the live city's Gates keep their own second, which this rig doesn't beat: H.gates.step)
	local function wait(seconds: number)
		for _ = 1, seconds do
			env.advance(1)
			H.gates.step()
		end
	end
	wait(1) -- (its first second gives it an owner: Skyforge, for this)
	inc.owner, inc.ownerName, inc.ownerShort, inc.guild = def.id, def.name, def.short, def.name
	inc.readRank = 3
	wait(19)
	local guards = here(function(r)
		return r.guard == true
	end)
	check(#guards == 2 and folk[guards[1].model.Name] ~= nil and folk[guards[2].model.Name] ~= nil and guards[1].model.Name ~= guards[2].model.Name, "Skyforge holds it: two of its own people stand at the door", #guards)
	for _ = 1, 20 do
		if inc.broken then
			break
		end
		wait(1)
	end
	wait(2)
	check(inc.broken == true, "it breaks")
	local up = 0
	for _, r in guards do
		up += if r.fighter and not r.planted and r.model.PrimaryPart and not r.model.PrimaryPart.Anchored and r.rank == inc.rank then 1 else 0
	end
	check(up == 2, "the two of them fight at once, before anybody is sent", up)
	wait(30)
	local own, other, names, dup, wrong = 0, 0, {}, 0, {}
	for _, r in here(function(r)
		return r.fighter == true
	end) do
		local n = r.model.Name
		if folk[n] and r.model:GetAttribute("Guild") == def.id then
			own += 1
			dup += if names[n] then 1 else 0
			names[n] = true
			if r.model:GetAttribute("Class") ~= folk[n].class then
				table.insert(wrong, n)
			end
		else
			other += 1
		end
	end
	check(inc.relief == true and own >= 4 and dup == 0, string.format("its own people come to help (%d of the guild, %d of the Association), each of them once", own, other), dup)
	check(#wrong == 0, "every one of them in their own class", table.concat(wrong, ", "))
	-- the weapon: the one they are known with, the same each time
	local Folk = Loader.require(server.HunterLive.GuildFolk)
	local bad = {}
	for _, g in GuildPeople.byId do
		for _, m in GuildPeople.members(g) do
			local a, b = Folk.who(g, m).look, Folk.who(g, m).look
			local base = a and a.weapon and (if type(a.weapon) == "table" then a.weapon.base else a.weapon)
			local cls = base and Weapons.classOf(base)
			if not a or cls ~= m.class or tostring(a.weapon) ~= tostring(b.weapon) then
				table.insert(bad, m.name .. " (" .. tostring(m.class) .. ": " .. tostring(base) .. ")")
			end
		end
	end
	check(#bad == 0, "everybody of every guild has a weapon of their own class, the same one every time", table.concat(bad, ", "))
	-- a squad with a guild's name on it is that guild's people
	local squad = H.npcHunters.squad(4, 3, inc.pos + V3.new(0, 2, 40), { tag = "SKYFORGE strike team", name = "SKYFORGE strike team" })
	local known = 0
	for _, r in squad do
		known += if folk[r.model.Name] and r.model:GetAttribute("GuildLogo") then 1 else 0
	end
	check(#squad == 3 and known == 3, "\"SKYFORGE strike team\" in the city's big fights: three of its own named people", known)
end

print("6. in a guild of the world: its wars are yours too")
do
	local C = GuildWars.challenge
	-- (nobody at war; player 3 is in Ironvale and in no player's guild, player 2 in nothing)
	for _, w in GuildWars.wars do
		if w.state ~= "over" then
			GuildWars.endWar(w, "draw", "time")
		end
	end
	C.open, C.nextAt = nil, nil
	local Guilds = Loader.require(shared.Games.BitLeveling.Guilds)
	for i = 1, 3 do
		pcall(function()
			guild(i, "leave")
			guild(i, "disband")
		end)
		Guilds.state(env.lives[i]).guild = nil
	end
	local life = env.lives[3]
	check(life.age < 17 and (function()
		C.step(env.now())
		return C.nextAt == nil
	end)(), "nobody challenges a child's guild")
	life.age = 24
	life.career = { id = "guild_hunter", rank = 2, years = 2, rankYears = 1 }
	local gd = Guilds.state(life)
	gd.guild, gd.favour = "ironvale", 10
	life.gw.vs = { silver_lynx = { w = 1, l = 0, d = 0, last = "w", a = 300, b = 120 } }
	local st = S.handlers.gwState(P[3], env.sessions[3])
	check(st.ok and st.house == "Ironvale" and not st.leader and st.challenge == nil, "the war screen is your guild's, and its master decides its wars", st.error or st.house)
	check(not S.handlers.gwDeclare(P[3], env.sessions[3], { rival = "skyforge" }).ok, "a member can't declare one")
	local lynx = nil
	for _, r in st.rivals do
		lynx = if r.id == "silver_lynx" then r else lynx
	end
	check(lynx and lynx.past and lynx.past.w == 1 and lynx.money > 0 and lynx.rank >= 1 and lynx.masterRank >= lynx.rank, "each rival: what it would send, what a win gives, how it went before")
	-- a challenge: not at once, and only a line in ALERTS
	local before, alerts0 = #env.pushed, #gd.alerts
	local now = env.now()
	C.step(now)
	check(C.open == nil and C.nextAt ~= nil, "nobody picks a fight in your first minutes")
	C.step(now + 301)
	local c = C.open
	check(c ~= nil and c.key == "ironvale" and #gd.alerts == alerts0 + 1 and gd.alerts[1].kind == "challenge", "then a rival of the Guild Quarter does", c and c.from.id)
	local loud = 0
	for k = before + 1, #env.pushed do
		local e = env.pushed[k].payload
		if type(e) == "table" and (e.toast or (e.gateAlert and not e.gateAlert.quiet) or e.guildWarOffer) then
			loud += 1
		end
	end
	check(loud == 0, "in Alerts and the News only: nothing on the screen", loud)
	C.step(now + 302)
	C.step(now + 550)
	check(C.open == c and #gd.alerts == alerts0 + 1, "one at a time")
	-- no answer: closed, and none for a while
	C.step(now + 301 + 601)
	check(C.open == nil and gd.alerts[1].expired and gd.alerts[1].action == "none" and string.find(gd.alerts[1].text, "Answer within", 1, true) == nil, "no answer in ten minutes: it is closed, and says so")
	local late = S.handlers.gdAct(P[3], env.sessions[3], { id = gd.alerts[1].id })
	check(not late.ok and #GuildWars.wars == 0 or GuildWars.warOf("ironvale") == nil, "too late: no war from an old line")
	C.step(now + 301 + 700)
	check(C.open == nil, "and nobody asks again for a while")
	-- the next one: no, then yes
	C.step(now + 301 + 602 + 1201)
	c = C.open
	check(c ~= nil, "the next comes later")
	local no = S.handlers.gdAct(P[3], env.sessions[3], { id = gd.alerts[1].id, no = true })
	check(no.ok and C.open == nil and GuildWars.warOf("ironvale") == nil and gd.alerts[1].done, "NO: that is the end of it", no.error)
	C.nextAt = 0
	C.step(env.now())
	c = C.open
	check(st.challenge == nil and S.handlers.gwState(P[3], env.sessions[3]).challenge ~= nil, "it is on the war screen too")
	local yes = S.handlers.gdAct(P[3], env.sessions[3], { id = gd.alerts[1].id })
	local w = GuildWars.warOf("ironvale")
	check(yes.ok and w ~= nil and w.a.key == "ironvale" and w.b.key == c.from.id and w.state == "live", "FIGHT THEM: Ironvale is at war", yes.error)
	if w then
		check((P[3].Character.PrimaryPart.Position - w.field).Magnitude < 60, "and you are there")
		local own = {}
		for _, m in People.members(People.byId.ironvale) do
			own[m.name] = m
		end
		check(#w.friends == 3 and #strangers(w.friends, own) == 0, "your guild's own people fight beside you", #w.friends .. " " .. table.concat(strangers(w.friends, own), ", "))
		env.advance(5)
		local foe2 = w.foes[1]
		check(foe2 and foe2.only("player", P[3]) and not foe2.only("player", P[2]) and foe2.hurtBy(life) and not foe2.hurtBy(env.lives[2]), "against you and yours, and nobody else in the street")
		local peace = S.handlers.gwPeace(P[3], env.sessions[3], { term = "surrender" })
		check(not peace.ok, "a member can't give the war up for the guild")
		-- won: on your record, against them; your guild likes you more
		local fav = gd.favour
		w.score.a = GuildWars.GW.RULES.target
		env.advance(1)
		local past = GuildWars.GW.against(life, w.b.key)
		check(w.state == "over" and past and past.last == "w" and gd.favour == fav + 6, "won: kept as your result against them, and favour in your guild", past and past.last)
		check(GuildWars.warOf("ironvale") == nil and w.folder == nil, "and the field is clear again")
	end
	-- a player's guild attacks the guild you are in: you stand on its points
	guild(1, "create", { name = "Amber Falcons", logo = Logo.default(1) })
	local at = S.handlers.gwDeclare(P[1], env.sessions[1], { rival = "ironvale" })
	local w2 = GuildWars.warOf("ironvale")
	check(at.ok and w2 ~= nil and GuildWars.sideOf(w2, P[3]) == "b" and GuildWars.sideOf(w2, P[1]) == "a", "a player guild attacks your guild: you are on its side", at.error)
	if w2 then
		local gone = S.handlers.gwGo(P[3], env.sessions[3])
		local Map = Loader.require(server.HunterLive.Map)
		check(gone.ok and Map.openAt(P[3].Character.PrimaryPart.Position, 1), "and you can go and stand with them, on open ground", gone.error)
		env.advance(5)
		local f = w2.foes[1]
		check(f and not f.only("player", P[3]) and not f.hurtBy(life) and f.hurtBy(env.lives[1]), "its people never turn on you, nor you on them")
		w2.score.b = GuildWars.GW.RULES.target
		env.advance(1)
		check(w2.state == "over" and w2.winner == "b", "held: the war is over")
	end
end

local fails = env.fails()
print(if fails == 0 then "guild_war_check: guild wars are declared, fought, scored and ended." else string.format("guild_war_check: %d failed", fails))
process.exit(if fails == 0 then 0 else 1)
