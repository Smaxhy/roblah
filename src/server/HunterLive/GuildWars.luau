--[[
	GUILD WARS, LIVE (BitLeveling, server). The rules are Games/BitLeveling/GuildWars (shared,
	pure); this is the battle in the street and what it does to the lives in it.

	  DECLARE   a player guild's leader (server/HunterLive/Residences) picks a rival on the war
	            screen: one of the Guild Quarter's NPC guilds, or another player guild of this
	            server (whose leader must accept). gwDeclare / gwRespond.
	  BATTLE    at the rival's tower forecourt (a neutral square for two player guilds): three
	            objective points (glowing rings on the ground: stand on one to take it, the HUD
	            shows who holds what). An NPC guild holds all three at the start; its Hunters come
	            in waves with their real moves (server/HunterLive/NpcHunters) and defend them; its
	            GUILD MASTER comes out as a boss when the war turns. They fight only the guild that
	            declared on them: nobody else in the street is touched. A guild short of Hunters
	            gets NPC allies (a solo guild of one gets three: the war is yours, not a lost
	            cause). Two player guilds never hurt each other: the DEFENDING guild holds the
	            three points at the start and its NPC members GUARD them with their real moves
	            (GW.guardPlan: one a point, more for each recruit it has won; a fallen guard is
	            replaced a few times), so the attackers fight for each one. The guards fight only
	            the attackers.
	  RECRUITS  a rival Hunter won in a war joins every member's roster (life.gw.roster) and
	            walks into their Gates beside them (server/HunterLive/Dungeon: GW.raidAllies).
	  MEMBERS   somebody in a guild of the world (life.gd.guild) and in no player's guild fights in
	            that guild's wars: beside its own people when a rival's challenge is taken up
	            (server/HunterLive/GuildChallenge), and on its points when a player guild attacks it.
	  PEACE     either leader can offer terms (a truce, tribute, a surrender) from the screen.
	  AFTER     every member's life gets the outcome (Games/BitLeveling/GuildWars.applyOutcome:
	            the season's score, money, standing, territory and Gate rights, a recruit or a
	            loss), the city gets the news, and the field clears.

	Handlers: gwState, gwDeclare, gwRespond, gwAnswer, gwPeace, gwGo. Pushes { guildWar = view } to both
	sides about once a second, and { guildWar = view, over = outcome } at the end.

		GuildWars.install(L) -> GuildWars
			L = { S, Npcs, NpcHunters, Map, walking, lifeOf, rankOf, newsAll, folder }
		GuildWars.step(now)
		GuildWars.wars, GuildWars.warOf(key)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local GuildWars = {}
GuildWars.wars = {} :: { any }

local GW: any = nil
local Guilds: any = nil
pcall(function()
	local pack = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling")
	GW = require(pack:WaitForChild("GuildWars"))
	Guilds = require(pack:WaitForChild("Guilds"))
end)
GuildWars.GW = GW

local Folk = require(script.Parent:WaitForChild("GuildFolk")) :: any -- (a guild's own people, by name)

local L: any = {}
local serial = 0
local lastWar: { [string]: number } = {} -- [key of a pair] = when its last war ended
GuildWars.STANDING = 8 -- what a war is worth to a guild's place among the guilds of the world
local POINT_R = 11 -- how close to a point counts as standing on it

local function pairKey(a: any, b: any): string
	return tostring(a) .. "|" .. tostring(b)
end

-- whose wars a player fights in: their player guild's on this server, or else the guild of the world
-- they are in (its id)
local function guildOf(player: Player): any
	local g = L.S.cityGuild and L.S.cityGuild(player)
	if g then
		return g
	end
	local ok, life = pcall(L.lifeOf, L.S.sessions[player])
	local id = ok and life and life.gd and life.gd.guild
	return if id and Guilds and Guilds.byId[id] then id else nil
end
local function sideOf(war: any, player: Player): string?
	local key = guildOf(player)
	if key ~= nil then
		for _, s in { "a", "b" } do
			if war[s].key == key then
				return s
			end
		end
	end
	return nil
end
GuildWars.sideOf = sideOf

function GuildWars.warOf(key: any): any?
	for _, w in GuildWars.wars do
		if w.state ~= "over" and (w.a.key == key or w.b.key == key) then
			return w
		end
	end
	return nil
end

local function membersOf(side: any): { Player }
	if type(side.key) == "string" then
		-- (a guild of the world: its members who are on this server)
		local out = {}
		for p in L.S.sessions do
			if guildOf(p) == side.key then
				table.insert(out, p)
			end
		end
		return out
	end
	local ok, list = pcall(L.S.cityGuildMembers, side.key)
	return if ok and list then list else {}
end

-- (whose side everybody is on, for the names over their heads: client/GuildTags)
local function mark(who: any, id: number?, side: string?)
	if who:GetAttribute("War") ~= id or who:GetAttribute("WarSide") ~= side then
		who:SetAttribute("War", id)
		who:SetAttribute("WarSide", side)
	end
end

local function push(war: any, extra: any?)
	local now = os.clock()
	for _, s in { "a", "b" } do
		for _, p in membersOf(war[s]) do
			mark(p, if war.state == "live" then war.id else nil, if war.state == "live" then s else nil)
			-- (out in the city with the war's line on their screen: they know of it)
			if war.told and war.state == "live" and L.walking[p] then
				war.told[p] = true
			end
			local msg: any = { guildWar = GW.view(war, s, now) }
			-- Relay flag is part of the live HUD only.
			if war.beacon and msg.guildWar.points[war.beacon] then msg.guildWar.points[war.beacon].relay=true end
			for k, v in extra or {} do
				msg[k] = v
			end
			pcall(L.S.pushTo, p, msg)
		end
	end
end

-- (everybody's news; on the screen only for the two guilds at it)
local function news(text: string, war: any?)
	local voice = L.S and L.S.HunterLive and L.S.HunterLive.voice
	if war and voice then
		local list = {}
		for p in L.walking do
			if sideOf(war, p) then
				table.insert(list, p)
			end
		end
		voice.inside(list, text, "warning", "GUILD WAR", "guildWar")
	end
	if L.newsAll then
		pcall(L.newsAll, text)
	end
end

local function rootOf(p: Player): BasePart?
	local ch = p.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- the strongest rank among a side's members (the rival comes at it)
local function topRank(war: any, s: string): number
	local best = 1
	for _, p in membersOf(war[s]) do
		local session = L.S.sessions[p]
		local ok, r = pcall(L.rankOf, session)
		if ok and r and r > best then
			best = r
		end
	end
	return best
end

-- ── the field ──
local function fieldFor(rival: any): (Vector3, string)
	local Map = L.Map
	local want = if rival and rival.kind == "npc" then "guild_" .. tostring(rival.key) else nil
	local plaza = nil
	for _, s in (Map and Map.sites) or {} do
		if want and s.id == want then
			return s.pos, s.label
		end
		if not plaza and s.kind == "plaza" then
			plaza = s
		end
	end
	if plaza then
		return plaza.pos, plaza.label
	end
	return Vector3.new(0, 1, 0), "the square"
end

-- where a side walks on from, and gets up again after a fall: open ground a run from the points. A
-- guild's tower stands on the far side of its forecourt, so whoever attacks it comes in from the
-- street; two player guilds face each other across the square
local function sideSpot(war: any, side: string): Vector3
	local npc = war.b.kind == "npc"
	local angle = if npc then -math.pi / 2 elseif side == "a" then math.pi else 0
	local radius = if npc then (if side == "b" then 12 else 34) else 44
	angle += (math.random() - 0.5) * 0.3
	local Map = L.Map
	if Map and Map.standSpot then
		local ok, spot = pcall(Map.standSpot, war.field, radius, angle)
		if ok and typeof(spot) == "Vector3" then
			return spot
		end
	end
	return war.field + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
end

local function makePoints(war: any)
	local center = war.field
	local offs = { Vector3.new(-26, 0, 0), Vector3.new(0, 0, -18), Vector3.new(26, 0, 0) }
	local folder = Instance.new("Folder")
	folder.Name = "GuildWar" .. war.id
	folder.Parent = L.folder or workspace
	war.folder = folder
	for i, p in war.points do
		p.at = center + offs[i]
		local part = Instance.new("Part")
		part.Name = "WarPoint" .. i
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(0.4, POINT_R * 2, POINT_R * 2)
		part.CFrame = CFrame.new(p.at + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		part.Material = Enum.Material.Neon
		part.Transparency = 0.55
		part.Color = Color3.fromRGB(200, 200, 210)
		part:SetAttribute("WarPoint", i)
		part:SetAttribute("Name", p.name)
		part.Parent = folder
		p.part = part
	end
end

local SIDE_COLOR = { a = Color3.fromRGB(90, 200, 255), b = Color3.fromRGB(255, 90, 80) }
local function paintPoints(war: any)
	for _, p in war.points do
		if p.part then
			p.part.Color = if p.owner then SIDE_COLOR[p.owner] else Color3.fromRGB(200, 200, 210)
			p.part:SetAttribute("Owner", p.owner)
			p.part:SetAttribute("Progress", math.floor(p.progress * 100))
		end
	end
end

-- who may be fought / may hurt the rival's Hunters: side a's players and their NPC allies
local function foesOf(war: any, s: string)
	return function(kind: string, victim: any): boolean
		if kind == "player" then
			local side = sideOf(war, victim)
			return side ~= nil and (s == nil or side == s or war.b.kind == "player")
		elseif kind == "responder" then
			return victim.warId == war.id
		end
		return false
	end
end
local function hurtersOf(war: any)
	return function(life: any): boolean
		if life == nil then
			return true -- (an NPC ally of the war: its blows have no life behind them)
		end
		for _, s in if war.b.kind == "npc" then { "a" } else { "a", "b" } do
			for _, p in membersOf(war[s]) do
				local session = L.S.sessions[p]
				local ok, l = pcall(L.lifeOf, session)
				if ok and l == life then
					return true
				end
			end
		end
		return false
	end
end

-- (who: one of the rival's own people, server/HunterLive/GuildFolk)
local function spawnFoe(war: any, spec: any, at: Vector3, boss: boolean?, who: any?): any?
	local NH = L.NpcHunters
	if not NH then
		return nil
	end
	local m = NH.spawn(spec, at, {
		incident = "war" .. war.id,
		only = foesOf(war, if war.b.kind == "npc" then "a" else nil),
		hurtBy = hurtersOf(war),
		boss = boss,
		title = if boss then "Guild Master" else war.b.name,
		who = who,
		onDeath = function(mm)
			Folk.down(war.folk, who, os.clock()) -- (carried off the field; they come back rested)
			if war.state ~= "live" then
				return
			end
			if mm.warMaster then
				war.master = "down"
				GW.score(war, "a", GW.RULES.masterScore*(if mm.exile then 2 else 1), "masterDown")
				news(GW.news("masterDown", war), war)
			else
				GW.score(war, "a", GW.RULES.kill, "kill")
			end
		end,
	})
	if m then
		m.warId = war.id
		mark(m.model, war.id, "b")
		-- (a war's blow doesn't end a life: a Hunter it would kill is carried off the field, back
		-- to the edge on a third of their Health, and the rival scores)
		m.onLethal = function(_m: any, victim: Player, h: Humanoid): boolean
			local side = sideOf(war, victim)
			if not side or war.state ~= "live" then
				return false
			end
			h.Health = math.max(1, h.MaxHealth * 0.3)
			GW.score(war, GW.other(side), GW.RULES.down, "down")
			war.downs = (war.downs or 0) + 1
			pcall(function()
				local ch = victim.Character
				ch:PivotTo(CFrame.new(sideSpot(war, side) + Vector3.new(0, 4, 0)))
			end)
			pcall(L.S.pushTo, victim, { toast = "You went down and were carried off the field. Get back in!" })
			return true
		end
		table.insert(war.foes, m)
	end
	return m
end

local function wave(war: any, n: number)
	local rival = war.b
	local tier = rival.guild and rival.guild.tier or "mid"
	local rank = GW.waveRank(tier, topRank(war, "a"))
	war.waveRank = rank -- (the Hunter who asks to join the winner is one of these)
	-- (its own named people, the newest first: fewer come when the rest are carried off)
	for k, who in Folk.wave(war.folk, rival.guild, n, os.clock()) do
		local p = war.points[(war.wave + k - 1) % #war.points + 1]
		local at = (p.at or war.field) + Vector3.new(math.random(-6, 6), 2, math.random(-6, 6))
		local m = spawnFoe(war, { rank = rank, class = who.class, seed = who.key, name = who.name }, at, false, who)
		if m then
			m.home = p.at or war.field
		else
			Folk.down(war.folk, who, 0)
		end
	end
end

local function master(war: any)
	local g = war.b.guild
	if not g then
		return
	end
	local who = Folk.master(g)
	local tier = g.tier or "mid"
	local rank = GW.masterRank(tier, topRank(war, "a"))
	local s = GW.STRENGTH[tier] or GW.STRENGTH.mid
	-- One roll per eligible NPC war, in place of the normal master.
	if topRank(war,"a")>=5 and not war.rogueRoll then
		war.rogueRoll=true
		if math.random(1,200)==1 then
			local rogue=spawnFoe(war,{name="S • The Exile",class="assassin",rank=6,tier=3,boss=true,strength=3.2,seed="exile:"..war.id},war.field+Vector3.new(0,2,-6),true)
			if rogue then
				rogue.warMaster=true
				rogue.exile=true
				rogue.model:SetAttribute("Title","Rogue S-rank Hunter")
				war.master="out"
				news("ROGUE S-RANK • The Exile has seized the field at "..war.fieldName..". Stay together!", war)
				return
			end
		end
	end
	local m = spawnFoe(war, { rank = rank, class = who.class, name = who.name or (g.short .. "'s master"), boss = true, strength = s.masterStrength, seed = "master:" .. g.id }, war.field + Vector3.new(0, 2, -6), true, who)
	if m then
		m.warMaster = true
		war.master = "out"
		news(GW.news("master", war), war)
	end
end

-- TWO PLAYER GUILDS: the defending guild's NPC members guard its points (GW.guardPlan). They
-- fight only the attackers (side a) and only side a's blows count on them.
local function rosterOf(war: any, s: string): { any }
	local best: { any } = {}
	for _, p in membersOf(war[s]) do
		local ok, life = pcall(L.lifeOf, L.S.sessions[p])
		local list = ok and life and GW.roster(life) or {}
		if #list > #best then
			best = list
		end
	end
	return best
end
local function spawnGuard(war: any, g: any): any?
	local NH = L.NpcHunters
	if not NH then
		return nil
	end
	local p = war.points[g.point] or war.points[1]
	local at = (p.at or war.field) + Vector3.new(math.random(-5, 5), 2, math.random(-5, 5))
	local m = NH.spawn({ rank = g.rank, class = g.class, name = g.name, seed = g.seed }, at, {
		who = Folk.hired({ id = g.id, seed = g.seed, name = g.name, class = g.class, rank = g.rank, logo = war.b.logo, short = war.b.name }),
		incident = "war" .. war.id,
		only = function(kind: string, victim: any): boolean
			if kind == "responder" then
				return victim.warId == war.id -- (the attackers' NPC allies)
			end
			return kind == "player" and sideOf(war, victim) == "a"
		end,
		hurtBy = function(life: any): boolean
			if life == nil then
				return true -- (an NPC ally of the attackers: its blows have no life behind them)
			end
			for _, pl in membersOf(war.a) do
				local ok, l = pcall(L.lifeOf, L.S.sessions[pl])
				if ok and l == life then
					return true
				end
			end
			return false
		end,
		title = war.b.name,
		onDeath = function(_mm)
			if war.state ~= "live" then
				return
			end
			GW.score(war, "a", GW.RULES.kill, "kill")
			-- (a replacement walks in after a while, a few times a war)
			if war.guardBackAt == nil then
				war.guardBackAt = os.clock() + GW.RULES.guardBack
			end
			war.guardQueue = war.guardQueue or {}
			table.insert(war.guardQueue, g)
		end,
	})
	if m then
		m.warId = war.id
		mark(m.model, war.id, "b")
		m.warGuard = true
		m.home = p.at or war.field
		-- (as the rival's Hunters: a blow that would kill carries the attacker off the field)
		m.onLethal = function(_m: any, victim: Player, h: Humanoid): boolean
			if sideOf(war, victim) ~= "a" or war.state ~= "live" then
				return false
			end
			h.Health = math.max(1, h.MaxHealth * 0.3)
			GW.score(war, "b", GW.RULES.down, "down")
			war.downs = (war.downs or 0) + 1
			pcall(function()
				victim.Character:PivotTo(CFrame.new(sideSpot(war, "a") + Vector3.new(0, 4, 0)))
			end)
			pcall(L.S.pushTo, victim, { toast = "You went down and were carried off the field. Get back in!" })
			return true
		end
		table.insert(war.foes, m)
		war.guards = war.guards or {}
		table.insert(war.guards, m)
	end
	return m
end
local function guards(war: any)
	if war.b.kind ~= "player" then
		return
	end
	war.guards = {}
	local plan = GW.guardPlan({ name = war.b.name, rank = topRank(war, "b"), foeRank = topRank(war, "a"), roster = rosterOf(war, "b"), points = #war.points })
	for _, g in plan do
		spawnGuard(war, g)
	end
end

-- the attackers short of Hunters get NPC allies (a guild of one gets three), against an NPC
-- guild's waves or a player guild's guards
local function allies(war: any)
	local NH = L.NpcHunters
	if not NH then
		return
	end
	local n = #membersOf(war.a)
	local want = math.clamp(3 - (n - 1), 0, 3)
	if want <= 0 then
		return
	end
	local rank = topRank(war, "a")
	-- (first the Hunters your guild won in its wars, in its colours; then people of a guild that comes
	-- to help: the one its leader is in, or one that can't stand your rival)
	local team = {}
	for _, r in rosterOf(war, "a") do
		if #team < want then
			table.insert(team, Folk.hired({ id = r.id, name = r.name, class = r.class, rank = r.rank, logo = war.a.logo, short = war.a.name }))
		end
	end
	-- (a guild of the world sends its own)
	if war.a.house then
		for _, who in Folk.team(war.a.house, rank, want - #team) do
			table.insert(team, who)
		end
	end
	if #team < want then
		local own = nil
		for _, p in membersOf(war.a) do
			local ok, life = pcall(L.lifeOf, L.S.sessions[p])
			own = own or (ok and life and life.gd and life.gd.guild) or nil
		end
		local helper, more = Folk.helpers(war.a.name, war.b.guild, own, rank, want - #team)
		for _, who in more do
			table.insert(team, who)
		end
		war.helper = helper and helper.short
	end
	local list = NH.squad(rank, math.min(want, #team), sideSpot(war, "a") + Vector3.new(0, 2, 0), { team = team, tag = "war" .. war.id })
	for _, r in list do
		r.warId = war.id
		mark(r.model, war.id, "a")
		table.insert(war.friends, r)
	end
end

local function clearField(war: any)
	for _, m in war.foes or {} do
		pcall(L.NpcHunters.remove, m)
	end
	war.foes = {}
	war.guards = nil
	for _, r in war.friends or {} do
		pcall(L.Npcs.removeResponder, r)
	end
	war.friends = {}
	if war.folder then
		pcall(function()
			war.folder:Destroy()
		end)
		war.folder = nil
	end
end

local function goLive(war: any, now: number)
	GW.accept(war, now)
	war.field, war.fieldName = fieldFor(war.b)
	war.foes, war.friends = war.foes or {}, war.friends or {}
	war.folk = {} -- (who of the rival is on the field, and who was carried off it)
	makePoints(war)
	war.relayStart=now
	-- (an NPC guild defends its own forecourt: it holds every point at the start)
	-- (and a defending player guild its own: its NPC members guard them)
	for _, p in war.points do
		p.owner, p.by, p.progress = "b", "b", 1
	end
	paintPoints(war)
	allies(war)
	guards(war)
	news(string.format("GUILD WAR at %s: %s against %s.%s", tostring(war.fieldName), war.a.name, war.b.name, if war.helper then string.format(" %s came to help %s.", war.helper, war.a.name) else ""), war)
	push(war)
end

local function endWar(war: any, winner: string?, why: string?)
	if war.state == "over" and war.applied then
		return
	end
	GW.finish(war, winner, why)
	war.applied = true
	local season = GW.seasonOf()
	for _, s in { "a", "b" } do
		local told = false
		for _, p in membersOf(war[s]) do
			local session = L.S.sessions[p]
			local ok, life = pcall(L.lifeOf, session)
			local o = GW.outcome(war, s, { went = (war.there[p] or 0) >= GW.RULES.wentFor, told = war.told[p] == true })
			if ok and life then
				pcall(GW.applyOutcome, life, o, season)
				-- (who walked out, by name; nobody, if you had nobody)
				if o.lost then
					o.lost = if o.lostName then o.lostName .. " left your guild over it" else nil
				end
				-- (a guild of the world: what it thinks of you now, and its people talk about it)
				local rival = war[GW.other(s)]
				if war[s].house then
					o.favour = o.rep
					-- (and its name among the guilds of the world)
					pcall(function()
						local d = if o.won then GuildWars.STANDING else -GuildWars.STANDING
						if not o.draw and Guilds.byId[war[s].key] then
							Guilds.record.shift(life, Guilds.byId[war[s].key], d)
							if rival.guild then
								Guilds.record.shift(life, rival.guild, -d)
							end
						end
					end)
					if not o.draw then
						pcall(Guilds.hear, life, if o.won then "won" else "beaten", { vs = rival.guild and rival.guild.short or rival.name })
					end
				end
				-- (a war won: the title "War Banner", on the player's record)
				if o.won and not o.share and L.progress and L.progress.count then
					pcall(L.progress.count, p, session, "warWins", 1)
				end
				-- (and fifteen deeds for the guild, once: server/HunterLive/Residences)
				if o.won and not told and L.S.guildDeed and type(war[s].key) ~= "string" then
					told = true
					pcall(L.S.guildDeed, p, 15)
				end
				if o.recruit then
					pcall(L.S.pushTo, p, { toast = string.format("%s joined your guild. They will walk into your Gates with you.", o.recruit.name) })
				end
				pcall(function()
					if L.addNews then
						L.addNews(life, o.line)
					end
				end)
			end
			mark(p, nil, nil)
			-- (somebody who never heard of it isn't shown a result: it's in the News)
			pcall(L.S.pushTo, p, { guildWar = GW.view(war, s, os.clock()), over = if o.share == "untold" then nil else o })
		end
	end
	news(GW.news("over", war), war)
	-- (every server's season board, and the news page: server/Worldwide)
	if L.S.World then
		local real = false
		for _, s in { "a", "b" } do
			local tested = false
			for _, p in membersOf(war[s]) do
				local session = L.S.sessions[p]
				local life = session and session.profile.Data.life
				tested = tested or (life and life.tested == true)
			end
			if war[s].house and not tested then
				real = true
			elseif war[s].kind == "player" and not tested then
				real = true
				pcall(L.S.World.war, war[s].key, (war.score[s] or 0) + (if winner == s then 100 else 0), if winner == s then "won" elseif winner == "draw" then "draw" else "lost", war.id .. s)
			end
		end
		if real then
			pcall(L.S.World.news, GW.news("over", war), "news")
		end
	end
	lastWar[pairKey(war.a.key, war.b.key)] = os.clock()
	clearField(war)
end
GuildWars.endWar = endWar

-- ── each step ──
function GuildWars.step(now: number)
	if GuildWars.challenge then
		GuildWars.challenge.step(now)
	end
	for i = #GuildWars.wars, 1, -1 do
		local war = GuildWars.wars[i]
		if war.state == "declared" then
			if now - war.declaredAt > GW.RULES.acceptFor then
				war.state = "over"
				war.winner, war.why = nil, "refused"
				news(GW.news("refused", war))
				push(war)
			end
		elseif war.state == "live" then
			-- (a side gone from the server: the other wins)
			if #membersOf(war.a) == 0 then
				endWar(war, "b", "left")
			elseif war.b.kind == "player" and #membersOf(war.b) == 0 then
				endWar(war, "a", "left")
			else
				-- (the fallen are no longer on the field)
				for k = #war.foes, 1, -1 do
					local m = war.foes[k]
					if m.fallen or not m.model or not m.model.Parent then
						table.remove(war.foes, k)
					end
				end
				for k = #war.friends, 1, -1 do
					local r = war.friends[k]
					if not r.model or not r.model.Parent then
						table.remove(war.friends, k)
					end
				end
				local presence = {}
				local teams={a=membersOf(war.a),b=membersOf(war.b)}
				for k, p in war.points do
					local here = { a = 0, b = 0 }
					for _, s in { "a", "b" } do
						for _, pl in teams[s] do
							local r = rootOf(pl)
							local h = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
							if r and h and h.Health > 0 and (r.Position - p.at).Magnitude <= POINT_R then
								here[s] += 1
							end
						end
					end
					for _, r in war.friends do
						local rr = r.model and r.model.PrimaryPart
						if rr and r.hum.Health > 0 and not r.knocked and (rr.Position - p.at).Magnitude <= POINT_R then
							here.a += 1
						end
					end
					-- (the rival's Hunters, or a defending player guild's guards)
					for _, m in war.foes do
						local mr = m.model and m.model.PrimaryPart
						if mr and m.hum.Health > 0 and (mr.Position - p.at).Magnitude <= POINT_R then
							here.b += 1
						end
					end
					presence[k] = here
				end
				local dt = math.clamp(now - (war.lastStep or now), 0, 1)
				war.lastStep = now
				for _, list in teams do
					for _, pl in list do
						local r = rootOf(pl)
						if r and war.field and (r.Position - war.field).Magnitude <= GW.RULES.onField then
							war.there[pl] = (war.there[pl] or 0) + dt
						end
					end
				end
				local evs = GW.step(war, presence, dt)
				local active=1+math.floor((now-war.relayStart)/25)%#war.points
				if war.beacon~=active then
					war.beacon=active
					for k,p in war.points do
						if p.part then
							p.part.Transparency=if active==k then .16 else .64
							if not p.halo then
								local halo=Instance.new("Highlight")
								halo.DepthMode=Enum.HighlightDepthMode.Occluded
								halo.FillTransparency=1
								halo.OutlineColor=Color3.fromRGB(255,211,94)
								halo.Parent=p.part
								p.halo=halo
							end
							p.halo.Enabled=k==active
						end
					end
				end
				local point=war.points[active]
				local side=point.owner
				if side and presence[active][side]>0 and presence[active][GW.other(side)]==0 then
					war.score[side]+=GW.RULES.holdScore*dt
				end
				if #evs > 0 then
					paintPoints(war)
				end
				-- (friends on your side go for the nearest point you don't hold)
				for _, r in war.friends do
					local goal = nil
					for _, p in war.points do
						if p.owner ~= "a" then
							goal = p.at
							break
						end
					end
					r.follow = goal or war.field
				end
				if war.b.kind == "npc" then
					local n = GW.waveDue(war, now)
					if n > 0 then
						local alive = 0
						for _, m in war.foes do
							if m.hum.Health > 0 then
								alive += 1
							end
						end
						if alive < 8 then
							wave(war, n)
						end
					end
					if GW.masterDue(war, now) then
						master(war)
					end
				end
				if war.b.kind == "player" then
					for k = #(war.guards or {}), 1, -1 do
						local m = war.guards[k]
						if m.fallen or not m.model or not m.model.Parent or m.hum.Health <= 0 then
							table.remove(war.guards, k)
						end
					end
					if GW.guardDue(war, now) then
						local g = table.remove(war.guardQueue or {}, 1)
						war.guardBackAt = if war.guardQueue and #war.guardQueue > 0 then now + GW.RULES.guardBack else nil
						if g then
							war.guardsSent = (war.guardsSent or 0) + 1
							spawnGuard(war, g)
						end
					end
				end
				local winner, why = GW.ended(war, now)
				if winner then
					endWar(war, winner, why)
				elseif now - (war.pushedAt or 0) >= 1 then
					war.pushedAt = now
					paintPoints(war)
					push(war)
				end
			end
		end
		if war.state == "over" and now - (war.overAt or now) > 30 then
			table.remove(GuildWars.wars, i)
		elseif war.state == "over" and not war.overAt then
			war.overAt = now
		end
	end
end

-- ── handlers ──
-- a war begins (at once against a guild of the world; a player guild's leader is asked first)
function GuildWars.start(a: any, b: any, now: number): any
	serial += 1
	local war = GW.new({ id = serial, a = a, b = b, now = now })
	war.foes, war.friends = {}, {}
	-- (who has been told of it, and how long each of them was on the field)
	war.told, war.there = setmetatable({}, { __mode = "k" }) :: any, setmetatable({}, { __mode = "k" }) :: any
	table.insert(GuildWars.wars, war)
	news(GW.news("declared", war))
	if war.state == "live" then
		goLive(war, now)
	end
	return war
end
local function sideFor(g: any): any
	if type(g) == "string" then
		local def = Guilds.byId[g]
		return { kind = "player", house = def, key = g, name = def.name, logo = Guilds.people.logo(def) }
	end
	return { kind = "player", key = g, name = (L.S.cityGuildName and L.S.cityGuildName(g)) or "A guild", logo = g.logo }
end

function GuildWars.install(l: any)
	L = l
	L.keyOf, L.sideFor = guildOf, sideFor
	local S = L.S
	GuildWars.challenge = (require(script.Parent:WaitForChild("GuildChallenge")) :: any).new(GuildWars, L)
	local handlers = S.handlers

	function handlers.gwState(player: Player, session: any)
		local g = guildOf(player)
		local life = L.lifeOf(session)
		local house = type(g) == "string"
		local out: any = { ok = true, season = GW.seasonOf(), leader = g ~= nil and not house and g.owner == player }
		if house then
			-- (a guild of the world: its master decides its wars; a challenge is any member's to take)
			local def = Guilds.byId[g]
			out.guild, out.logo, out.house = def.name, Guilds.people.logo(def), def.short
		elseif g then
			out.guild, out.logo = S.cityGuildName(g), g.logo
		end
		local c = GuildWars.challenge and GuildWars.challenge.of(player)
		if c then
			out.challenge = { id = c.from.id, name = c.from.short, money = GW.prize(c.from.tier), left = math.max(0, math.ceil(c.till - os.clock())) }
		end
		local war = g and GuildWars.warOf(g)
		if war then
			out.war = GW.view(war, sideOf(war, player), os.clock())
			out.offer = war.state == "declared" and war.b.key == g and g.owner == player or nil
		end
		-- (this week's guilds on every server: server/Worldwide)
		local board = S.World and S.World.board()
		out.board = board and { rows = board.rows, here = board.here } or nil
		out.rivals = {}
		-- (what they'd come at you with, what a win gives, and how it went the last times)
		local yours = if g then topRank({ a = sideFor(g) }, "a") else L.rankOf(session)
		for _, rg in GW.rivalsFor() do
			table.insert(out.rivals, {
				id = rg.id, name = rg.name, short = rg.short, tier = rg.tier, master = rg.master and rg.master.name,
				rank = GW.waveRank(rg.tier, yours), masterRank = GW.masterRank(rg.tier, yours),
				money = GW.prize(rg.tier), home = rg.home, past = GW.against(life, rg.id), busy = GuildWars.warOf(rg.id) ~= nil,
			})
		end
		out.guilds = {}
		for _, og in (S.cityGuilds and S.cityGuilds()) or {} do
			if og ~= g then
				table.insert(out.guilds, { id = og.id, name = S.cityGuildName(og), logo = og.logo, busy = GuildWars.warOf(og) ~= nil })
			end
		end
		local gw = life and life.gw
		out.record = if gw then { wins = gw.wins or 0, losses = gw.losses or 0, draws = gw.draws or 0, season = (gw.seasons or {})[tostring(out.season.id)] or 0, recruits = gw.recruits or 0 } else { wins = 0, losses = 0, draws = 0, season = 0, recruits = 0 }
		-- (the Hunters won in wars, and which of them you ask along: chosen on a Gate's card)
		out.roster = {}
		for _, r in GW.roster(life) do
			table.insert(out.roster, { id = r.id, name = r.name, class = r.class, rank = r.rank, from = r.from })
		end
		out.bring = life and life.gd and life.gd.bring or {}
		out.terms = {}
		for id, t in GW.TERMS do
			table.insert(out.terms, { id = id, name = t.name, text = t.text })
		end
		table.sort(out.terms, function(a, b)
			return a.id > b.id
		end)
		return out
	end

	function handlers.gwDeclare(player: Player, session: any, payload: any)
		local g = guildOf(player)
		if not g then
			return { ok = false, error = "Join or make a guild first (Home / Guild)." }
		elseif type(g) == "string" then
			return { ok = false, error = "Your guild's master decides its wars." }
		end
		local rival: any = nil
		if type(payload) == "table" and type(payload.rival) == "string" and Guilds and Guilds.byId[payload.rival] and table.find(GW.QUARTER, payload.rival) then
			local rg = Guilds.byId[payload.rival]
			rival = { kind = "npc", key = rg.id, name = rg.name, guild = rg }
		elseif type(payload) == "table" and tonumber(payload.guild) then
			for _, og in (S.cityGuilds and S.cityGuilds()) or {} do
				if og.id == tonumber(payload.guild) then
					rival = sideFor(og)
				end
			end
		end
		if not rival then
			return { ok = false, error = "Pick a guild to declare on." }
		end
		local now = os.clock()
		local ok, why = GW.canDeclare({
			leader = g.owner == player,
			atWar = GuildWars.warOf(g) ~= nil,
			rivalAtWar = GuildWars.warOf(rival.key) ~= nil,
			self = rival.key == g,
			members = #membersOf(sideFor(g)),
			lastWar = lastWar[pairKey(g, rival.key)],
			now = now,
		})
		if not ok then
			return { ok = false, error = why }
		end
		local life = L.lifeOf(session)
		if not life then
			return { ok = false, error = "Start a life first." }
		end
		local war = GuildWars.start(sideFor(g), rival, now)
		if war.state ~= "live" then
			-- (the other leader is asked)
			local other = rival.key.owner
			if other then
				pcall(S.pushTo, other, { guildWarOffer = { from = war.a.name, seconds = GW.RULES.acceptFor }, toast = war.a.name .. " declared war on your guild. Open Home / Guild / Guild war to answer." })
			end
			push(war)
		end
		return { ok = true, war = GW.view(war, "a", now) }
	end

	function handlers.gwRespond(player: Player, _session: any, payload: any)
		local g = guildOf(player)
		local war = g and GuildWars.warOf(g)
		if not war or war.state ~= "declared" or war.b.key ~= g then
			return { ok = false, error = "No war to answer." }
		end
		if g.owner ~= player then
			return { ok = false, error = "Only your guild leader can answer." }
		end
		if type(payload) == "table" and payload.accept == true then
			news(GW.news("accepted", war), war)
			goLive(war, os.clock())
		else
			war.state = "over"
			war.why = "refused"
			news(GW.news("refused", war))
			push(war)
		end
		return { ok = true, war = GW.view(war, "b", os.clock()) }
	end

	-- a rival's challenge, from the war screen (the ALERTS page answers through gdAct)
	function handlers.gwAnswer(player: Player, _session: any, payload: any)
		local C = GuildWars.challenge
		return if C then C.answer(player, nil, type(payload) == "table" and payload.accept == true) else { ok = false, error = "Nobody is waiting." }
	end

	function handlers.gwPeace(player: Player, _session: any, payload: any)
		local g = guildOf(player)
		local war = g and GuildWars.warOf(g)
		if not war or war.state ~= "live" then
			return { ok = false, error = "Your guild isn't at war." }
		end
		if type(g) == "string" or g.owner ~= player then
			return { ok = false, error = "Only your guild leader can offer peace." }
		end
		local term = type(payload) == "table" and payload.term or "truce"
		local side = sideOf(war, player) or "a"
		local ok, why = GW.peace(war, term, side)
		if not ok then
			return { ok = false, error = why }
		end
		war.state = "live" -- (endWar finishes it with the terms)
		endWar(war, war.winner, "peace")
		return { ok = true, war = GW.view(war, side, os.clock()) }
	end

	-- go to the battle (the City Line drops you at the field)
	function handlers.gwGo(player: Player, _session: any)
		local g = guildOf(player)
		local war = g and GuildWars.warOf(g)
		if not war or war.state ~= "live" or not war.field then
			return { ok = false, error = "Your guild isn't fighting right now." }
		end
		local w = L.walking[player]
		if not w or w.dungeon then
			return { ok = false, error = "Walk the city first (and leave any Gate)." }
		end
		local ch = player.Character
		if not ch then
			return { ok = false, error = "Walk the city first." }
		end
		local at = sideSpot(war, sideOf(war, player) or "a") + Vector3.new(0, 4, 0)
		pcall(function()
			ch:PivotTo(CFrame.lookAt(at, Vector3.new(war.field.X, at.Y, war.field.Z)))
		end)
		return { ok = true }
	end

	Players.PlayerRemoving:Connect(function(p)
		local g = guildOf(p)
		local war = g and GuildWars.warOf(g)
		if war and type(g) ~= "string" and g.owner == p and war.state == "live" then
			endWar(war, if war.a.key == g then "b" else "a", "left")
		end
	end)
	return GuildWars
end

return GuildWars
