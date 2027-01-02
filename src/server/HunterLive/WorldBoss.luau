--[[
	THE WORLD BOSS (BitLeveling, server): a colossal monster rises at one of the city's
	landmarks every 20-30 minutes (Config.hunterLive.events.worldBoss), for the whole server.
	It is the event director's (server/HunterLive/Events.luau) "worldBoss" kind.

	  RISING   the "cine" worldBoss goes to every Hunter in the city ({ at, look, title, sub,
	           rank, hold }); for the hold (4 s) it climbs out of the street, anchored, and it
	           is not in the city's list of monsters: nothing can touch it, it touches nothing.
	  BODY     an original monster of the kit (Hunter/Monsters: a frost giant, a rock colossus,
	           a stone giant, a cinder golem, an ember wyrm, a sand wyrm) scaled to 30-60 studs
	           (Model:ScaleTo). Hunters' blows find it through a stand-in at the street under it
	           (WorldBossCore), which carries the giant's own Humanoid: every blow, move, curse,
	           burn, parry and kill credit of the live city works on it unchanged.
	  HEALTH   a crowd's fight (Hunter/Scaling.OPEN, WorkKit.fit): five to eight minutes for five
	           Hunters of its rank, less for ten or more, counted again as they come and go; in a
	           High-Danger world (Events E.danger()) all of it times danger.bossHp.
	  BLOWS    its own, all marked on the floor first (fx "telegraph", drawn by client/
	           CombatWorld like a dungeon boss's): a stomp where you stand, a sweep in front of
	           it, a quake down a line, falling rock, a shockwave that leaves the middle safe, and
	           in the last phase a cataclysm. What one takes is a share of THE HUNTER IT LANDS
	           ON's own Health, so an E-rank crowd is never one-shot and an S-rank still feels it;
	           guards, dodges and parries work (a parry exposes it).
	  ROARS    at each new phase (75%, 50%, 25%) and now and then: everything near is staggered, and
	           ADDS come (its own family, at the crowd's rank).
	  MOMENTS  a breath after each new phase's roar, the Hunters round it play one short moment
	           together (server/HunterLive/BossGames, picked by its family): WEAPONS LOCKED,
	           WEAK POINTS round its feet, a RUNE CIRCLE in the street, POWER CRYSTALS. Won, it
	           staggers and is open (or its shield breaks, or the crystals' blast hurts it); lost,
	           it hurts them or grows stronger. Its marked-ground blows wait while one runs.
	  ENDS     when it falls (everyone who took part is paid by their part: XP, money, shards,
	           the Boss bounty's count, the world boss titles) or when its time is up (it sinks
	           back under the street; a small share is paid).
]]

local WorldBoss = {}

-- the colossi (original monsters of the kit, scaled up): kind, scale, name, title, the
-- status its blows leave once it's angry, and a line for each new phase
WorldBoss.ROSTER = {
    {id="vigil",kind="hollow_king",scale=2.3,name="Vigil",title="Monarch of the Empty Throne",status="chill",signature="eclipse",lines={"The crown darkens. Watch the outer ring.","A second ring closes around the throne."}},
    {id="arcflash",kind="storm_wyvern",scale=2.1,name="Arcflash",title="Monarch of Storms",status="stun",signature="fork",lines={"Two lightning fronts split the avenue.","The lightning forks again behind the first strike."}},
    {id="vesper",kind="threehead_hound",scale=2.6,name="Vesper",title="the Furnace Hound",status="burn",signature="trident",lines={"Three jaws open. Stand between the flames.","The center jaw spits a second flame."}},
	{ id = "rimeheart", kind = "frost_giant", scale = 1.6, name = "Rimeheart", title = "the Frost Giant", status = "chill", lines = { "Frost spreads across the street from its feet.", "Its breath turns the air to falling ice." } },
	{ id = "bastion", kind = "colossus", scale = 2, name = "Bastion", title = "the Rock Colossus", status = "stun", lines = { "The runes on its body burn brighter.", "It tears up the road to throw at you." } },
	{ id = "oldcairn", kind = "stone_giant", scale = 1.8, name = "Old Cairn", title = "the Mountain That Walks", status = "stun", lines = { "Boulders break loose from its shoulders.", "The ground shakes with every step it takes." } },
	{ id = "cinderjaw", kind = "magma_golem", scale = 3, name = "Cinderjaw", title = "the Cinder Colossus", status = "burn", lines = { "Its cracks pour out heat.", "The street under it starts to glow." } },
	{ id = "ashmaw", kind = "dragonkin", scale = 2.2, name = "Ashmaw", title = "the Ember Wyrm", status = "burn", lines = { "It spreads its wings over the rooftops.", "Embers rain down on the whole block." } },
	{ id = "hollowcoil", kind = "sand_wyrm", scale = 3, name = "Hollowcoil", title = "the Wyrm Under the Street", status = "stun", lines = { "It coils through the broken road.", "The street buckles in waves around it." } },
    {id="cathedral",kind="sunken_citadel",scale=2.1,name="Salt Cathedral",title="the City Below",status="stun",lines={"The plates of its shell grind together.","A drowned bell sounds beneath the road."}},
    {id="tessera",kind="prism_mother",scale=2.4,name="Tessera",title="the Glass Brood",status="chill",lines={"A web of ice runs between the lamps.","Every shard reflects a different street."}},
    {id="kiln",kind="furnace_train",scale=2.15,name="Kiln",title="the Engine Below",status="burn",lines={"The rails turn white with heat.","The pavement splits beneath its armor."}},
    {id="lastwinter",kind="winter_packlord",scale=2.65,name="Last Winter",title="the Voice of the Pass",status="chill",lines={"The howl bounces off the apartments.","Frost closes over the rooftops."}},
	-- (the high levels: RAID world bosses, too strong to face alone: a lone Hunter's blows
	-- bite much less, RAID_TAKE, so it takes the city together)
	{ id = "stormcrown", kind = "storm_wyvern", scale = 3.2, name = "Stormcrown", title = "the Thunder Wyvern", status = "stun", raid = true, lines = { "Lightning crawls down its wings.", "The sky over the block goes black." } },
	{ id = "winterjarl", kind = "frost_giant_jarl", scale = 1.7, name = "Winterjarl", title = "the Giant King of the North", status = "chill", raid = true, lines = { "Snow falls on the street in the middle of summer.", "Its axe splits the road in two." } },
	{ id = "deepcoil", kind = "abyss_serpent", scale = 2.8, name = "Deepcoil", title = "the Serpent of the River", status = "poison", raid = true, lines = { "River water pours up out of the drains.", "It coils round a whole building." } },
	{ id = "oldmarrow", kind = "bone_drake", scale = 2.6, name = "Old Marrow", title = "the Bone Drake", status = "weaken", lines = { "The wind howls through its empty ribs.", "Gray fire drips from its jaws." } },
}
-- a RAID world boss: what a blow bites by how many Hunters are fighting it (1, 2, 3, 4 or more)
WorldBoss.RAID_TAKE = { 0.35, 0.55, 0.75, 1 }

-- its blows: the shape on the floor, how long it shows, and what share of the Health of the
-- Hunter it lands on it takes (before their guard and toughness)
WorldBoss.MOVES = {
	stomp = { shape = "circle", radius = 14, after = 1.3, share = 0.26 },
	sweep = { shape = "cone", radius = 44, angle = 120, after = 1.15, share = 0.24 },
	quake = { shape = "line", length = 95, width = 12, after = 1.25, share = 0.3, status = "stun" },
	rockfall = { shape = "circle", radius = 9, after = 1.2, share = 0.18 },
	shockwave = { shape = "ring", radius = 60, inner = 18, after = 1.6, share = 0.3 },
	cataclysm = { shape = "line", length = 130, width = 12, after = 1.5, share = 0.32 },
}
WorldBoss.PHASES = { 0.75, 0.5, 0.25 } -- the next phase starts below these shares of its Health

local Entrances = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("BossEntrances")) :: any
local function serverNow(): number
	local ok, t = pcall(function()
		return workspace:GetServerTimeNow()
	end)
	return if ok then t else os.clock()
end

local function v3t(v: Vector3): { number }
	return { math.floor(v.X * 10 + 0.5) / 10, math.floor(v.Y * 10 + 0.5) / 10, math.floor(v.Z * 10 + 0.5) / 10 }
end
local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end
local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function yawTo(d: Vector3): number
	return math.atan2(-d.X, -d.Z)
end
-- the lowest and highest point of what a model shows
local function extents(model: Model): (number, number)
	local lo, hi = math.huge, -math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local h = p.Size / 2
			local cf = p.CFrame
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local y = (cf * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)).Y
						lo = math.min(lo, y)
						hi = math.max(hi, y)
					end
				end
			end
		end
	end
	if lo == math.huge then
		return 0, 10
	end
	return lo, hi
end
WorldBoss.extents = extents

-- is a point inside a marked shape (flat)?
local function inside(shape: string, at: Vector3, o: any, pos: Vector3): boolean
	local off = Vector3.new(pos.X - at.X, 0, pos.Z - at.Z)
	if shape == "circle" then
		return off.Magnitude <= o.radius
	elseif shape == "ring" then
		return off.Magnitude <= o.radius and off.Magnitude >= (o.inner or 0)
	elseif shape == "line" then
		local along = off:Dot(o.dir)
		local across = (off - o.dir * along).Magnitude
		return along >= 0 and along <= o.length and across <= o.width / 2
	elseif shape == "cone" then
		return off.Magnitude <= o.radius and (off.Magnitude < 2 or off.Unit:Dot(o.dir) >= math.cos(math.rad((o.angle or 60) / 2)))
	end
	return false
end
WorldBoss.inside = inside

function WorldBoss.kind(E: any, L: any): any
	local S, Npcs, Map = L.S, L.Npcs, L.Map
	local Monsters = Npcs.Monsters
	local cfg = E.cfg.worldBoss
	local RANK_DMG = L.RANK_DMG or { 14, 26, 50, 95, 170, 380 }
	local rng = Random.new(os.time() % 100000 + 101)
	local teleSerial = 0
	local K: any = {}
	-- (each world boss in a look of its own over its kind: Hunter/BossLooks, "wb_" .. its id)
	local BossLooks: any = nil
	pcall(function()
		BossLooks = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):FindFirstChild("BossLooks"))
	end)
	-- (each new phase brings a moment for the Hunters round it: server/HunterLive/BossGames)
	local BossGames: any = L.BossGames
	if not BossGames then
		pcall(function()
			BossGames = require(script.Parent:WaitForChild("BossGames"))
		end)
	end
	K.BossGames = BossGames

	local function bossPos(ev: any): Vector3
		local r = ev.root
		return if r and not E.gone(r) then r.Position else ev.home
	end
	local function placeAt(ev: any, feetY: number)
		local cf = CFrame.new(ev.home.X, feetY + ev.rootUp, ev.home.Z) * CFrame.Angles(0, ev.yaw, 0)
		pcall(function()
			ev.model:PivotTo(cf)
		end)
	end
	local function face(ev: any, there: Vector3)
		local r = ev.root
		if r and not E.gone(r) then
			local d = Vector3.new(there.X - r.Position.X, 0, there.Z - r.Position.Z)
			if d.Magnitude > 1 then
				ev.yaw = yawTo(d.Unit)
				pcall(function()
					r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, ev.yaw, 0)
				end)
			end
		end
	end
	local function setAttr(ev: any, name: string, value: any)
		pcall(function()
			ev.model:SetAttribute(name, value)
		end)
	end
	-- what comes with it: its own family at the crowd's rank (or the rank's first kind)
	local function addKind(ev: any): string
		local d0 = Monsters.DEFS[ev.boss.kind]
		local best, br = nil, -1
		for _, id in (d0 and Monsters.FAMILIES[d0.family]) or {} do
			local d = Monsters.DEFS[id]
			if d.rank <= ev.addRank and d.rank > br and id ~= ev.boss.kind then
				best, br = id, d.rank
			end
		end
		if best and br >= ev.addRank - 1 then
			return best
		end
		return Monsters.KINDS[ev.addRank][1]
	end
	local function spawnAdds(ev: any, n: number)
		local live = E.alive(ev.monsters)
		n = math.min(n, 8 - live)
		if n <= 0 then
			return
		end
		local kind = addKind(ev)
		local here = bossPos(ev)
		-- (they stand by it as one pack: turns, and their family's way. It is their leader, they get no other)
		ev.guards = ev.guards or Npcs.streetPack(nil, true)
		for k = 1, n do
			local a = (k / n) * math.pi * 2 + rng:NextNumber() * 0.5
			local at = Vector3.new(here.X + math.cos(a) * 28, ev.floorY, here.Z + math.sin(a) * 28)
			local m = Npcs.spawnMonster(ev.addRank, at, ev.incident, kind, true)
			m.formation = ev.guards
			E.trackMonster(ev, m)
		end
	end

	-- a blow that's coming: marked on the floor, then it lands on whoever is still in it
	local function telegraph(ev: any, shape: string, at: Vector3, o: any, after: number, share: number, status: string?)
		teleSerial += 1
		local id = 6000000 + teleSerial
		local ground = Vector3.new(at.X, ev.floorY, at.Z)
		local msg: any = { fx = "telegraph", id = id, shape = shape, at = v3t(ground), time = after, source = "boss", radius = o.radius, length = o.length, width = o.width, angle = o.angle, inner = o.inner }
		if o.dir then
			msg.dir = { o.dir.X, 0, o.dir.Z }
		end
		for _, p in E.near(ev.home, 420) do
			E.send(p, msg)
		end
		-- (marked for the NPC Hunters on the Hunters' side too: they step out of it)
		pcall(function()
			local Z = Npcs.MonsterAI and Npcs.MonsterAI.zones
			if Z then
				local zs = if shape == "cone" then "cone" elseif shape == "line" then "line" else "circle"
				table.insert(Z, { shape = zs, at = ground, r = if shape == "line" then (o.width or 10) / 2 else (o.radius or 12), dir = o.dir and Vector3.new(o.dir.X, 0, o.dir.Z), len = o.length or o.radius, angle = (o.angle or 90) / 2, untilT = os.clock() + after + 0.1 })
			end
		end)
		task.delay(after, function()
			local hit = false
			if ev.state == "running" and ev.active then
				local now = os.clock()
				local mult = (1.22 + 0.19 * (ev.phase - 1)) * (if (ev.proxy.weakUntil or 0) > now then (ev.proxy.weakMult or 1) else 1) * (ev.gameBuff or 1)
				for _, p in E.cityPlayers() do
					local r = E.rootOf(p)
					local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					if r and h and h.Health > 0 and inside(shape, ground, o, r.Position) and not (o.struck and o.struck[p]) then
                        if o.struck then o.struck[p]=true end
						local took = L.strikePlayer(ev.proxy, p, h.MaxHealth * share * mult * (if ev.proxy.open then ev.proxy.open.ease else 1))
						if took > 0 then
							hit = true
							if status and L.applyStatus then
								pcall(L.applyStatus, p, status, took)
							end
						end
					end
				end
				-- (anyone else caught in it: a civilian is knocked flat, a Hunter of the
				-- Association takes the blow)
				for _, c in Npcs.civilians do
					local cr = c.model.PrimaryPart
					if cr and c.state ~= "down" and c.state ~= "shelter" and inside(shape, ground, o, cr.Position) then
						Npcs.knockDown(c)
					end
				end
				for _, r in Npcs.responders do
					local rr = r.model.PrimaryPart
					if rr and r.kind == "hunter" and r.hum.Health > 0 and inside(shape, ground, o, rr.Position) then
						if Npcs.loses then Npcs.loses(r, r.hum.MaxHealth * share, ground) else r.hum:TakeDamage(r.hum.MaxHealth * share) end
					end
				end
				if hit then
					setAttr(ev, "Attacking", (ev.model:GetAttribute("Attacking") or 0) + 1)
				end
			end
			for _, p in E.near(ev.home, 420) do
				E.send(p, { fx = "telegraphEnd", id = id, hit = hit, motion=if o.score then "overture" else nil,score=o.score,beat=o.beat,shape=shape,angle=o.angle,at=msg.at,dir=msg.dir,length=o.length,radius=o.radius,inner=o.inner })
			end
		end)
		return id
	end
	K.telegraph = telegraph

	-- a roar: everything near is staggered, the street panics, and (often) its kin come
	local function roar(ev: any, stun: boolean)
		local here = bossPos(ev)
		E.liveFx(E.near(ev.home, 600), { kind = "roar", at = v3t(here), radius = 45 })
		setAttr(ev, "Casting", "roar")
		task.delay(1.2, function()
			setAttr(ev, "Casting", nil)
		end)
		if stun and L.applyStatus then
			for _, p in E.near(here, 40) do
				pcall(L.applyStatus, p, "stun", 0)
			end
		end
		Npcs.react(ev.home, 220, Map.shelters, Map.waypoints)
	end
	K.roar = roar

	-- one of its moves, at one of the Hunters near it
	local function pattern(ev: any, now: number)
		local here = bossPos(ev)
		local targets = E.near(here, 200)
		if #targets == 0 then
			return
		end
		local t = targets[rng:NextInteger(1, #targets)]
		local tr = E.rootOf(t)
		if not tr then
			return
		end
		local there = tr.Position
		local dir = flat(there - here)
		face(ev, there)
		local phase = ev.phase
        ev.scoreBeat=(ev.scoreBeat or 0)+1
        if ev.score and ev.scoreBeat%3==1 then
            local score=ev.score
            if phase>=2 then
                ev.reprise=not ev.reprise
                if ev.reprise then score=require(script.Parent.EncounterScore).encore(score) end
            end
            setAttr(ev,"Dance",score.script)
            setAttr(ev,"BossImpact",workspace:GetServerTimeNow()+score.speed)
            setAttr(ev,"BossMotion","overture")
            setAttr(ev,"MoveLen",score.speed)
            setAttr(ev,"Charging",({"stomp","quake","stomp","sweep","rockfall","shockwave","sweep","cataclysm"})[score.form])
            for _,p in targets do E.send(p,{fx="overture",at=v3t(here),score=score}) end
            require(script.Parent.EncounterScore).perform(score,here,there,dir,function()
                if not ev.active or ev.state~="running" or not ev.hum or ev.hum.Health<=0 then return nil end
                local far=nil
                for _,p in E.near(here,115) do
                    local other=E.rootOf(p)
                    if other and (not far or (other.Position-here).Magnitude>(far-here).Magnitude) then far=other.Position end
                end
                local r=E.rootOf(t)
                return if r then r.Position else there,if r then r.AssemblyLinearVelocity*Vector3.new(1,0,1) else Vector3.zero,far
            end,function(shape,at,o,delay)
                o.score=score
                telegraph(ev,shape,at,o,delay,.155,nil)
            end)
            task.delay(score.speed+.5,function() if ev.model and ev.model.Parent then setAttr(ev,"Charging",nil) end end)
            ev.nextMove=now+4.2
            return
        end
        local pool = { "stomp", "sweep", "quake", "rockfall" }
		if phase >= 2 then
			table.insert(pool, "shockwave")
			table.insert(pool, "adds")
		end
		if phase >= 3 then
			table.insert(pool, "cataclysm")
			table.insert(pool, "undertide")
		end
		if ev.boss.signature then
            table.insert(pool,ev.boss.signature)
        end
        local pick = if ev.boss.signature and ev.signaturePhase~=phase then ev.boss.signature else pool[rng:NextInteger(1,#pool)]
        ev.signaturePhase=phase
		if pick == ev.lastMove then
			pick = pool[(table.find(pool, pick) :: number % #pool) + 1]
		end
		ev.lastMove = pick
		local M = WorldBoss.MOVES
		local speed = math.max(0.75, 1 - 0.1 * (phase - 1))
		local angry = if phase >= 2 then ev.boss.status else nil
		-- (how long its wind-up lasts: as long as the marks on the ground, so its blow lands with them)
		setAttr(ev, "MoveLen", if pick == "adds" then 1 elseif pick == "rockfall" then (M.rockfall.after + 0.25) * speed else ((M[pick] and M[pick].after) or 1) * speed)
		setAttr(ev, "Charging", pick)
		local function calm(after: number)
			task.delay(after, function()
				setAttr(ev, "Charging", nil)
			end)
		end
		if pick=="eclipse" then
            for ring=1,(if phase>=3 then 2 else 1) do
                local count=if ring==1 then 8 else 5
                local radius=if ring==1 then 26 else 14
                for i=1,count do
                    local a=i*math.pi*2/count+ring*.32
                    telegraph(ev,"circle",here+Vector3.new(math.cos(a),0,math.sin(a))*radius,{radius=7},1.6+.75*(ring-1),.2,angry)
                end
            end
            calm(2.4)
        elseif pick=="fork" then
            for i=-1,1 do
                local v=CFrame.Angles(0,i*.53,0):VectorToWorldSpace(dir)
                telegraph(ev,"line",here,{length=78,width=6,dir=v},1.35+math.abs(i)*.45,.19,angry)
            end
            if phase>=3 then telegraph(ev,"circle",there,{radius=11},2.4,.15,angry) end
            calm(2.45)
        elseif pick=="trident" then
            for i=-1,1 do
                local v=CFrame.Angles(0,i*.91,0):VectorToWorldSpace(dir)
                telegraph(ev,"cone",here,{radius=54,angle=28,dir=v},1.65,.21,angry)
            end
            if phase>=3 then telegraph(ev,"line",here,{length=68,width=8,dir=dir},2.5,.18,angry) end
            calm(2.55)
        elseif pick=="undertide" then
			-- Retreat from the first pulse, then cross back into the clear centre.
			telegraph(ev,"circle",here,{radius=24},1.35,.23,angry)
			task.delay(1.4,function()
				if ev.active and ev.state=="running" and ev.hum.Health>0 and not ev.game then
					telegraph(ev,"ring",here,{inner=20,radius=57},1.4,.22,angry)
				end
			end)
			calm(2.8)
		elseif pick == "stomp" then
			local o = M.stomp
			telegraph(ev, "circle", there, { radius = o.radius + 2 * phase }, o.after * speed, o.share, angry)
			calm(o.after * speed)
		elseif pick == "sweep" then
			local o = M.sweep
			telegraph(ev, "cone", here, { radius = o.radius, angle = o.angle, dir = dir }, o.after * speed, o.share, angry)
			calm(o.after * speed)
		elseif pick == "quake" then
			local o = M.quake
			telegraph(ev, "line", here, { length = o.length, width = o.width, dir = dir }, o.after * speed, o.share, o.status)
			calm(o.after * speed)
		elseif pick == "rockfall" then
			local o = M.rockfall
			for k = 1, 3 + phase do
				local p = targets[((k - 1) % #targets) + 1]
				local r = E.rootOf(p)
				if r then
					local spot = r.Position + Vector3.new(rng:NextNumber(-16, 16), 0, rng:NextNumber(-16, 16))
					telegraph(ev, "circle", spot, { radius = o.radius }, (o.after + k * 0.25) * speed, o.share, angry)
				end
			end
			calm(o.after * speed + 1)
		elseif pick == "shockwave" then
			local o = M.shockwave
			telegraph(ev, "ring", here, { radius = o.radius, inner = o.inner }, o.after * speed, o.share, angry)
			calm(o.after * speed)
		elseif pick == "cataclysm" then
			local o = M.cataclysm
			local perp = Vector3.new(-dir.Z, 0, dir.X)
			telegraph(ev, "line", here - dir * o.length / 2, { length = o.length, width = o.width, dir = dir }, o.after * speed, o.share, angry)
			telegraph(ev, "line", here - perp * o.length / 2, { length = o.length, width = o.width, dir = perp }, o.after * speed, o.share, angry)
			telegraph(ev, "circle", there, { radius = 12 }, (o.after + 0.6) * speed, M.stomp.share, angry)
			calm(o.after * speed + 0.6)
		elseif pick == "adds" then
			roar(ev, false)
			spawnAdds(ev, math.clamp(1 + #E.cityPlayers(), 2, 4))
			calm(1)
		end
		ev.nextMove = now + (if pick=="undertide" then 3.4 else math.max(1.95,4.15-.8*phase))
	end
	K.pattern = pattern

	-- ── the event ──
	function K.start(ev: any, opts: any)
		local now = os.clock()
		-- which one (one the kit has), and where (a landmark no Gate stands on)
		local roster = {}
		for _, b in WorldBoss.ROSTER do
			if Monsters.DEFS[b.kind] and (opts.boss == nil or opts.boss == b.id) then
				table.insert(roster, b)
			end
		end
		if #roster == 0 then
			error("no world boss the kit can build")
		end
		local pick = roster[rng:NextInteger(1, #roster)]
		local spots = E.landmarks()
		local spot = if typeof(opts.at) == "Vector3" then { label = opts.label or "the city", pos = opts.at } else nil
		if not spot then
			local free = {}
			for _, s in spots do
				local clear = true
				for _, inc in L.incidents do
					if flatDist(inc.pos, s.pos) < 60 then
						clear = false
					end
				end
				if clear then
					table.insert(free, s)
				end
			end
			local list = if #free > 0 then free else spots
			spot = list[rng:NextInteger(1, #list)]
		end
		if not spot then
			error("nowhere for it to rise")
		end
		ev.enchanted = rng:NextNumber()<0.25
        if ev.enchanted then
            pick = table.clone(pick)
            pick.name = "Stormbound "..pick.name
            pick.title = "a storm in its bones"
        end
        ev.boss = pick
		ev.home = spot.pos
		ev.label = spot.label
		ev.floorY = spot.pos.Y
		ev.at = spot.pos
		ev.title = string.upper(pick.name)
		ev.sub = string.format("%s, at %s", pick.title, spot.label)
		ev.objective = "It's rising. Get ready."
		ev.presence = 160
		ev.phase, ev.phases = 1, 1 + #WorldBoss.PHASES
		ev.holdUntil = now + cfg.hold
		ev.endsAt = ev.holdUntil + cfg.maxSeconds
		local city = E.cityPlayers()
		ev.addRank = E.crowdRank(city)
		-- facing the crowd
		local c, n = Vector3.zero, 0
		for _, p in city do
			local r = E.rootOf(p)
			if r then
				c += r.Position
				n += 1
			end
		end
		ev.yaw = if n > 0 then yawTo(flat(c / n - ev.home)) else rng:NextNumber(0, math.pi * 2)
		-- the body: its own (Hunter/Colossi, moved by client/ColossusAnim), or the kit's monster
		-- in its look (Hunter/BossLooks), scaled up to a colossus
		local own = Monsters.COLOSSI ~= nil and Monsters.COLOSSI.BODY[pick.id] ~= nil
		local model, hum = Monsters.build(pick.kind, if own then pick.id else nil)
		model.Name = pick.name
		local hip = hum.HipHeight
		local scaled = pcall(function()
			model:ScaleTo(pick.scale)
		end)
		-- (its legs carry the new height: if the scaling left the hip where it was, it's set here)
		if scaled and math.abs(hum.HipHeight - hip) < 1e-3 then
			hum.HipHeight = hip * pick.scale
		end
		if BossLooks and not own then
			pcall(BossLooks.apply, model, "wb_" .. tostring(pick.id), { rank = ev.rank })
		end
		local lo, hi = extents(model)
		local root = model.PrimaryPart :: BasePart
		ev.height = hi - lo
		ev.rootUp = root.Position.Y - lo
		root.Anchored = true
		model:SetAttribute("Boss", true)
		model:SetAttribute("BossName", pick.name)
		model:SetAttribute("WorldBoss", true)
        if pick.signature then
            local tint=({fork=Color3.fromRGB(90,198,255),eclipse=Color3.fromRGB(188,129,255),trident=Color3.fromRGB(255,111,53)})[pick.signature]
            local glow=Instance.new("PointLight",root)
            glow.Color=tint glow.Range=30 glow.Brightness=1.6
            local embers=Instance.new("ParticleEmitter",root)
            embers.Color=ColorSequence.new(tint,Color3.new(1,1,1))
            embers.Texture="rbxasset://textures/particles/sparkles_main.dds"
            embers.Rate=15 embers.Speed=NumberRange.new(4,10) embers.Lifetime=NumberRange.new(.6,1.35)
            embers.SpreadAngle=Vector2.new(65,65) embers.LightEmission=.85
            embers.Size=NumberSequence.new(.68,0)
        end
		model:SetAttribute("LiveEvent", ev.id)
		model:SetAttribute("Rank", ev.rank)
		-- (what client/ColossusAnim reads: rising out of the street, and which phase it is in)
		model:SetAttribute("Rising", true)
		model:SetAttribute("Phase", 1)
		hum.DisplayName = pick.name
        if ev.enchanted then
            local aura=Instance.new("Highlight")
            aura.FillColor=Color3.fromRGB(104,86,184)
            aura.OutlineColor=Color3.fromRGB(164,192,237)
            aura.FillTransparency=.82
            aura.DepthMode=Enum.HighlightDepthMode.Occluded
            aura.Parent=model
            game:GetService("TweenService"):Create(aura,TweenInfo.new(1.3,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{FillTransparency=.56}):Play()
        end
		hum.WalkSpeed = 0
		pcall(function()
			hum.NameDisplayDistance = 500
			hum.HealthDisplayDistance = 500
		end)
		ev.model, ev.hum, ev.root = model, hum, root
        ev.score=require(script.Parent.EncounterScore).bind(model,pick.id,pick.kind,ev.rank,nil)
		placeAt(ev, ev.floorY - ev.height - 1)
		model.Parent = Npcs.folder
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
		table.insert(ev.parts, model)
		-- what Hunters' blows find: a stand-in at the street under it, with its Humanoid
		local coreModel = Instance.new("Model")
		coreModel.Name = "WorldBossCore"
		local core = Instance.new("Part")
		core.Name = "Core"
		core.Anchored = true
		core.CanCollide = false
		core.CanQuery = false
		core.CanTouch = false
		core.Transparency = 1
		core.Size = Vector3.new(4, 6, 4)
		core.CFrame = CFrame.new(ev.home.X, ev.floorY + 3, ev.home.Z)
		core.Parent = coreModel
		coreModel.PrimaryPart = core
		coreModel:SetAttribute("LiveEvent", ev.id)
		coreModel.Parent = Npcs.folder
		table.insert(ev.parts, coreModel)
		ev.core = core
		local def = Monsters.DEFS[pick.kind]
		local size = math.clamp(ev.height / 5.5, 5, 10)
		ev.proxy = {
			model = coreModel, hum = hum, rank = ev.rank, kind = pick.kind, incident = ev.incident, eventId = ev.id,
			boss = true, worldBoss = true, cool = 0, busyUntil = math.huge, home = ev.home,
			def = { name = pick.name, family = def.family, size = size, dmg = RANK_DMG[ev.rank], speed = cfg.speed or 9, reach = 5 + size * 2, aggro = 200, sp = {}, beh = "brute", cd = 2, range = 0 },
		}
		-- (a RAID world boss: too strong to face alone; the more Hunters near, the more a blow bites)
		if pick.raid then
			ev.raid = true
			ev.proxy.raidBoss = true
			ev.proxy.guard = function(_m: any, amount: number): (number, boolean?)
				local n = #E.near(ev.home, 160)
				return amount * WorldBoss.RAID_TAKE[math.clamp(n, 1, #WorldBoss.RAID_TAKE)], nil
			end
		end
		-- the cutscene: everyone in the city
		local look = ev.home + Vector3.new(0, math.max(10, ev.height * 0.75), 0)
		-- (the model carries Boss and the kit's Kind, so the camera frames it; scale for when it can't)
		E.cine(E.near(ev.home, 420), { kind = "worldBoss", kind2 = "worldBoss", id = "wb_" .. pick.id, tone = pick.status, body=ev.model, score=ev.score, at = v3t(ev.home), look = v3t(look), title = pick.name, sub = ev.sub, rank = ev.rank, hold = cfg.hold, scale = pick.scale, rise = { t0 = serverNow(), tall = ev.height, up = ev.rootUp } })
		Npcs.react(ev.home, 260, Map.shelters, Map.waypoints)
		ev.startText = string.format("WORLD BOSS: %s, %s, is rising at %s. Every Hunter in the city, bring it down together!", pick.name, pick.title, spot.label)
		if pick.raid then
			ev.startText ..= " It's a RAID boss: too strong to face alone."
		end
	end

	-- ── BOSS MOMENTS (server/HunterLive/BossGames): each new phase, the Hunters round it play one ──
	-- (its marked-ground blows wait while it runs; what winning or losing does is applied here)
	local function gameSend(ev: any, msg: any)
		for _, p in E.near(ev.home, 420) do
			E.send(p, msg)
		end
	end
	local function gameKeyOf(v: any): string
		return table.concat({ tostring(v.progress), tostring(v.need), tostring(v.round), tostring(v.watching), tostring(v.wrong) }, "|")
	end
	local function tellGame(ev: any, now: number)
		local v = BossGames.view(ev.game, now)
		ev.gameKey, ev.gameToldAt = gameKeyOf(v), now
		gameSend(ev, { fx = "bossGame", game = v, world = true })
	end
	local function shieldGuard(m: any, amount: number): (number, boolean?)
		if m.gameShield then
			return amount * 0.2, true
		end
		return amount, nil
	end
	local function startGame(ev: any, now: number)
		local here = bossPos(ev)
		local players = {}
		for _, p in E.near(here, 160) do
			local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then
				table.insert(players, p)
			end
		end
		if #players == 0 or not ev.root then
			return
		end
		local folder = Instance.new("Folder")
		folder.Name = "BossGame"
		folder.Parent = Npcs.folder
		table.insert(ev.parts, folder)
		local ok, g = pcall(BossGames.start, {
			def = { name = tostring(ev.boss.name) .. ", " .. tostring(ev.boss.title or ""), monster = ev.boss.kind },
			id = ev.boss.kind,
			phase = ev.phase,
			root = ev.root,
			center = Vector3.new(here.X, ev.floorY, here.Z),
			floorY = ev.floorY,
			span = 60,
			players = players,
			now = now,
			parent = folder,
			seed = (tonumber(ev.id) or 1) * 17 + ev.phase,
			pointRadius = math.clamp((ev.height or 30) * 0.22, 6, 16),
			pointLift = 4,
			mend = function(share: number)
				local hum = ev.hum
				if hum and hum.Health > 0 then
					hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * share)
				end
			end,
		})
		if not ok or not g then
			return
		end
		ev.game = g
		if g.kind == "struggle" then
			-- (locked with it: it stands its ground till the moment is over)
			g.speedWas = ev.hum.WalkSpeed
			ev.hum.WalkSpeed = 0
		elseif g.kind == "runes" then
			ev.proxy.gameShield = true
			g.guardWas = ev.proxy.guard
			ev.proxy.guard = shieldGuard
			setAttr(ev, "Shield", 1)
		end
		ev.nextMove = math.max(ev.nextMove or 0, g.endAt + 1.5)
		tellGame(ev, now)
	end
	local function endGame(ev: any, res: any, now: number)
		local g = ev.game
		ev.game = nil
		if not g then
			return
		end
		local e = BossGames.effects(g, res)
		local hum = ev.hum
		if g.speedWas and hum then
			hum.WalkSpeed = if g.speedWas > 0 then g.speedWas else ev.proxy.def.speed
		end
		if e.shieldOff or g.kind == "runes" then
			ev.proxy.gameShield = nil
			if ev.proxy.guard == shieldGuard then
				ev.proxy.guard = g.guardWas
			end
			setAttr(ev, "Shield", nil)
		end
		if hum and hum.Health > 0 then
			if e.stagger then
				local was = hum.WalkSpeed
				hum.WalkSpeed = 0
				task.delay(e.stagger, function()
					if ev.active and hum.Health > 0 and hum.WalkSpeed == 0 then
						hum.WalkSpeed = if was > 0 then was else ev.proxy.def.speed
					end
				end)
				ev.nextMove = math.max(ev.nextMove or 0, now + e.stagger + 1)
				gameSend(ev, { fx = "stagger", at = v3t(bossPos(ev)) })
			end
			if e.expose then
				ev.proxy.exposeMult, ev.proxy.exposedUntil = e.expose, now + (e.exposeFor or 6)
			end
			if e.burst then
				hum.Health = math.max(1, hum.Health - hum.MaxHealth * e.burst)
			end
			if e.heal then
				hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * e.heal)
			end
			if e.buff then
				ev.gameBuff = (ev.gameBuff or 1) * e.buff
			end
			if e.hurt then
				for _, p in g.players do
					local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					if h and h.Health > 0 then
						pcall(L.strikePlayer, ev.proxy, p, h.MaxHealth * e.hurt)
					end
				end
			end
		end
		BossGames.stop(g)
		ev.gameLast = { kind = g.kind, won = e.won == true, timedOut = res and res.timedOut or nil, at = now }
		gameSend(ev, { fx = "bossGame", game = false, world = true, result = { kind = g.kind, won = e.won == true, line = e.line } })
	end
	local function stepGame(ev: any, now: number)
		local g = ev.game
		if not g then
			if ev.gameAt and now >= ev.gameAt then
				ev.gameAt = nil
				startGame(ev, now)
			end
			return
		end
		local where = {}
		for _, p in g.players do
			local r = E.rootOf(p)
			if r then
				where[p] = r.Position
			end
		end
		local res = BossGames.step(g, now, where)
		if res then
			endGame(ev, res, now)
			return
		end
		local v = BossGames.view(g, now)
		local key = gameKeyOf(v)
		local since = now - (ev.gameToldAt or 0)
		if key ~= ev.gameKey and (BossGames.urgent(ev.gameKey, key) or since >= BossGames.TELL_EVERY) or since >= 1 then
			tellGame(ev, now)
		end
	end
	K.stepGame = stepGame
	function K.gameTap(ev: any, player: Player, now: number): boolean
		return ev.game ~= nil and BossGames.tap(ev.game, player, now)
	end
	function K.gameHit(ev: any, player: Player, pos: Vector3, heavy: boolean?, now: number): boolean
		local g = ev.game
		if not g then
			return false
		end
		local hit = BossGames.hit(g, player, pos, heavy, now)
		if hit then
			if g.flash and g.flash.t == now then
				gameSend(ev, { fx = "gameHit", at = v3t(g.flash.at), kind = g.kind })
			end
			tellGame(ev, now)
		end
		return hit
	end

	-- risen: it can fight, and be fought
	local function activate(ev: any, now: number)
		placeAt(ev, ev.floorY)
		setAttr(ev, "Rising", nil)
		ev.root.Anchored = false
		pcall(function()
			ev.root:SetNetworkOwner(nil) -- (the server walks it, not whoever stands nearest)
		end)
		ev.hum.WalkSpeed = ev.proxy.def.speed
		-- (High-Danger: it rises with more Health; Events.DEFAULTS.danger.bossHp. An ENCHANTED one too)
		ev.dangerHp = 1
		local dz = E.danger and E.danger()
		if dz and tonumber(dz.bossHp) then
			ev.dangerHp = tonumber(dz.bossHp) :: number
		end
		-- (a crowd's fight: by how many start it, and then it stays as it is)
		require(script.Parent.WorkKit).fit(L, ev.proxy, { rank = ev.rank, near = E.near(ev.home, 220), times = ev.dangerHp * (if ev.enchanted then 1.3 else 1) * cfg.hpPerDmg / 700 })
		ev.maxHp = ev.hum.MaxHealth
		table.insert(Npcs.monsters, ev.proxy)
		-- (the Association sends a squad of its own at the boss's rank: a tank, a healer and a
		-- fighter, each with its class's real moves (server/HunterLive/NpcHunters). They hold it
		-- and keep the crowd standing; the Hunters bring it down: server/HunterLive/Allies)
		if Npcs.hunters and not ev.squad then
			local ok, list = pcall(Npcs.hunters.squad, math.clamp(ev.rank or 4, 3, 6), 3, Vector3.new(ev.home.X, ev.floorY + 3, ev.home.Z) + Vector3.new(0, 0, 60), { tag = "worldboss" })
			if ok then
				ev.squad = list
			end
		end
		ev.active = true
		ev.nextMove = now + 2.5
		ev.nextRoar = now + math.max(12,21-ev.phase*2)
		ev.nextWalk = now
		ev.objective = "Bring it down together. Get out of the marked ground."
		roar(ev, false)
	end

	function K.step(ev: any, now: number)
		E.sweep(ev)
		if not ev.active then
			-- climbing out of the street
			local f = math.clamp((now - ev.t0) / math.max(0.1, cfg.hold), 0, 1)
			placeAt(ev, ev.floorY - (ev.height + 1) * (1 - Entrances.rise(f)))
			if now >= ev.holdUntil then
				activate(ev, now)
			end
			return
		end
		local hum = ev.hum
		if hum.Health <= 0 or E.gone(ev.model) then
			E.finish(ev, "won", string.format("%s has fallen at %s! Every Hunter who stood against it is being paid.", ev.boss.name, ev.label))
			return
		end
		if now >= ev.endsAt then
			E.finish(ev, "over", string.format("%s sank back under %s before it could be brought down.", ev.boss.name, ev.label))
			return
		end
		local here = bossPos(ev)
		ev.at = here
		pcall(function()
			ev.core.CFrame = CFrame.new(here.X, ev.floorY + 3, here.Z)
		end)
		-- a new phase: a roar, its kin, and harder blows
		local share = hum.Health / math.max(1, hum.MaxHealth)
		local want = 1
		for i, at in WorldBoss.PHASES do
			if share <= at then
				want = i + 1
			end
		end
		if want > ev.phase then
			ev.phase = want
			setAttr(ev, "Phase", want)
			roar(ev, true)
			spawnAdds(ev, math.clamp(2 + #E.cityPlayers(), 3, 6))
			local line = ev.boss.lines[want - 1] or "It's angry now."
			for _, p in E.near(ev.home, 600) do
				E.send(p, { fx = "bossPhase", phase = want, name = ev.boss.name, line = line })
			end
			E.announce(string.format("%s is enraged at %s. %s", ev.boss.name, ev.label, line), "danger", false)
			ev.nextMove = now + 2
			-- (and a moment for the Hunters round it, a breath after the roar)
			if BossGames then
				ev.gameAt = math.max(now + 2, if ev.game then ev.game.endAt + 2 else 0)
				ev.nextMove = math.max(ev.nextMove, ev.gameAt + 0.5)
			end
		end
		if BossGames and (ev.game or ev.gameAt) then
			stepGame(ev, now)
		end
		-- walking to the Hunters (never far from where it rose)
		if now >= ev.nextWalk then
			ev.nextWalk = now + 1
			local best, bd = nil, math.huge
			for _, p in E.near(here, 260) do
				local r = E.rootOf(p)
				if r then
					local d = flatDist(r.Position, here)
					if d < bd then
						best, bd = r.Position, d
					end
				end
			end
			local goal = here
			if best and bd > 34 then
				goal = best
				local off = Vector3.new(goal.X - ev.home.X, 0, goal.Z - ev.home.Z)
				if off.Magnitude > cfg.leash then
					goal = ev.home + off.Unit * cfg.leash
				end
			end
			pcall(function()
				hum:MoveTo(Vector3.new(goal.X, ev.floorY, goal.Z))
			end)
		end
		if now >= ev.nextRoar then
			ev.nextRoar = now + math.max(12,21-ev.phase*2)
			roar(ev, true)
			if E.alive(ev.monsters) < 4 then
				spawnAdds(ev, math.min(4,1+ev.phase))
			end
		end
		if now >= ev.nextMove and not ev.game then
			pattern(ev, now)
		end
	end

	function K.finish(ev: any, outcome: string)
		ev.active = false
		-- (a moment still running ends with it)
		ev.gameAt = nil
		if ev.game and BossGames then
			BossGames.stop(ev.game)
			ev.game = nil
			gameSend(ev, { fx = "bossGame", game = false, world = true })
		end
		if ev.proxy then
			Npcs.removeMonster(ev.proxy)
		end
		for _, r in ev.squad or {} do
			pcall(Npcs.removeResponder, r)
		end
		ev.squad = nil
		local model = ev.model
		local i = model and table.find(ev.parts, model)
		if i then
			table.remove(ev.parts, i)
		end
		if not model then
			return
		end
		if outcome == "won" then
			-- it falls; the crystals it carried scatter across the street
			local here = bossPos(ev)
			L.fx("kill", { at = { here.X, here.Y, here.Z }, rank = ev.rank, kind = ev.boss.kind })
			local fought = 0
			for _ in ev.scores do
				fought += 1
			end
			for k = 1, math.clamp(6 + fought * 2, 6, 16) do
				local a = k * 2.399
				local c = L.dropCrystal(Vector3.new(here.X + math.cos(a) * (6 + k * 1.5), 0, here.Z + math.sin(a) * (6 + k * 1.5)), ev.rank, ev.floorY,nil,ev.enchanted)
				if c then
					c:SetAttribute("Event", ev.id)
				end
			end
			-- (it falls where it stands: client/ColossusAnim plays its fall while it fades)
			pcall(function()
				ev.root.Anchored = true
			end)
			setAttr(ev, "Dying", true)
			task.delay(4, function()
				pcall(function()
					model:Destroy()
				end)
			end)
		else
			-- it sinks back under the street
			pcall(function()
				ev.root.Anchored = true
			end)
			setAttr(ev, "Sinking", true)
			local lo = ev.floorY
			for k = 1, 8 do
				task.delay(k * 0.25, function()
					if not E.gone(model) then
						placeAt(ev, lo - (ev.height + 1) * k / 8)
					end
				end)
			end
			task.delay(2.3, function()
				pcall(function()
					model:Destroy()
				end)
			end)
		end
	end

	function K.view(ev: any, player: Player, v: any)
		local hum = ev.hum
		v.boss = { name = ev.boss.name, title = ev.boss.title, hp = math.floor(math.max(0, hum.Health)), maxHp = math.floor(hum.MaxHealth), phase = ev.phase, phases = ev.phases, rising = (not ev.active) or nil }
		local list = {}
		for p, c in ev.scores do
			if c.dealt > 0 then
				table.insert(list, { name = p.DisplayName or p.Name, dealt = math.floor(c.dealt), uid = p.UserId })
			end
		end
		table.sort(list, function(a, b)
			if a.dealt ~= b.dealt then
				return a.dealt > b.dealt
			end
			return a.uid < b.uid
		end)
		local top = {}
		for i = 1, math.min(5, #list) do
			table.insert(top, { name = list[i].name, dealt = list[i].dealt, me = list[i].uid == player.UserId or nil })
		end
		v.top = top
		local own = math.clamp(math.max(1, E.rankOfPlayer(player)), 1, 6)
		local R = E.REWARD or {}
		v.bounty = math.floor((R.money and R.money[own] or 10) * (R.worldBoss and R.worldBoss.money or 3) + 0.5)
	end

	local _ = S
	return K
end

return WorldBoss
