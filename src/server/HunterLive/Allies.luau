--[[
	NPC TEAMMATES THAT FIGHT LIKE HUNTERS (server; BitLeveling's live city and walked Gates).
	The user: "NPC teammates must be strong and useful (they're weak and useless now): real
	damage, healing, tanking, revives, smart targeting, scale with rank."

	Before this, an NPC Hunter (a raid's party member in a Gate, the Association's relief in a
	Dungeon Break) walked to the nearest monster and swiped it for 0.8x its rank's blow every
	0.9 s, straight onto the Humanoid (no shields, no boss intro, no kill credit), healed nobody,
	held nothing and died for good at 0 Health. Now each fights as its CLASS:

	  fighter   melee; goes for what's on the weakest friend; a CLEAVE round the target
	  tanker    the most Health, takes the least; TAUNTS everything near onto itself (monsters
	            chase it, Npcs.provoked), braces (a guard) and shield-slams; stands in front
	  assassin  melee, fast; finishes the weakest monster, then the adds, then the boss; a LUNGE
	            for three blows, crits, and more from behind
	  ranger    keeps its distance (steps back when something closes), shoots the weakest in
	            range; a VOLLEY on up to four
	  mage      keeps its distance; bolts, and a BLAST where the monsters are thickest
	  healer    stays by whoever is worst off and HEALS them (players and the party), the whole
	            party when several are hurt, and smites when nobody needs it
	and every class an ULTIMATE every so often (its class's own move at its rank, drawn as one).

	Everyone: REVIVES (a Hunter down in a Gate, or a party member knocked down, is walked to and
	helped up: a healer first and faster; a party member isn't killed at 0 Health but knocked
	down, and dies only if nobody comes in time), steps out of a boss's marked ground (the Gate's
	telegraphs), and scales with its rank (Health, blows, heals). Their blows go through the
	server's own hurt() (shields, armour, the boss's intro, kill credit to the party's host), and
	their moves are drawn as real moves (fx "ability", with no player: SkillFx draws them where
	they are).

		Allies.install(L) -> Allies           L: the director's helpers (below)
		Allies.step(r, now)                   one NPC Hunter's turn (stepResponders, ~4 a second)
		Allies.hurt(r, amount) -> took        a blow on one (a party member is knocked down, not killed)
		Allies.reviveNear(pos, radius, share) -> n   (a player's revive move lifts knocked allies too)
		Allies.CLASS, Allies.HEAL, Allies.ULT_EVERY, Allies.KNOCK_FOR

	The second pass (stronger and smarter): every NPC Hunter has Allies.POWER more Health and
	blows, and its ultimate sooner; a hurt one steps back and catches its breath once a fight;
	a Tanker taunts at once when a friend is nearly down; an Assassin goes round to the back.
	Some carry a CLASS UPGRADE (Hunter/NpcMoveset.ODDS: S-rank up to a Monarch, rarely),
	with the Ladder's body, its subclass's and upgrades' moves, and a Monarch's moves at the top
	(the model's UpTier and ClassTitle attributes say so).

	The third pass (the owner: "improve NPCs overall, their skills"): every NPC Hunter fights
	with its REAL MOVESET (Hunter/NpcHunter over Hunter/NpcMoveset: its class's moves at its
	rank, from C up its subclass's, its upgrades' and, rarely, a Monarch's), and the move's own
	numbers drive what it does: a strong move hits harder, a Mage whose move is a beam burns a
	line through everything between it and its target, a summoner (a Beastcaller, or a set built
	round constructs) calls a familiar that fights beside it for a while. Its ultimate waits for
	the right moment (Hunter/NpcHunter.ultNow: a crowd, a boss at half, a friend nearly down, a
	healer's for someone in trouble). It steps out of any marked ground, a Gate's or the street's
	(MonsterAI's telegraphs, MonsterAI.zones). A boss remembers what it does (its threat:
	server/HunterLive/BossMind), so a hard-hitting NPC draws the boss off you, and a Tanker's taunt
	really holds one.
]]

local Allies = {}

-- by class: Health (x its rank's), the share of a blow it takes, its blow (x its rank's), the
-- time between blows, its reach, how often its skill comes back, crit chance
Allies.CLASS = {
	fighter = { hp = 1.25, takes = 0.45, dmg = 1.7, cd = 0.85, reach = 8, skillCd = 6, crit = 0.1 },
	tanker = { hp = 1.9, takes = 0.3, dmg = 1.05, cd = 1.0, reach = 8, skillCd = 7, crit = 0.05 },
	assassin = { hp = 1.0, takes = 0.5, dmg = 1.6, cd = 0.62, reach = 7, skillCd = 6, crit = 0.25 },
	ranger = { hp = 1.0, takes = 0.5, dmg = 1.45, cd = 0.95, reach = 55, ranged = true, skillCd = 8, crit = 0.15 },
	mage = { hp = 0.95, takes = 0.5, dmg = 1.6, cd = 1.3, reach = 46, ranged = true, skillCd = 7, crit = 0.1 },
	healer = { hp = 1.1, takes = 0.45, dmg = 0.7, cd = 1.2, reach = 38, ranged = true, skillCd = 4, crit = 0.05 },
}
-- a heal: a share of the friend's maximum Health, by the healer's rank
-- (it keeps a careful Hunter going and doesn't stand in for care: docs/BALANCE.md)
Allies.HEAL = { 0.06, 0.06, 0.065, 0.07, 0.075, 0.08 }
-- (the fight is over: nothing pulls at them, so the next heal comes this much of its wait sooner)
Allies.CALM = 0.55
Allies.ULT_EVERY = 24 -- seconds between an ally's ultimates
Allies.KNOCK_FOR = 30 -- a knocked-down party member dies if nobody helps it up in this time
Allies.REVIVE_TIME = { healer = 1.8, other = 3.2 }
Allies.REVIVE_SHARE = 0.4
Allies.HOLD = 2.4 -- (seconds a player holds the button to help one of them up)
-- (the second pass, the owner: "NPC teammates and NPC Hunters stronger and smarter") every NPC
-- Hunter is this much tougher and hits this much harder than the first pass made them; its
-- ultimate comes back sooner (ULT_EVERY above was 24)
Allies.POWER = { hp = 1.35, dmg = 1.4 }
Allies.ULT_EVERY = 18
-- an NPC Hunter can carry a CLASS UPGRADE too (Hunter/Ladder): rolled once per Hunter, by rank
-- (Hunter/NpcMoveset.ODDS: S-rank up to a Monarch, rarely), with the Ladder's body and moves
-- the smart bits: a hurt ally (not a healer) steps back and catches its breath once a fight
-- (SECOND_WIND of its Health), a Tanker taunts at once when a friend is nearly down
Allies.SECOND_WIND = 0.35
Allies.LOW = 0.3
Allies.RESCUE_EVERY = 8
-- (since they keep up with you they fight in every hall, not only in the first: three of them together
-- did as much as you. One alone hits as it always did; with more beside you each does a smaller part,
-- so the Gate stays yours. By how many of them stand)
Allies.TOGETHER = { 1, 0.8, 0.62, 0.52 }

local CLASSES = { "fighter", "tanker", "assassin", "ranger", "mage", "healer" }

function Allies.install(L: any): any
	local Downed: any = require(script.Parent:WaitForChild("Downed"))
	local Npcs = L.Npcs
	local fx = L.fx
	local RANK_DMG = L.RANK_DMG
	local Abilities = L.Abilities
	local hurt = L.hurt
	local healPlayer = L.healPlayer
	local playersNear = L.playersNear -- (pos, r) -> { { player, hum, root } }
	local provoked = L.provoked
	local D = L.D -- () -> the Dungeon module (or nil)

	local Ladder: any, Sub: any, Moveset: any, NpcHunter: any, BossMind: any, MonsterAI: any = nil, nil, nil, nil, nil, nil
	local Scaling: any = nil
	pcall(function()
		local hunter = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter")
		Scaling = require(hunter:WaitForChild("Scaling"))
		Ladder = require(hunter:WaitForChild("Ladder"))
		Sub = require(hunter:WaitForChild("Subclasses"))
		Moveset = require(hunter:WaitForChild("NpcMoveset"))
		NpcHunter = require(hunter:WaitForChild("NpcHunter"))
	end)
	pcall(function()
		BossMind = require(script.Parent:WaitForChild("BossMind"))
		MonsterAI = require(script.Parent:WaitForChild("MonsterAI"))
	end)
	-- (how they keep up, where they stand, what they do between fights)
	local Mind: any = require(script.Parent:WaitForChild("AllyMind"))
	-- (a few words, seldom: NpcTalk has the manners, NpcLines the words)
	local Talk: any = require(script.Parent:WaitForChild("NpcTalk"))
	local talk: any = nil
	local WeaponModels: any = nil
	pcall(function()
		WeaponModels = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("WeaponModels"))
	end)
	local mind: any = Mind.install({
		Npcs = Npcs, D = D, provoked = provoked, sheathe = WeaponModels and WeaponModels.sheathe,
		say = function(st: any, r: any, when: string, now: number)
			return talk ~= nil and talk.gate(st, r, when, now)
		end,
		turn = function(st: any, now: number)
			if talk then
				talk.turn(st, now)
			end
		end,
	})
	Allies.mind, Allies.Talk = mind, Talk
	-- (for whoever else sends somebody over open ground: the rescued on an island)
	Npcs.walk = function(r: any, to: Vector3, now: number): boolean
		local root = r.model and r.model.PrimaryPart
		if root then
			mind.feel(r, root.Position, now)
		end
		return mind.walk(r, to, now)
	end
	-- the moves an ally's class draws at its rank (its own: Hunter/Abilities)
	local MOVES: { [string]: { [number]: any } } = {}
	local function movesFor(class: string, rank: number, sub: string?): any
		-- (the real moveset: Hunter/NpcMoveset, its subclass's from C up)
		if Moveset then
			local ok, set = pcall(Moveset.pick, class, sub, rank, 0)
			if ok and type(set) == "table" and next(set) ~= nil then
				return set
			end
		end
		MOVES[class] = MOVES[class] or {}
		local hit = MOVES[class][rank]
		if hit then
			return hit
		end
		local best = {}
		for _, ab in Abilities.list do
			if ab.class == class and ab.tier <= rank and ab.family == nil then
				local cur = best[ab.slot]
				if not cur or ab.tier > cur.tier or (ab.tier == cur.tier and ab.unlock == nil and cur.unlock ~= nil) then
					best[ab.slot] = ab
				end
			end
		end
		MOVES[class][rank] = best
		return best
	end
	-- an upgraded ally's moves: its subclass's, the upgrades' up to its tier, the Monarch's at 3
	-- (Hunter/NpcMoveset, the one place NPC Hunters' movesets are picked)
	local function upMovesFor(class: string, rank: number, sub: string?, tier: number): any
		if not sub or tier <= 0 or not Moveset then
			return movesFor(class, rank, sub)
		end
		local ok, set = pcall(Moveset.pick, class, sub, rank, tier)
		return if ok and set then set else movesFor(class, rank, sub)
	end
	-- a move's weight against a plain quick move (Hunter/NpcHunter.strength), kept in a band so
	-- one odd move never makes an ally a one-shot machine or a feather
	local function weight(ab: any, slot: string, norm: number): number
		if not (NpcHunter and ab) then
			return 1
		end
		local ok, w = pcall(NpcHunter.strength, ab, slot)
		return if ok then math.clamp(w / norm, 0.8, 1.6) else 1
	end
	-- a summoner: a Beastcaller, or a set built round what it calls up
	local function summonerOf(r: any, moves: any): boolean
		if r.summoner == nil then
			local ok, role = pcall(function()
				return NpcHunter and NpcHunter.roleOf(r.class, r.sub, moves)
			end)
			r.summoner = ok and role == "summoner"
		end
		return r.summoner
	end
	local function rootOf(r: any): BasePart?
		return r.model and r.model.PrimaryPart
	end
	local function alive(r: any): boolean
		return r.model ~= nil and r.model.Parent ~= nil and r.hum.Health > 0
	end
	local function v3t(v: Vector3): { number }
		return { math.floor(v.X * 100 + 0.5) / 100, math.floor(v.Y * 100 + 0.5) / 100, math.floor(v.Z * 100 + 0.5) / 100 }
	end
	local function flat(v: Vector3): Vector3
		local f = Vector3.new(v.X, 0, v.Z)
		return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
	end
	local function classOf(r: any): string
		if r.class == nil then
			local c = r.ally and r.ally.class
			r.class = if type(c) == "string" and Allies.CLASS[c] then c else CLASSES[math.random(1, #CLASSES)]
			if r.model then
				r.model:SetAttribute("Class", r.class)
			end
		end
		return r.class
	end
	local function upOf(r: any): (number, string?)
		if r.upTier == nil then
			local a = r.ally
			local t, sub = 0, nil
			if a and tonumber(a.upTier) then
				t = tonumber(a.upTier) :: number
				sub = if type(a.sub) == "string" then a.sub else nil
			elseif Moveset then
				local ok, t2, s2 = pcall(Moveset.roll, classOf(r), math.clamp(r.rank or 1, 1, 6))
				if ok then
					t, sub = t2 or 0, s2
				end
			end
			if not sub then
				t = 0
				-- (no upgrade, but from C up a Hunter has picked a subclass: its moves come too)
				if NpcHunter then
					local ok, s2 = pcall(NpcHunter.subFor, classOf(r), math.clamp(r.rank or 1, 1, 6), (r.ally and r.ally.name) or tostring(r))
					if ok then
						sub = s2
					end
				end
			end
			r.upTier, r.sub = t, sub
			if a then
				a.upTier, a.sub = t, sub
			end
			if r.model and t > 0 and Ladder then
				pcall(function()
					r.model:SetAttribute("UpTier", t)
					r.model:SetAttribute("ClassTitle", Ladder.classTitle(Sub, r.class, sub, t))
				end)
			end
		end
		return r.upTier, r.sub
	end
	local function bodyOf(r: any): any
		local t = upOf(r)
		if t > 0 and Ladder then
			return Ladder.body(t)
		end
		return { health = 1, attack = 1, speed = 1 }
	end
	-- (off one list a turn for everybody in there: AllyMind)
	local function monstersNear(r: any, pos: Vector3, radius: number): { any }
		return mind.near(r, pos, radius)
	end
	-- the party around this ally: the players and the other NPC Hunters of its Gate (or street)
	local function friends(r: any, pos: Vector3, radius: number): { any }
		local out = {}
		for _, p in playersNear(pos, radius) do
			if p.hum.Health > 0 then
				table.insert(out, { kind = "player", hum = p.hum, root = p.root, player = p.player })
			end
		end
		for _, o in Npcs.responders do
			local orr = rootOf(o)
			if o.kind == "hunter" and o.fighter and orr and alive(o) and not o.knocked and o.dungeon == r.dungeon and (orr.Position - pos).Magnitude <= radius then
				table.insert(out, { kind = "ally", hum = o.hum, root = orr, ally = o })
			end
		end
		return out
	end
	local function share(f: any): number
		return f.hum.Health / math.max(1, f.hum.MaxHealth)
	end
	-- an ally's blow (and its ability, drawn as one where it is)
	local function base(r: any): number
		local cls = Allies.CLASS[classOf(r)]
		local arch = r.arch or {}
		local buff = if (r.buffUntil or 0) > os.clock() then (r.buffMult or 1) else 1
		-- (at a player's side: a share of what that player does, Scaling.beside)
		local unit, risen = RANK_DMG[math.clamp(r.rank or 1, 1, 6)], bodyOf(r).attack or 1
		if r.hostLife and L.hostUnit and Scaling then
			local ok, own, rank = pcall(L.hostUnit, r.hostLife)
			if ok and own and own > 0 then
				unit = Scaling.beside(own, rank, math.clamp(r.rank or 1, 1, 6), classOf(r))
				risen = math.min(risen, Scaling.BESIDE.over) -- (a class upgrade of its own is no more than a rank over is)
			end
		end
		local many = Allies.TOGETHER[math.clamp(r.beside or 1, 1, #Allies.TOGETHER)]
		return unit * cls.dmg * (arch.dmg or 1) * buff * Allies.POWER.dmg * risen * (r.blade or 1) * many
	end
	local function hit(r: any, m: any, amount: number, element: string?)
		local cls = Allies.CLASS[classOf(r)]
		local crit = math.random() < (cls.crit or 0)
		if crit then
			amount *= 1.7
		end
		-- (a world boss is the Hunters' to bring down: the Association's squad holds it)
		if m.worldBoss then
			amount *= 0.35
		end
		amount *= if r.hostLife and L.allyOf then L.allyOf(r.hostLife) else 1
		-- (what comes out of a Gate into the street is the players' to put down while one is near:
		-- the Association's Hunters hold the line, wear it down to a third and keep it busy, and
		-- finish it themselves only when nobody has after LINE seconds. A team left over from a
		-- high-rank break nearby used to one-shot everything an alarm called the city to)
		if r.dungeon == nil and not r.hostLife and (m.line or 0) > os.clock() then
			local mr = m.model.PrimaryPart
			if mr and #playersNear(mr.Position, 240) > 0 then
				amount = math.min(amount * 0.35, (m.hum.Health - m.hum.MaxHealth * 0.35) / 1.6)
				if amount <= 0 then
					return
				end
			end
		end
		local had = math.max(0, m.hum.Health)
		pcall(hurt, m, amount, r.hostLife, crit, nil, element, nil, r.rank or 1)
		had -= math.max(0, m.hum.Health)
		-- (a boss remembers who hurts it: an NPC that hits hard draws it off the players)
		if m.mind and BossMind then
			BossMind.noteDealt(m.mind, r, amount, os.clock())
		end
		r.dealt = (r.dealt or 0) + math.max(0, had) -- (what it really took off it)
	end
	-- (their own moves, played the way yours are: AllyMoves)
	local own: any = (require(script.Parent:WaitForChild("AllyMoves")) :: any).install({
		helpers = L.plays, near = mind.near, playersNear = playersNear, hit = hit, pose = mind.pose, fx = fx,
		ranged = function(class: string): boolean
			return Allies.CLASS[class] ~= nil and Allies.CLASS[class].ranged == true
		end,
	})
	Allies.own = own
	local function draw(r: any, ab: any, at: Vector3, to: Vector3, targets: { Vector3 }?, extra: any?)
		if not ab then
            return
        end
        if r.model and r.model:GetAttribute("StreetRig") then
            r.model:SetAttribute("ActionPose",if ab.slot=="G" then "ultimate" elseif r.class=="healer" then "heal" else "spell")
            r.model:SetAttribute("ActionAt",workspace:GetServerTimeNow())
        end
		local msg: any = {
			ability = ab.id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, rank = r.rank,
			at = v3t(at), dir = v3t(flat(to - at)), floor = math.floor((at.Y - 3) * 100) / 100, to = v3t(to),
			radius = ab.radius, range = ab.range, duration = ab.duration, npc = true,
		}
		if targets then
			local list = {}
			for i = 1, math.min(8, #targets) do
				table.insert(list, v3t(targets[i]))
			end
			msg.targets = list
		end
		for k, v in extra or {} do
			msg[k] = v
		end
		pcall(fx, "ability", msg)
	end

	-- ── who to fight: smart targeting by class ──
	local function pickTarget(r: any, pos: Vector3, scan: number, weak: any?, now: number, st: any?): any
		local class = classOf(r)
		local best, bestScore = nil, math.huge
		local list = monstersNear(r, pos, scan)
		if st then
			-- (your fight, not one two halls away)
			local here = {}
			for _, m in list do
				local off = (m.model.PrimaryPart :: BasePart).Position - st.at
				if Vector3.new(off.X, 0, off.Z).Magnitude < 58 and math.abs(off.Y) < 18 then
					table.insert(here, m)
				end
			end
			list = here
			if class == "tanker" then
				local big = mind.biggest(st, r)
				if big then
					return big
				end
			end
		end
		local onlyBoss = true
		local cls_ = Allies.CLASS[class]
		for _, m in list do
			if not m.boss then
				onlyBoss = false
			end
		end
		for _, m in list do
			local mp = (m.model.PrimaryPart :: BasePart).Position
			local d = (mp - pos).Magnitude
			local hp = m.hum.Health / math.max(1, m.hum.MaxHealth)
			local onWeak = weak and (mp - weak.root.Position).Magnitude < 16
			local score = d
			if class == "tanker" then
				-- the boss, and whatever is on the weakest friend
				score = d * 0.5 - (if m.boss then 40 else 0) - (if onWeak then 30 else 0)
			elseif class == "fighter" then
				score = d - (if onWeak then 25 else 0) - (if m.elite then 8 else 0)
			elseif class == "assassin" then
				-- finish the weakest; adds before the boss
				score = hp * 60 + d * 0.4 + (if m.boss and not onlyBoss then 35 else 0)
			elseif class == "ranger" then
				score = hp * 45 + d * 0.3 + (if m.boss and not onlyBoss then 15 else 0)
			elseif class == "mage" then
				local crowd = 0
				for _, o in list do
					if o ~= m and ((o.model.PrimaryPart :: BasePart).Position - mp).Magnitude < 12 then
						crowd += 1
					end
				end
				score = d * 0.3 - crowd * 14 - (if m.boss then 10 else 0)
			else
				score = d - (if onWeak then 20 else 0)
			end
			if Npcs.nav then score+=Npcs.nav.bias(r,m,class,hp,now) end
			score += mind.pack(st, class, m, now)
			-- (one each while there are enough to go round; and what somebody has just thrown up or
			-- stopped is worth jumping on)
			if not m.boss and #list >= 3 then
				local on = 0
				for ally, untilAt in m.engaged or {} do
					if ally ~= r and untilAt > now and not ally.knocked then
						on += 1
					end
				end
				score += if on >= 2 then 70 elseif on == 1 then 16 else 0
			end
			-- (the Tanker has the boss: the others see to what it called up, near you first)
			if m.boss and #list >= 3 and class ~= "tanker" and mind.tank(st) then
				score += if class == "fighter" then 24 else 40
			elseif st and #list >= 3 and class == "healer" then
				score += Vector3.new(mp.X - st.at.X, 0, mp.Z - st.at.Z).Magnitude * 0.8
			end
			if not (cls_.ranged or class == "tanker") and d < 34 and ((m.airUntil or 0) > now or (m.stunUntil or 0) > now) then
				score -= 24
			end
            if score < bestScore then
				best, bestScore = m, score
			end
		end
		return best
	end

	-- ── marked ground: a boss's telegraph this ally is standing in (Dungeon keeps them) ──
	local function dangerAt(r: any, pos: Vector3): Vector3?
		-- (the street's: what a monster or a hostile Hunter has marked on the ground)
		if MonsterAI and MonsterAI.dangerAt then
			local ok, away = pcall(MonsterAI.dangerAt, pos, r.dungeon)
			if ok and away then
				return away
			end
		end
		local Dg = D and D()
		if not (Dg and Dg.dangerAt and r.dungeon) then
			return nil
		end
		local ok, away = pcall(Dg.dangerAt, r.dungeon, pos)
		return if ok then away else nil
	end

	talk = Talk.install({ dangerAt = dangerAt, heldBy = mind.heldBy, pose = mind.pose, face = mind.face })
	Allies.talk = talk

	-- ── revives: a Hunter down in this Gate, or a party member knocked down ──
	local function downedNear(r: any, pos: Vector3): any
		local best, bd = nil, 90
		local Dg = D and D()
		if Dg and Dg.downedNear and r.dungeon then
			local ok, list = pcall(Dg.downedNear, r.dungeon, pos, 90)
			for _, x in (if ok then list else {}) or {} do
				local d = (x.at - pos).Magnitude
				if d < bd then
					best, bd = { kind = "player", player = x.player, at = x.at }, d
				end
			end
		end
		-- (out in the street: a player who lies there)
		if not r.dungeon then
			for _, x in Downed.near(pos, 90) do
				local d = (x.at - pos).Magnitude
				if d < bd then
					best, bd = { kind = "player", player = x.player, at = x.at }, d
				end
			end
		end
		for _, o in Npcs.responders do
			local orr = rootOf(o)
			if o ~= r and o.knocked and o.dungeon == r.dungeon and orr and o.model.Parent then
				local d = (orr.Position - pos).Magnitude
				if d < bd then
					best, bd = { kind = "ally", ally = o, at = orr.Position }, d
				end
			end
		end
		return best
	end
	local function standUp(o: any, share_: number?)
		if not o.knocked then
			return false
		end
		o.knocked = nil
		o.hum.PlatformStand = false
		o.hum.Health = math.max(o.hum.Health, o.hum.MaxHealth * (share_ or Allies.REVIVE_SHARE))
		Downed.drop(o)
		if o.model then
			Downed.raise(o.model)
		end
		local p = rootOf(o)
		if p then
			pcall(fx, "allyUp", { at = v3t(p.Position), name = (o.ally and o.ally.name) or (o.falls and o.falls.name) })
		end
		return true
	end
	-- (a player can help them up too: the ring over them, and a button to hold)
	local function offer(o: any)
		local p = rootOf(o)
		if not p then
			return
		end
		Downed.offer({
			key = o, model = o.model, name = (o.ally or o.falls).name, dungeon = o.dungeon, parent = (o.dungeon and workspace:FindFirstChild("Dungeons")) or o.model.Parent,
			at = p.CFrame.Position - Vector3.new(0, 2.8, 0), total = Allies.KNOCK_FOR, hold = Allies.HOLD,
			late = function()
				-- (nobody came in time)
				if o.knocked and o.hum.Health > 0 then
					o.hum.Health = 0
				end
			end,
			can = function(helper: any): boolean
				local Dg = D and D()
				if not o.dungeon then
					return o.knocked ~= nil and alive(o) and not (Dg and Dg.of(helper))
				end
				local inst = Dg and Dg.of(helper)
				return inst ~= nil and inst.id == o.dungeon and not inst.done and inst.players[helper] == "in" and o.knocked ~= nil and alive(o)
			end,
			done = function(helper: any)
				if standUp(o) then
					local Dg = D and D()
					talk.thanks(o, helper.DisplayName)
					if not o.dungeon then
						if Downed.onHelped then
							pcall(Downed.onHelped, helper, o, (o.ally or o.falls).name)
						end
					elseif Dg and Dg.helpedAlly then
						pcall(Dg.helpedAlly, o, helper)
					end
				end
			end,
		})
	end
	local function doRevive(r: any, t: any)
		local name = (r.ally and r.ally.name) or (r.falls and r.falls.name) or (r.model and r.model.Name) or "A Hunter"
		if t.kind == "player" then
			local Dg = D and D()
			if not Downed.helped(t.player, name, nil, Allies.REVIVE_SHARE) and Dg and Dg.reviveBy then
				pcall(Dg.reviveBy, t.player, name, Allies.REVIVE_SHARE)
			end
		elseif t.ally then
			standUp(t.ally)
		end
	end

	-- ── one ally's turn ──
	local V3 = Vector3.new
	-- (a blow goes where they look)
	local function turnTo(r: any, at: Vector3)
		local root = rootOf(r)
		if root then
			local here = root.Position
			local look = V3(at.X, here.Y, at.Z)
			if (look - here).Magnitude > 0.5 and flat(root.CFrame.LookVector):Dot(flat(look - here)) < 0.97 then
				root.CFrame = CFrame.lookAt(here, look)
			end
		end
	end
	-- who goes to somebody down: a healer if one stands, else the nearest, and only that one
	local function goes(r: any, at: Vector3): boolean
		local best, bs = nil, math.huge
		for _, o in Npcs.responders do
			local orr = rootOf(o)
			if o.kind == "hunter" and o.fighter and orr and o.dungeon == r.dungeon and alive(o) and not o.knocked then
				local d = (orr.Position - at).Magnitude - (if o.class == "healer" then 200 else 0) - (if o.reviving then 20 else 0)
				if d < bs then
					best, bs = o, d
				end
			end
		end
		return best == r
	end
	function Allies.step(r: any, now: number)
		if not alive(r) or r.knocked then
			own.drop(r)
			if r.knocked and now - r.knocked > Allies.KNOCK_FOR and r.hum.Health > 0 then
				-- (nobody came in time)
				Downed.drop(r)
				r.hum.Health = 0
			end
			return
		end
		if Downed.rising(r.model) then
			return -- (getting up)
		end
		local root = rootOf(r)
		if not root then
			return
		end
		local class = classOf(r)
		local cls = Allies.CLASS[class]
		local pos = root.Position
		r.cool = r.cool or 0
		r.skillAt = r.skillAt or (now + math.random() * 2)
		r.ultAt = r.ultAt or (now + Allies.ULT_EVERY * (0.4 + math.random() * 0.4))
		local upT, upSub = upOf(r)
		local moves = upMovesFor(class, math.clamp(r.rank or 1, 1, 6), upSub, upT)
		local st = mind.of(r, now)
		talk.natureOf(r)
		r.beside = if st then st.n else 1
		mind.feel(r, pos, now)
		-- 1. out of marked ground first
		if mind.evade(r, pos, now, dangerAt) then
			return
		end
		-- (both hands full: a charge being held, a ride, up in the air)
		if own.busy(r, now) then
			return
		end
		-- 2. a friend down: somebody goes and helps them up, the others keep what did it busy
		local down = downedNear(r, pos)
		if down and goes(r, down.at) then
			local d = (down.at - pos).Magnitude
			if d > 6 then
				if st and not mind.see(pos, down.at) and mind.follow(st, r, pos, now) then
					return
				end
				mind.go(r, down.at, 30, now)
				r.reviving = nil
			else
				local need = if class == "healer" then Allies.REVIVE_TIME.healer else Allies.REVIVE_TIME.other
				if down.player and L.liftTime then
					need *= L.liftTime(down.player)
				end
				if not r.reviving or r.reviving.key ~= (down.player or down.ally) then
					r.reviving = { key = down.player or down.ally, at = now }
					r.hum:MoveTo(pos)
					turnTo(r, down.at)
					r.model:SetAttribute("DoingAt", workspace:GetServerTimeNow())
					r.model:SetAttribute("Doing", "help")
					r.doing, r.doingUntil = "help", now + need + 0.4
					Downed.helps(down.player or down.ally, (r.ally and r.ally.name) or (r.falls and r.falls.name) or r.model.Name, need)
					pcall(fx, "allyRevive", { at = v3t(pos), to = v3t(down.at), time = need })
				elseif now - r.reviving.at >= need then
					r.reviving = nil
					mind.stop(r)
					doRevive(r, down)
				end
			end
			return
		end
		r.reviving = nil
		-- left behind: back to whoever leads before anything else
		if st and mind.tooFar(st, r, pos, now) then
			if Npcs.nav then
				Npcs.nav.claim(r, nil, now)
			end
			mind.follow(st, r, pos, now)
			return
		end
		-- the friends near, and the worst off of them
		local near = friends(r, pos, 44)
		local weak, weakShare = nil, 1
		for _, f in near do
			local s = share(f)
			if s < weakShare then
				weak, weakShare = f, s
			end
		end
		-- (smarter) a hurt ally that isn't a healer steps back toward a healer or the lead and
		-- catches its breath, once a fight; a Tanker taunts at once when a friend is nearly down
		local mine = r.hum.Health / math.max(1, r.hum.MaxHealth)
		if class ~= "healer" and mine < (if r.temper == "careful" then 0.5 else Allies.LOW) and not r.winded then
			r.winded = now
			r.hum.Health = math.min(r.hum.MaxHealth, r.hum.Health + r.hum.MaxHealth * Allies.SECOND_WIND)
			local back = if st then st.at else r.follow
			for _, f in near do
				if f.ally and f.ally ~= r and f.ally.class == "healer" then
					back = f.root.Position
				end
			end
			if back then
				mind.go(r, back, 28, now)
				r.backUntil = now + 1.2
			end
			pcall(fx, "allyWind", { at = v3t(pos), name = r.ally and r.ally.name })
			return
		end
		if now < (r.backUntil or 0) then
			return
		end
		if class == "tanker" and weak and weakShare < Allies.LOW and now - (r.rescueAt or -1e9) >= Allies.RESCUE_EVERY then
			r.rescueAt = now
			r.skillAt = math.min(r.skillAt, now)
			local wp = weak.root.Position
			for _, m in monstersNear(r, wp, 20) do
				provoked[m] = { responder = r, untilT = now + 5 }
			end
			if (wp - pos).Magnitude > 10 then
				mind.go(r, wp, 28, now)
			end
		end
		-- 3. a healer heals first (somebody under half can't wait for it: it comes two seconds sooner, and
		-- the next one that much later. Between two halls there is time: they mend one after another)
		local room = st and st.inst.rooms and st.inst.rooms[st.inst.at]
		local calm = class == "healer" and (if room then room.state ~= "active" else now - (r.foeAt or -99) > 3)
		if class == "healer" and (now >= r.skillAt or (weak and weakShare < 0.5 and now >= r.skillAt - 2) or (calm and now >= r.skillAt - (r.skillGap or 0) * Allies.CALM)) then
			local early = if calm then 0 else math.max(0, r.skillAt - now)
			-- (one heal for all reaches only this far: whoever needs it most must be among them)
			local wide = weak ~= nil and (weakShare >= 0.5 or (weak.root.Position - pos).Magnitude <= 28)
			local hurtN = 0
			for _, f in near do
				if share(f) < 0.8 and (f.root.Position - pos).Magnitude <= 28 then
					hurtN += 1
				end
			end
			local amount = Allies.HEAL[math.clamp(r.rank or 1, 1, 6)]
			if hurtN >= 2 and wide then
				r.skillGap = cls.skillCd * 1.6
				r.skillAt = now + r.skillGap + early
				local spots = {}
				for _, f in friends(r, pos, 28) do
					if f.kind == "player" then
						healPlayer({ hum = f.hum }, amount * 0.75)
					else
						f.hum.Health = math.min(f.hum.MaxHealth, f.hum.Health + f.hum.MaxHealth * amount * 0.75)
					end
					table.insert(spots, f.root.Position)
				end
				if not (now >= (r.showAt or 0) and own.show(r, moves.T or moves.R, { now = now, class = class, st = st, tp = pos, target = nil })) then
					for _, at in spots do
						pcall(fx, "proc", { kind = "heal", from = v3t(pos), to = v3t(at), at = v3t(at), rank = r.rank, element = "holy" })
					end
				else
					r.showAt = now + 9
				end
				mind.pose(r, "raise")
				return
			elseif weak and weakShare < 0.85 then
				r.skillGap = cls.skillCd
				r.skillAt = now + r.skillGap + early
				if weak.kind == "player" then
					healPlayer({ hum = weak.hum }, amount)
				else
					weak.hum.Health = math.min(weak.hum.MaxHealth, weak.hum.Health + weak.hum.MaxHealth * amount)
				end
				turnTo(r, weak.root.Position)
				local at = weak.root.Position
				if now >= (r.showAt or 0) and own.show(r, moves.Q or moves.T, { now = now, class = class, st = st, tp = at, target = nil }) then
					r.showAt = now + 9
				else
					pcall(fx, "proc", { kind = "heal", from = v3t(pos), to = v3t(at), at = v3t(at), rank = r.rank, element = "holy" })
					mind.pose(r, "push")
				end
				return
			end
		end
		-- (nobody near is badly hurt, but somebody further off is: to them. The heals follow by themselves)
		if class == "healer" and st and weakShare >= 0.5 then
			local far, farShare = nil, 0.5
			for _, f in friends(r, pos, 90) do
				local s = share(f)
				if s < farShare then
					far, farShare = f, s
				end
			end
			if far and mind.see(pos, far.root.Position) then
				mind.go(r, far.root.Position + flat(pos - far.root.Position) * 12, 30, now)
				return
			end
		end
		-- 4. a target
		local scan = if r.dungeon then 70 else 160
		local target = pickTarget(r, pos, scan, weak, now, st)
        if Npcs.nav then Npcs.nav.claim(r,target,now) end
		if not target then
			-- (the fight is over: the next one has its own second wind)
			if r.winded and now - r.winded > 20 then
				r.winded = nil
			end
			mind.eyes(r, nil)
			-- nothing to fight: with whoever leads, and what people do when they wait
			if st then
				local tends = class == "healer" and weak ~= nil and weakShare < 0.85
				if room and room.state ~= "active" and not tends and mind.wayOn(st, r, pos, now) then
					return
				end
				if tends and mind.tend(st, r, pos, weak.root.Position, weak.hum == r.hum, now) then
					return
				end
				if mind.follow(st, r, pos, now) then
					r.rest = nil
				elseif st.still and now - st.still > Mind.STILL then
					mind.rest(st, r, pos, now, room ~= nil and room.state == "active")
				end
			elseif class == "healer" and weak and weak.hum ~= r.hum and weakShare < 1 and (weak.root.Position - pos).Magnitude > 9 then
				r.hum:MoveTo(weak.root.Position + flat(pos - weak.root.Position) * 6)
			elseif r.follow then
				mind.walk(r, r.follow, now)
			end
			return
		end
		r.rest, r.foeAt = nil, now
		mind.stop(r)
		local tp = (target.model.PrimaryPart :: BasePart).Position
		r.used = true
		mind.arms(r, true, now)
		mind.eyes(r, tp)
		if Npcs.nav then
            local hidden,point=Npcs.nav.pursue(r,target,pos,tp,now)
            r.blocked=if hidden then target else nil
            if hidden then
				if point then
					mind.go(r, point, Mind.PACE[class], now)
				elseif st then
					mind.follow(st, r, pos, now)
				else
					r.hum:MoveTo(Npcs.nav.rally(r, pos, now))
				end
                return
            end
        end
        local dist = (tp - pos).Magnitude
		local reach = cls.reach + (target.def.size or 1) * 2
		-- a Tanker takes the biggest one, and takes it back when it looks away
		if class == "tanker" and r.holdOf ~= target then
			r.holdOf, r.holdAt = target, math.min(r.holdAt or 0, now + 0.4) -- (the last one fell: the next is taken soon)
		end
		-- (it shouts across half a hall: the big one comes to it, instead of having you first)
		if class == "tanker" and dist < 36 and now >= (r.holdAt or 0) and mind.heldBy(target, now) ~= r then
			local pv = provoked[target]
			if not (pv and pv.player and pv.untilT > now) then
				r.holdAt = now + 4
				provoked[target] = { responder = r, untilT = now + 5.5 }
				r.holds = (r.holds or 0) + 1
				-- (the next biggest hears it too, unless it is at you already: when the first falls that one is on the
				-- Tanker, and not on its way to you)
				local two = st and mind.biggest(st, r, target)
				local pv2 = two and provoked[two]
				if two and (two.model.PrimaryPart.Position - pos).Magnitude < 36 and not (pv2 and pv2.untilT > now) then
					provoked[two] = { responder = r, untilT = now + 4.5 }
				end
				mind.pose(r, "taunt")
			end
		end
		-- where to stand: AllyMind
		mind.stand(st, r, class, target, tp, pos, reach, weak, now)
		local b = base(r)
		local o: any = {
			now = now, class = class, target = target, tp = tp, pos = pos, dist = dist, st = st, base = b,
			held = mind.heldBy(target, now) == r, low = weakShare < 0.55,
		}
		own.earn(r, if class == "ranger" and summonerOf(r, moves) then "summoner" else class, tp, pos, now)
		-- 5. the ultimate: its class's own big move, every so often, when it's worth it
		if now >= r.ultAt and dist <= math.max(reach, 30) then
			local crowd = monstersNear(r, tp, 16)
			local friendLow, downed = 0, 0
			for _, f in near do
				if share(f) < Allies.LOW then
					friendLow += 1
				end
			end
			if downedNear(r, pos) then
				downed = 1
			end
			local worth = #crowd >= 3 or target.boss or target.elite
			if NpcHunter then
				local bossShare = if target.boss then target.hum.Health / math.max(1, target.hum.MaxHealth) else 1
				local phase = target.boss and target.model and target.model:GetAttribute("Enraged") == true and not r.sawEnrage
				if phase then
					r.sawEnrage = true
				end
				local ok, yes = pcall(NpcHunter.ultNow, {
					role = NpcHunter.roleOf(class, r.sub, moves), crowd = #crowd, boss = target.boss == true, bossShare = bossShare,
					phase = phase, elite = target.elite ~= nil, friendLow = friendLow, downed = downed,
				})
				-- (a boss already down to its last legs, or the fight going badly: now. A long
				-- wait with nothing worth it: use it anyway, on a crowd of two)
				worth = (ok and yes) or (now - r.ultAt > 25 and #crowd >= 2)
			end
			-- (yours lands first, and never two of theirs on top of each other)
			local after = now - ((st and st.leadUlt) or -99)
			worth = worth or (after < 7 and class ~= "healer" and (target.boss or #crowd >= 2))
			if worth and st and (now - (st.ultAt or -99) < 3.2 or now - (st.leadUlt or -99) < 2.2) then
				worth = false
			end
			if worth then
				r.ults = (r.ults or 0) + 1
				if st then
					st.ultAt = now
				end
				turnTo(r, tp)

                r.ultAt = now + Allies.ULT_EVERY
				local spots = {}
				if class == "healer" then
					for _, f in friends(r, pos, 34) do
						if f.kind == "player" then
							healPlayer({ hum = f.hum }, 0.3)
						else
							f.hum.Health = math.min(f.hum.MaxHealth, f.hum.Health + f.hum.MaxHealth * 0.3)
						end
					end
					Allies.reviveNear(pos, 34, 0.5)
				end
				local times = if class == "healer" then 1.5 else 4
				local played = own.ult(r, moves.G, o, times, math.max(1, #crowd))
				if not played then
					for _, m in crowd do
						hit(r, m, b * times, moves.G and moves.G.element)
						table.insert(spots, (m.model.PrimaryPart :: BasePart).Position)
					end
				end
				if class == "tanker" then
					for _, m in monstersNear(r, pos, 30) do
						provoked[m] = { responder = r, untilT = now + 6 }
					end
					r.guardMult, r.guardUntil = 0.4, now + 6
				end
				if not played then
					draw(r, moves.G, pos, tp, spots)
				end
				r.cool = now + cls.cd
				return
			end
		end
		-- 6. a move of its own, every 8 to 12 seconds (AllyMoves): what its skill always dealt, by the
		-- plays its class really has
		if now >= (r.showsTill or 0) and own.cast(r, moves, o) then -- (one that is just showing you something finishes that)
			if class == "tanker" then
				for _, m in monstersNear(r, pos, 26) do
					provoked[m] = { responder = r, untilT = now + 4.5 }
				end
				r.guardMult, r.guardUntil = 0.5, now + 4
			end
			r.cool = now + cls.cd
			return
		end
		-- 7. its blow
		if dist <= reach + 1 and now >= r.cool then
			turnTo(r, tp)
            r.model:SetAttribute("ActionPose","strike") r.model:SetAttribute("ActionAt",workspace:GetServerTimeNow())
			r.cool = now + cls.cd * ((r.arch and r.arch.cd) or 1)
			local amount = b
			if class == "assassin" then
				-- (three cuts and gone for a moment; the first one after it is worth the ones it missed)
				r.strung = (r.strung or 0) + 1
				if r.back then
					r.back = nil
					amount *= 2.3
				end
				if r.strung >= 3 and st then
					r.strung, r.back = 0, true
					r.fadeUntil = now + 0.95
				end
			end
			if class == "assassin" then
				local behind = flat(target.model.PrimaryPart.CFrame.LookVector):Dot(flat(pos - tp)) < -0.3
				amount *= if behind then 1.4 else 1
			end
			hit(r, target, amount, if cls.ranged then (moves.Q and moves.Q.element) else nil)
			own.heard(r, target, amount)
			if cls.ranged then
				pcall(fx, "proc", { kind = "burst", from = v3t(pos + Vector3.new(0, 1.5, 0)), to = v3t(tp), rank = r.rank, element = moves.Q and moves.Q.element })
			else
				pcall(fx, "slash", { from = v3t(pos), to = v3t(tp), rank = target.rank, kind = target.kind })
			end
		end
	end

	-- a blow on an NPC Hunter: its guard, its class's share; a raid's party member is knocked
	-- down instead of killed (and dies only if nobody helps it up in time)
	function Allies.hurt(r: any, amount: number, by: any?): number
		if not alive(r) or r.knocked or amount <= 0 or Downed.rising(r.model) then
			return 0
		end
		amount = own.struck(r, by, amount) -- (a counter, a shell, a plate of its own)
		local cls = Allies.CLASS[classOf(r)]
		local g = if (r.guardUntil or 0) > os.clock() then (r.guardMult or 1) else 1
		local took = amount * (r.takes or cls.takes or 0.5) * g
		local from = by and by.model and rootOf(by)
		return Allies.lose(r, took, from and from.CFrame.Position)
	end
	-- so much Health gone, whatever took it (the colossus and the Monarch strike a whole street at once): who has a
	-- name is knocked down by the last of it
	function Allies.lose(r: any, took: number, from: Vector3?): number
		if not alive(r) or r.knocked or took <= 0 or Downed.rising(r.model) then
			return 0
		end
		if (r.ally or r.falls) and r.hum.Health - took <= 1 then
			r.hum.Health = 1
			r.knocked = os.clock()
			r.hum.PlatformStand = true
			Downed.struck(r.model, from, took / math.max(1, r.hum.MaxHealth))
			Downed.lay(r.model)
			offer(r)
			local p = rootOf(r)
			if p then
				pcall(fx, "allyKnocked", { at = v3t(p.Position), name = (r.ally or r.falls).name })
			end
			return took
		end
		r.hum:TakeDamage(took)
		return took
	end

	-- the move an ally does together with the Hunter they're close to (Dungeon together): it's beside
	-- them at once, and everything in front of the two of them takes it. -> how many
	function Allies.joint(r: any, root: BasePart, more: number?): number
		local p = rootOf(r)
		if not p or not alive(r) or r.knocked then
			return 0
		end
		pcall(function()
			r.model:PivotTo(root.CFrame * CFrame.new(3.5, 0, 0))
		end)
		local from = root.Position
		local target, near = nil, 40
		for _, m in monstersNear(r, from, 40) do
			local d = ((m.model.PrimaryPart :: BasePart).Position - from).Magnitude
			if d < near then
				target, near = m, d
			end
		end
		local at = if target then (target.model.PrimaryPart :: BasePart).Position else from + flat(root.CFrame.LookVector) * 12
		local upT, upSub = upOf(r)
		local moves = upMovesFor(classOf(r), math.clamp(r.rank or 1, 1, 6), upSub, upT)
		local spots, n = {}, 0
		for _, m in monstersNear(r, at, 18) do
			table.insert(spots, (m.model.PrimaryPart :: BasePart).Position)
			hit(r, m, base(r) * 7 * (more or 1), moves.G and moves.G.element)
			n += 1
		end
		if classOf(r) == "healer" then
			for _, f in friends(r, from, 34) do
				if f.kind == "player" then
					healPlayer({ hum = f.hum }, 0.3)
				end
			end
		end
		r.ultAt = os.clock() + Allies.ULT_EVERY
		draw(r, moves.G, from, at, spots)
		return n
	end

	-- knocked party members near a point get up (a healer's revive move, a healer ally's ultimate)
	function Allies.reviveNear(pos: Vector3, radius: number, share_: number?): number
		local n = 0
		for _, o in Npcs.responders do
			local orr = rootOf(o)
			if o.knocked and orr and (orr.Position - pos).Magnitude <= radius and standUp(o, share_) then
				n += 1
			end
		end
		return n
	end

	-- a party member's body for its class and rank
	function Allies.dress(r: any, rank: number, class: string?)
		r.rank = math.clamp(rank, 1, 6)
		r.class = if class and Allies.CLASS[class] then class else nil
		local c = Allies.CLASS[classOf(r)]
		r.takes = c.takes
		-- (the second pass: tougher, and an upgraded one (a Monarch, rarely) much tougher)
		local body = bodyOf(r)
		local out = table.clone(c)
		out.hp = c.hp * Allies.POWER.hp * (body.health or 1)
		if (r.upTier or 0) > 0 then
			r.takes = c.takes * (0.92 ^ r.upTier)
			pcall(function()
				r.hum.WalkSpeed = (r.hum.WalkSpeed or 16) * (body.speed or 1)
			end)
		end
		return out
	end
	-- (the leaderboards, the HUD) an NPC Hunter's upgrade and subclass, rolled once
	function Allies.upgradeOf(r: any): (number, string?)
		return upOf(r)
	end
	return Allies
end

return Allies
