--[[
	WHO COMES INTO A GATE WITH YOU, AND WHOSE GATE IT IS (BitLeveling). The owner: "when u go into
	gates that not a random npc comes with u unless its ur guild". Live server, offline.
		lune run tests/who_comes_check
	  1. alone: nobody comes along, in an ordinary Gate and in a Red one
	  2. your own guild: nobody until you ask; then one or two by name, in the guild's uniform, with
	     their real class; remembered; a name that isn't on your list is ignored
	  3. your own party still comes, and theirs is the first place
	  4. a held Gate: its card says who, the fee and what you keep; two of its people stand outside,
	     its team waits while you are in there and nobody of it follows you in; cleared, it closes
	  5. a story's Gate brings only whom the story brings
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local LiveRig = require("./live_rig")

local env = LiveRig.boot({ players = 3 })
local roblox, Loader, S = env.roblox, env.Loader, env.S
local V3 = roblox.Vector3
local shared = env.shared
local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil and not ok then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end
local HW = env.Engine.HunterWorld
local Guilds = Loader.require(shared.Games.BitLeveling.Guilds)
local People = Guilds.people

-- a licensed Hunter of 24 at a rank
local function hunter(seed: number, rank: number): any
	local l = env.newLife(seed)
	l.age, l.year = 24, 30
	for id, f in env.sim.pack.forms do
		if f.hunterRank == rank then
			l.form = id
			break
		end
	end
	l.flags.awakened, l.flags.licensed, l.flags.class_fighter = true, true, true
	l.pending, l.battle, l.battleWith, l.run, l.queue = nil, nil, nil, nil, {}
	return l
end
for i = 1, 3 do
	env.setLife(i, hunter(500 + i, 3))
end
check(HW.playerRank(env.sim, env.lives[1]) == 3, "a C-rank Hunter to try it with", HW.playerRank(env.sim, env.lives[1]))
local okLive, errLive = env.install()
check(okLive, "the live server installs", errLive)
if not okLive then
	process.exit(1)
end
env.flush()
local P = env.players
for i = 1, 3 do
	local r = S.handlers.hwWalk(P[i], env.sessions[i], { on = true })
	check(r and r.ok, "player " .. i .. " is in the city", r and r.error)
	env.advance(0.3)
end
local D = S.HunterLive.dungeons
local gates = S.HunterLive.gates
local life = env.lives[1]
Guilds.state(life)

-- a Gate gone into, its party stood up, and who is there
local nextId = 70000
local function enter(o: any?): (any, any)
	nextId += 1
	local b = { allies = o and o.allies or nil }
	life.battle = b
	local at = roblox.CFrame.new(V3.new(4000, 300, nextId % 1000 * 30))
	local inst: any = { raid = true, hostLife = life, id = nextId, layout = { entry = at } }
	for k, v in o or {} do
		if k ~= "allies" then
			inst[k] = v
		end
	end
	D.bringRecruits(inst, b)
	D.bringAllies(inst)
	life.battle = nil
	return inst, b
end
local function names(inst: any): string
	local out = {}
	for _, r in inst.allies or {} do
		table.insert(out, r.model and r.model.Name or "?")
	end
	return table.concat(out, ", ")
end

print("1. alone")
check(D.partnerFor == nil and D.SOLO_PARTNER == nil, "no partner is sent")
check(names((enter())) == "", "an ordinary Gate: nobody", names((enter())))
check(names((enter({ red = true }))) == "", "a Red Gate: nobody (its lost Hunters are found in there, and only then walk with you)")
check(People.bringable(life, 3).max == 0, "in no guild, there is nobody to ask")

print("2. your own guild")
local def = Guilds.byId.ironvale
Guilds.join(env.sim, life, "ironvale", {})
local b = People.bringable(life, 3)
check(b.max >= 1 and #b.list >= 2, string.format("in Ironvale: %d of its people can be asked, %d at a time", #b.list, b.max))
check(names((enter())) == "", "and still nobody comes until you ask")
local high = 0
for _, m in b.list do
	high = math.max(high, m.rank)
end
check(high <= 4, "nobody more than a rank over you")
People.setBring(life, 3, { "ironvale:99", "skyforge:1", b.list[1].key, b.list[1].key })
check(#life.gd.bring == 1 and life.gd.bring[1] == b.list[1].key, "names that aren't on your list are ignored", #life.gd.bring)
local inst = enter()
check(names(inst) == b.list[1].name, "asked: they come in, by name", names(inst))
local r = inst.allies and inst.allies[1]
check(r and r.model:GetAttribute("Class") == b.list[1].class and r.fighter and r.hum.MaxHealth > 100, "a Hunter of their class, on your side")
check(names((enter())) == b.list[1].name, "and again next time: it's remembered")
check(names((enter({ story = true }))) == "", "a story's Gate: only whom the story brings")
life.gd.vice = true
Guilds.ensure(env.sim, life)
local b5 = People.bringable(life, 3)
local master = nil
for _, m in b5.list do
	master = master or (if m.part == "master" then m else nil)
end
check(master ~= nil and b5.max == 2, "a Vice Master can ask the guild's master, and two at a time")
if master then
	People.setBring(life, 3, { master.key, b5.list[#b5.list].key })
	local i2, bb = enter()
	check(#(i2.allies or {}) == 2 and string.find(names(i2), master.name, 1, true) ~= nil, "both come", names(i2))
	local look = bb.allies[1].look
	check(look and look.person == "guild:ironvale:" .. master.name and look.overrides.top ~= nil and look.overrides.back == "long_cape", "in their own face and the guild's uniform", look and look.person)
	-- a full party has no room for more than fits
	local four = {}
	for k = 1, 3 do
		four[k] = { key = "ally:" .. k, name = "Friend " .. k, rank = 3, class = "fighter", hp = 100, maxHp = 100 }
	end
	print("3. your own party")
	local i3 = enter({ allies = four })
	check(#(i3.allies or {}) == 4 and i3.allies[1].model.Name == "Friend 1", "the friends you asked come first, and one of the guild in what room is left", names(i3))
end
People.setBring(life, 3, {})
check(life.gd.bring == nil and names((enter())) == "", "Nobody, chosen again: nobody")

-- someone you are close to (the bonds' part fills this list)
People.bonded = function()
	return { { key = "bond:7", name = "Sora Yeo", rank = 3, class = "healer", role = "your closest friend", rel = 7 } }
end
check(People.bringable(life, 3).list[1].key == "bond:7", "a person you are close to is first on the list")
People.setBring(life, 3, { "bond:7" })
local ib, bb2 = enter()
check(names(ib) == "Sora Yeo" and bb2.allies[1].rel == 7, "and comes in when asked", names(ib))
People.bonded = nil
People.setBring(life, 3, {})

print("4. a Gate another guild holds")
life.gd.guild, life.gd.vice, life.career = "ironvale", nil, life.career
local Map = Loader.require(env.server.HunterLive.Map)
-- (a second of the city's clock, and of its Gates')
local function live(seconds: number)
	for _ = 1, math.ceil(seconds) do
		env.advance(1)
		gates.step()
	end
end
local site = Map.sites[3]
local inc = S.HunterLive.spawn({ site = site, rank = 3, kind = "gate" })
check(inc ~= nil, "a C-rank Gate opens in the city")
if inc then
	live(2)
	inc.auction, inc.unseen = nil, nil
	Guilds.setOwner(inc, Guilds.byId.crimson_kite)
	inc.readRank = 3
	local card, bring = gates.gateCard(life, inc)
	check(card.holder and card.holder.short == "Crimson Kite" and card.holder.logo ~= nil and card.fee and card.keep, "its card says who holds it, the fee and what you keep", card.fee)
	check(bring and #bring.list >= 2 and #bring.now == 0, "and who of your own guild could come: nobody picked")
	inc.assoc = true
	live(2)
	local guards = {}
	for _, g in inc.responders do
		if g.guard then
			table.insert(guards, g)
		end
	end
	check(#guards == 2 and guards[1].model:GetAttribute("Guild") == "crimson_kite" and guards[1].model.Name ~= "Hunter", "two of its people stand at the door, by name", #guards)
	-- a Hunter goes in: its team waits outside
	-- (the live Dungeon's step would walk this one's rooms: it's put away before each of its turns)
	local run = { gateKey = inc.key, done = false, players = {}, host = P[1] }
	local real = D.instances
	D.instances = { run }
	inc.at.raid = env.now() - inc.t0 + 1.5
	live(2)
	check(not inc.raidSent and not inc.inside, "while a Hunter is in there its team keeps out")
	D.instances = real
	local team = gates.team(inc, 4)
	check(team and #team == 4 and team[1].look ~= nil, "its team is four of its own people, dressed")
	inc.at.raid = env.now() - inc.t0
	live(2)
	check(inc.raidSent and #inc.raiders >= 3 and inc.raiders[1].model:GetAttribute("Guild") == "crimson_kite", "nobody in there: they go in themselves")
	inc.outcome, inc.resolved = "cleared", true
	live(2)
	local rec = Guilds.record.of(life, Guilds.byId.crimson_kite)
	check(rec.log[1] and rec.log[1].what == "cleared", "and it goes in the guild's record", rec.log[1] and rec.log[1].what)
end

print(if failures == 0 then "\nNobody walks into a Gate with you unless you asked them." else string.format("\n%d failure(s)", failures))
process.exit(if failures > 0 then 1 else 0)
