--[[
	WHAT THE THROW COSTS (server/HunterLive/Thrown): the same halls of ordinary foes, fought by the same
	Hunter, on the real server with its own monsters' minds, with throws and without: seconds to clear
	them and Health lost.
		lune run tests/throw_cost_check [ranks, e.g. 1 3 6] [--runs=3]
	A typical Hunter of the Gate's rank on Medium. They play left, left, left, right and what is ready,
	walk to whoever is nearest, never dodge and never guard (so the Health lost is more than a player's;
	it is the two columns against each other that say something), and never fall. A blow carries them in
	as client/BlowSteer does; a pushed or thrown body moves and is braked as a Humanoid's is. Halls
	only: elites, a mid-boss and the boss are not thrown.
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local ranks, runs, verbose = {}, 3, false
for _, a in process.args do
	if tonumber(a) then
		table.insert(ranks, tonumber(a))
	elseif string.match(a, "^%-%-runs=(%d+)$") then
		runs = tonumber(string.match(a, "%d+")) or runs
	elseif a == "--halls" then
		verbose = true
	end
end
if #ranks == 0 then
	ranks = { 1, 3, 6 }
end
local CLASSES = { "fighter", "ranger", "tanker" }
local LETTER = Rig.LETTER
local rig = Rig.new()
local env = rig.env
local S, sim, HW = env.S, env.sim, env.Engine.HunterWorld
local V3, CF = env.roblox.Vector3, env.roblox.CFrame
local player, session = rig.player, rig.session
local D, PW = S.HunterLive.dungeons, S.HunterLive.power
local Feel = env.Loader.require(env.shared.Hunter.WeaponFeel)
local Thrown = env.Loader.require(env.server.HunterLive.Thrown)
local throw = PW.throw
local fails = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	fails += if ok then 0 else 1
end
D.forceGoal = "clear"
session.openingFinished = true
env.METHODS.MoveTo = function(real: any, to: any)
	if typeof(to) == "Vector3" then
		real:SetAttribute("Goal", to)
	end
end
local function flat(v: any): any
	return V3.new(v.X, 0, v.Z)
end
-- the hall they are in is the world: a floor inside it, its walls round it
local here: any = nil
env.ray = function(from: any, dir: any): any
	if not here then
		return nil
	end
	if dir.Y < 0 and math.abs(dir.X) + math.abs(dir.Z) < 0.01 then
		local y = here.floorY or 0
		return if D.insideRoom(here, from, 0, 0) and from.Y >= y and from.Y + dir.Y <= y then { Position = V3.new(from.X, y, from.Z) } else nil
	end
	local long = dir.Magnitude
	if long > 14 or not D.insideRoom(here, from, 0, 0) then
		return nil
	end
	for s = 1, math.ceil(long) do
		local p = from + dir.Unit * math.min(s, long)
		if not D.insideRoom(here, p, 0, 0) then
			return { Position = p }
		end
	end
	return nil
end
-- bodies: what walks goes where it is told at its own speed; what was pushed flies, and the ground
-- brakes it (as tests/thrown_check's do)
local function march(dt: number)
	for _, m in rig.Npcs.monsters do
		local root = m.model.PrimaryPart
		if root and m.hum.Health > 0 then
			local at, v = root.CFrame.Position, root.AssemblyLinearVelocity
			if v.Magnitude > 0.5 then
				local y0 = m.standY or at.Y
				m.standY = y0
				local y = math.max(y0, at.Y + v.Y * dt)
				local to = V3.new(at.X + v.X * dt, y, at.Z + v.Z * dt)
				if here and not D.insideRoom(here, to, 0, 0) then
					to = V3.new(at.X, y, at.Z)
				end
				root.CFrame = root.CFrame + (to - at)
				local up = y > y0 + 0.01
				local k = if up then 0.9 else 0.35
				root.AssemblyLinearVelocity = V3.new(v.X * k, if up then v.Y - 196 * dt else 0, v.Z * k)
				at = to
			end
			local goal = m.hum:GetAttribute("Goal")
			local d = if goal then flat(goal - at) else V3.zero
			if d.Magnitude > 1 then
				root.CFrame = root.CFrame + d.Unit * math.min(d.Magnitude, m.hum.WalkSpeed * dt)
			end
		end
	end
end
local function goIn(rank: number, class: string): any
	local life = rig.dress({ class = class, rank = rank, kind = "typical" })
	life.year, life.flags.awakened, life.difficulty = 8, true, "medium"
	HW.state(life).mode = "normal"
	local counts = HW.state(life).counts or {}
	HW.state(life).counts = counts
	counts.raids = 5
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = HW.config(env.pack), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank, inc.kind = rank, rank, "gate"
	life.pending, life.queue, life.scheduled = nil, {}, {}
	local id = "hw_raid_" .. string.lower(LETTER[rank])
	id = if sim.eventsById[id] then id else "hw_raid_" .. LETTER[rank]
	HW.queueCard(sim, life, id, inc, "raider")
	sim:advance(life, sim.newReport(), true)
	local go = nil
	for i, c in sim.eventsById[id].choices do
		go = if c.go then i else go
	end
	sim:choose(life, go, nil)
	assert(life.battle, "no raid")
	assert(D.enter(player, session), "never got in")
	return D.of(player)
end
-- the first halls of a Gate, one after another -> { seconds, lost (shares of their Health), kills, blows, thrown }
local function fight(rank: number, class: string, salt: number, throws: boolean): any
	math.randomseed(salt * 7919)
	D.salt = salt
	local asked, dead = 0, 0
	PW.throw = if throws then function(m: any, ...)
		asked += 1
		dead += if m.hum.Health <= 0 then 1 else 0
		return throw(m, ...)
	end else nil
	local inst = goIn(rank, class)
	math.randomseed(salt * 104729)
	local out = { seconds = 0, lost = 0, kills = 0, blows = 0, thrown = 0, halls = 0 }
	local send = env.serverLog.onServer
	local dt, spent, swingAt, castAt, pick, beat, rushTill = 0.05, 0, 0, 0, 1, 0, -9
	local SLOTS = { "Q", "E", "R" }
	local far = class == "ranger"
	local HALLS = 4
	while not inst.done and spent < 900 and out.halls < HALLS do
		local room = inst.rooms[inst.at]
		if room.kind == "boss" then
			break
		end
		here = room.layout
		local ch = player.Character
		local hum, root = ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
		hum.Health = hum.MaxHealth
		local at, now = root.CFrame.Position, env.now()
		local foe, gap, left = nil, math.huge, 0
		if room.state == "active" and not room.holdUntil then
			for _, m in room.monsters do
				if D.hpOf(m) > 0 and m.model.PrimaryPart then
					-- (only the ordinary ones are asked about: an elite is stood down)
					if m.elite or m.mid then
						m.hum.Health = 0
						continue
					end
					left += 1
					local d = flat(m.model.PrimaryPart.CFrame.Position - at).Magnitude
					if d < gap then
						foe, gap = m, d
					end
				end
			end
		end
		local goal = nil
		local fighting = foe ~= nil
		if foe then
			local fp = foe.model.PrimaryPart.CFrame.Position
			local lead = if far then 0 elseif now < rushTill then 10.4 else 3.4
			local stand = (if far then 24 else 5) + foe.def.size
			if gap <= stand + lead and now >= swingAt then
				if not far and gap > stand then
					local d = flat(fp - at)
					at += d.Unit * math.min(lead, gap - stand)
				end
				local d = flat(fp - at)
				root.CFrame = CF.new(at) * CF.Angles(0, math.atan2(-d.X, -d.Z), 0)
				local aim = { fp.X, fp.Y, fp.Z }
				if now >= castAt then
					send(player, "skill", { slot = SLOTS[pick], aim = aim })
					pick = pick % #SLOTS + 1
					castAt = now + 1.8
				end
				local family, haste = ch:GetAttribute("WeaponFamily"), ch:GetAttribute("AttackHaste") or 1
				beat = beat % 4 + 1
				local heavy = beat == 4
				send(player, if heavy then "heavy" else "attack", { aim = aim })
				out.blows += 1
				swingAt = now + (if heavy then Feel.heavy(family, ch:GetAttribute("WeaponBase"), haste) else Feel.blow(family, ch:GetAttribute("Combo") or 1, haste)).wait + 0.06
				rushTill = if heavy and throws then now + 1.6 else -9
			elseif gap > stand then
				goal = fp
			end
		elseif room.state ~= "active" then
			-- (on to the next at once: the way between is no part of this)
			local L = room.layout
			root.CFrame = CF.new((L.near or L.center) + V3.new(0, 3, 0))
			goal = L.center
		else
			goal = room.layout.center
		end
		if goal then
			local d = flat(goal - at)
			if d.Magnitude > 0.5 then
				local to = at + d.Unit * math.min(d.Magnitude, math.max(hum.WalkSpeed, 1) * dt)
				root.CFrame = CF.new(to.X, (room.layout.floorY or at.Y - 3) + 3, to.Z) * CF.Angles(0, math.atan2(-d.X, -d.Z), 0)
			end
		end
		local up = {}
		for _, m in room.monsters or {} do
			if D.hpOf(m) > 0 then
				up[m] = m.thrownAt or 0
			end
		end
		local index, was = inst.at, room.state
		local full = hum.Health
		march(dt)
		env.tick(dt)
		spent += dt
		for m, t in up do
			if D.hpOf(m) <= 0 then
				out.kills += 1
				rushTill = env.now() + 1.6
			elseif (m.thrownAt or 0) > t then
				out.thrown += 1
			end
		end
		if fighting then
			out.seconds += dt
			out.lost += math.max(0, full - hum.Health) / hum.MaxHealth
		end
		if was == "active" and (inst.at ~= index or room.state == "cleared" or inst.done) then
			out.halls += 1
		end
	end
	here = nil
	PW.throw = throw
	out.asked, out.dead = asked, dead
	D.leave(player)
	return out
end
print("rank class     | without: seconds, Health lost, foes, blows | with throws: the same, thrown | seconds, Health lost: with against without")
-- a rank's halls, `from` to `to`, added to what was fought before (sums[class][1: without, 2: with throws])
local function measure(rank: number, sums: any, from: number, to: number): (number, number)
	local all = { { seconds = 0, lost = 0 }, { seconds = 0, lost = 0 } }
	for _, class in CLASSES do
		local sum = sums[class] or {}
		sums[class] = sum
		for k, throws in { false, true } do
			sum[k] = sum[k] or { seconds = 0, lost = 0, kills = 0, blows = 0, thrown = 0, halls = 0, asked = 0, dead = 0 }
			for salt = from, to do
				local ok, o = pcall(fight, rank, class, 10 + salt, throws)
				if not ok then
					check(false, "the fight ran: " .. tostring(o))
					continue
				end
				for key, v in o do
					sum[k][key] += v
				end
				if verbose then
					print(string.format("      %s %s %d: %.1fs, %.0f%%, %d foes, %d blows, %d thrown (%d asked, %d of them dead already), %d halls", class, if throws then "throws" else "without", salt, o.seconds, o.lost * 100, o.kills, o.blows, o.thrown, o.asked, o.dead, o.halls))
				end
			end
			-- (by the foe: the same halls, but not always the same number called up)
			local n = math.max(1, sum[k].kills)
			all[k].seconds += sum[k].seconds / n
			all[k].lost += sum[k].lost / n
		end
		local a, b = sum[1], sum[2]
		local na, nb = math.max(1, a.kills), math.max(1, b.kills)
		print(string.format("%s    %-9s | %5.0fs %5.0f%% %3d %4d | %5.0fs %5.0f%% %3d %4d %3d | a foe: %.2fs to %.2fs (%+.0f%%), %.1f%% to %.1f%% (%+.0f%%)", LETTER[rank], class, a.seconds, a.lost * 100, a.kills, a.blows, b.seconds, b.lost * 100, b.kills, b.blows, b.thrown,
			a.seconds / na, b.seconds / nb, (b.seconds / nb) / (a.seconds / na) * 100 - 100, a.lost / na * 100, b.lost / nb * 100, (b.lost / nb) / math.max(1e-6, a.lost / na) * 100 - 100))
	end
	return all[2].seconds / all[1].seconds - 1, all[2].lost / math.max(1e-6, all[1].lost) - 1
end
local function within(ds: number, dl: number): boolean
	return math.abs(ds) <= 0.15 and dl >= -0.15
end
for _, rank in ranks do
	local sums = {}
	local ds, dl = measure(rank, sums, 1, runs)
	if not within(ds, dl) then
		-- (three runs of a hall vary by a fifth on their own: twice as many more, and all of them together say it)
		print(string.format("      %s: %+.0f%% of the time, %+.0f%% of the Health after %d runs of each; %d more", LETTER[rank], ds * 100, dl * 100, runs, runs * 2))
		ds, dl = measure(rank, sums, runs + 1, runs * 3)
	end
	check(within(ds, dl), string.format("%s: with throws a hall takes %+.0f%% of the time and costs %+.0f%% of the Health (15%% at most)", LETTER[rank], ds * 100, dl * 100))
end
local _ = Thrown
print(if fails == 0 then "\nthrow_cost_check: ALL OK" else "\nthrow_cost_check: " .. fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
