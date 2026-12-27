--!nocheck
--[[
	A GUILD'S PEOPLE AT THEIR OWN DOOR, AND THE ONE WHO COMES UP TO YOU (server/HunterLive/GuildYard):
		lune run tests/npc_yard_check
	1. near a guild's door its people do things: they spar, rest, keep the door, eat; nobody stands about
	   for nothing, and what they do they do on open ground
	2. your own guild's know you: they look up, and say something now and then; they cheer when you come
	   back from a Gate
	3. somebody of your guild you are close to comes up to you, walking, with something of their own; a
	   word with them counts, and it is heard once
]]
local process = require("@lune/process")
local Rig = require("./npc_rig")
local R = Rig.new({ civilians = 24 })
local env, S, Npcs = R.env, R.S, R.Npcs
local V3, CF, flat = R.V3, R.CF, R.flat
local fails = 0
local function check(ok, what, more)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil then " (" .. tostring(more) .. ")" else ""))
	fails += if ok then 0 else 1
end
local Map = env.Loader.require(env.server.HunterLive.Map)
local City = env.Loader.require(env.server.HunterLive.CityLife)
local Lines = env.Loader.require(env.server.HunterLive.NpcLines)
local People = env.Loader.require(env.shared.Games.BitLeveling.GuildPeople)
local X = S.HunterLive.streetLife
assert(X and X.yard, "no guild people")
R.rig.dress({ class = "fighter", rank = 3 })
local player, session = R.rig.player, R.rig.session
local out = S.handlers.hwWalk(player, session, { on = true })
assert(out and out.ok, "never got out: " .. tostring(out and out.error))
pcall(S.leaveResidence, player)
player.Character:SetAttribute("AtHome", nil)
local root = player.Character:FindFirstChild("HumanoidRootPart")
local life = session.profile.Data.life
City.setClock(10)
City.setWeather("clear")
R.clearSolids()
for _, d in env.workspace:FindFirstChild("BitLevelingLive"):GetChildren() do
	if d.Name ~= "LiveNPCs" and d.Name ~= "Traffic" then
		R.solid(d)
	end
end
-- a guild of the city, and you are in it
local id = nil
for gid in S.guildDoors.spots do
	id = if not id or gid < id then gid else id
end
local at = S.guildDoors.spots[id]
life.gd = life.gd or {}
life.gd.guild, life.gd.met = id, life.gd.met or {}
local function stand(p)
	root.CFrame = CF.lookAt(p + V3.new(0, 3, 0), V3.new(at.X, p.Y + 3, at.Z))
end
local spot = Map.standSpot(at, 13, 0.4, 1.5)
stand(V3.new(spot.X, at.Y, spot.Z))
local acts, idle, seen, badGround = {}, 0, 0, 0
local function watch(seconds)
	for i = 1, seconds * 2 do
		City.setClock(10)
		R.tick(0.5, true)
		if i % 2 == 0 then
			S.HunterLive.gates.step() -- (GateAccess's own clock, once a second: the rig keeps one heartbeat)
		end
		local street = S.HunterLive.gates.street
		for _, c in street.here[id] or {} do
			seen += 0.5
			local k = c.act and (c.model:GetAttribute("Doing") or c.act) or (c._moved or 0) > 0.02 and "walk" or "idle"
			acts[k] = (acts[k] or 0) + 0.5
			if c.act and c.plan and not Map.openAt(c.model.PrimaryPart.CFrame.Position, 0.4) then
				badGround += 0.5
			end
		end
	end
end
print("1. at the door of " .. id)
watch(240)
local list = {}
for k, v in acts do
	table.insert(list, string.format("%s %.0f%%", k, 100 * v / math.max(1, seen)))
end
table.sort(list)
check(seen > 200, "its people are out", string.format("%.0f s of them", seen))
check(X.yard.count.spar >= 1, "two of them spar", X.yard.count.spar .. " times in four minutes")
check(X.yard.count.alone >= 2, "and one by one they keep the door, stretch, eat", X.yard.count.alone)
check((acts.idle or 0) / math.max(1, seen) < 0.12, "nobody stands about for nothing", table.concat(list, ", "))
check(badGround < 1, "never inside a wall", badGround)
print("2. they know you")
check(X.yard.count.met >= 2, "the nearest looks up", X.yard.count.met .. " times")
local own = 0
local mine = {}
for _, set in Lines.yard do
	for _, line in set do
		mine[line] = true
	end
end
local Talk = env.Loader.require(env.server.HunterLive.NpcTalk)
for _, e in Talk.log do
	own += if e.when == "yard" then 1 else 0
end
check(own >= 1, "and says something", own .. " lines")
X.gateEnd({ players = { [player] = "in" }, rank = 3 }, "won")
watch(12)
check(X.yard.count.cheers >= 1, "back from a Gate: they cheer", X.yard.count.cheers)
print("3. the one who comes up to you")
local def = People.byId[id]
local lost = {}
for _, m in People.members(def) do
	if not Lines.mates[m.line] then
		table.insert(lost, m.line)
	end
end
for gid, d in People.byId do
	for _, m in People.members(d) do
		if not Lines.mates[m.line] then
			table.insert(lost, gid .. ": " .. m.line)
		end
	end
end
check(#lost == 0, "everybody of every guild has something of their own to bring", lost[1])
local m = People.members(def)[2]
local rel = env.sim:addRelation(life, { kind = "acquaintance", name = m.name, bond = 30, age = 30, rank = m.rank, class = m.class, hunter = true, work = m.role, role = m.role })
rel.guild = id
local LS = env.sim.pack.lifeStreet
local w = LS.next(env.sim, life)
check(not (w and string.sub(w.key, 1, 5) == "mate:"), "not somebody you barely know", w and w.key)
rel.bond = 55
w = LS.next(env.sim, life)
check(w and w.key == "mate:" .. rel.id, "somebody you are close to", w and w.key)
local P = S.HunterLive.people
if P.live[player] then
	P.drop(player)
end
-- (out on open ground, a street away)
local far = Map.waypointsIn("downtown")
root.CFrame = CF.new(far[math.ceil(#far / 2)] + V3.new(0, 3, 0))
P.nextFor[player] = 0
local one = nil
for _ = 1, 40 do
	R.tick(0.25, true)
	one = P.live[player]
	if one then
		break
	end
	P.nextFor[player] = math.min(P.nextFor[player] or 0, env.now())
end
check(one ~= nil and one.want.key == "mate:" .. rel.id, "comes", one and one.want.key)
if one then
	local d0 = flat(one.r.model.PrimaryPart.CFrame.Position - root.CFrame.Position).Magnitude
	-- (nobody walks offline but by hand: a step at a time toward where it was told to go)
	for _ = 1, 110 do
		R.tick(0.25, true)
		local body = one.r.model.PrimaryPart
		if one.walks and one.toldTo and not body.Anchored then
			local off = flat(root.CFrame.Position - body.CFrame.Position)
			body.CFrame = body.CFrame + off.Unit * math.min(off.Magnitude - 6, 13 * 0.25)
		end
	end
	local d1 = flat(one.r.model.PrimaryPart.CFrame.Position - root.CFrame.Position).Magnitude
	check(d1 < 10 or d0 - d1 > 10, "and walks up to you", string.format("from %.0f studs to %.0f", d0, d1))
	root.CFrame = CF.new(one.r.model.PrimaryPart.CFrame.Position + V3.new(4, 0, 0))
	R.tick(0.25, true)
	local bond = rel.bond
	one.prompts[1].Triggered:Fire(player)
	check(one.done and rel.bond == bond + 3, "a word with them counts", string.format("%s, %d to %d", tostring(one.done), bond, rel.bond))
	local again = LS.next(env.sim, life)
	check(not (again and again.key == "mate:" .. rel.id), "once a year", again and again.key)
end
print(if fails == 0 then "npc_yard_check: all ok" else "npc_yard_check: " .. fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
