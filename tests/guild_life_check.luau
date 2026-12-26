--[[
	ONE GUILD LIFE, FROM THE DOOR TO THE DOOR, on the live server: a Hunter walks into a guild's hall,
	asks to join, passes its test, is shown the way to a Gate it holds, clears it, fights a war for it
	and wins, fights another and loses, lets a challenge go by, says no to one, rises, and leaves.
		lune run tests/guild_life_check
	What it checks is what the player is TOLD and what they GET at each step: nothing happens unseen,
	nothing is promised that isn't given.
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new()
local env = rig.env
local S, sim, HW = env.S, env.sim, env.Engine.HunterWorld
local CF, V3 = env.roblox.CFrame, env.roblox.Vector3
local player, session = rig.player, rig.session
local Loader = env.Loader
local D = S.HunterLive.dungeons
local Guilds = Loader.require(env.shared.Games.BitLeveling.Guilds)
local People = Guilds.people
session.openingFinished = true
D.forceGoal, D.salt = "clear", 11

local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil and not ok then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end

local def = Guilds.byId.crimson_kite
local who = People.members(def)
local life = rig.dress({ class = "fighter", rank = 3, kind = "typical", level = 50 })
life.age, life.year, life.flags.awakened, life.flags.licensed = 22, 22, true, true
life.district, life.money = def.districts[1], 60
life.stats.willpower, life.stats.strength = 60, 90
life.pending, life.queue, life.scheduled = nil, {}, {}
HW.state(life).mode = "normal"
local gd = Guilds.state(life)

-- (server/init's choose with server/Battles' on top of it: the rig has neither)
function S.handlers.choose(p, se, payload)
	local report, why = sim:choose(life, payload.index, nil)
	if not report then
		return { ok = false, error = why }
	end
	local res = if S.lifeResponse then S.lifeResponse(se, report) else { ok = true }
	res.ok, res.entries = true, res.entries or report.entries
	if life.battle and S.HunterLive.enterDungeon(p, se) then
		res.dungeon = true
	end
	return res
end

local function talk(name: string): string
	for _, d in env.workspace:GetDescendants() do
		if d:IsA("ProximityPrompt") and d.Name == "GuildTalk" and d.ObjectText == name and d.Parent.Parent:GetAttribute("Guild") == def.id then
			player.Character:PivotTo(CF.new(d.Parent.CFrame.Position + V3.new(0, 0, 4)))
			d.Triggered:Fire(player)
			local said = d.Parent:FindFirstChild("Said")
			env.advance(1)
			return if said then said:FindFirstChildOfClass("TextLabel").Text else ""
		end
	end
	return "(" .. name .. " isn't here)"
end
local function hall()
	local err = S.enterGuildHall(player, def)
	env.advance(1)
	return err
end
-- the newest lines of the life's own story that have this in them
local function told(from: number, text: string): string?
	for i = from + 1, #life.log do
		if string.find(life.log[i].text or "", text, 1, true) then
			return life.log[i].text
		end
	end
	return nil
end
local officer = nil
for _, m in who do
	officer = officer or (if m.part == "officer" then m.name else nil)
end
local master = who[1].name

print("1. asking to join")
S.handlers.hwWalk(player, session, { on = true })
env.advance(1)
check(hall() == nil, "in through the door of its hall")
local s1 = talk(master)
check(string.find(s1, "again", 1, true) ~= nil and gd.app == nil, "its master says you may ask", s1)
talk(master)
check(gd.app ~= nil and life.pending == nil, "asked again: your application is in")
env.advance(3)
check(life.pending == "gd_trial_" .. def.tier and player.Character == nil, "and its test is what you see next, not a card that waits at home", tostring(life.pending))
for try = 1, 8 do
	local n0 = #life.log
	S.handlers.choose(player, session, { index = 1 })
	if gd.guild then
		check(told(n0, "You joined the Crimson Kite Guild as a Recruit") ~= nil and told(n0, "as a Trainee") == nil, "you're in: told once, by the guild's own name for it")
		local line = told(n0, "What you get:")
		check(line ~= nil and string.find(line, "hall", 1, true) ~= nil, "and what you get for it, and where its people are", line)
		break
	end
	-- (not this year: the next one)
	check(gd.app == nil and told(n0, "turned you down this year") ~= nil, "turned down: told so, and when to ask again")
	life.year += 1
	life.actionsLeft = 4
	Guilds.apply(sim, life, def.id)
	sim:advance(life, sim.newReport(), true)
end
check(gd.guild == def.id, "a Hunter who asks again gets in")

print("2. the way to a Gate of theirs, and back")
life.pending, life.queue = nil, {}
S.handlers.hwWalk(player, session, { on = true })
env.advance(1)
hall()
talk(who[4].name) -- (the first of them says hello: you know them now)
local inc = nil
for _ = 1, 12 do
	if S.HunterLive.admin.open({ rank = 3 }, nil, "a test").ok then
		inc = S.HunterLive.incidents[#S.HunterLive.incidents]
		if not inc.unseen then
			break
		end
	end
end
S.HunterLive.gates.step()
Guilds.setOwner(inc, def)
local real = inc.readRank
inc.readRank = 6
local far = talk(officer)
check(string.find(far, "Not for you yet", 1, true) ~= nil, "a Gate far over your rank: you're told it isn't for you", far)
inc.readRank = real
talk(officer)
local w0 = #env.serverLog.one
local say = talk(officer)
local way = nil
for i = w0 + 1, #env.serverLog.one do
	local d = env.serverLog.one[i].data
	way = way or (type(d) == "table" and d.way)
end
check(string.find(say, "C-rank Gate at", 1, true) ~= nil and way ~= nil, "one you can take: the officer says where, and marks it", say)
S.leaveResidence(player)
player.Character:PivotTo(CF.new(inc.pos + V3.new(10, 3, 10)))
env.advance(1)
local n1, fav, money = #life.log, gd.favour, life.money
S.HunterLive.gates.showParty(player, inc)
if not D.of(player) then
	S.handlers.raidChoice(player, session, { mode = "solo", bring = {} })
end
local inst = D.of(player)
check(inst ~= nil, "you go in")
if inst then
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	local root = player.Character:FindFirstChild("HumanoidRootPart")
	for t = 1, 1500 do
		local room = inst.rooms[inst.at]
		if inst.done or not room then
			break
		end
		hum.Health = hum.MaxHealth
		if room.state == "active" then
			if inst.boss and inst.boss.room == room.index and room.holdUntil and room.holdUntil > env.now() + 0.2 then
				room.holdUntil = env.now()
			end
			for _, m in table.clone(room.monsters or {}) do
				if t % 4 == 0 and D.hpOf(m) > 0 then
					m.hum.Health = 0
				end
			end
			if room.task then
				room.task.over = true
			end
			if room.restUntil then
				room.restUntil = env.now()
			end
		end
		local lay = room.layout
		local at = if room.state == "active" and lay.exitCF and (room.event == "collapse" or room.event == "gauntlet") then (lay.exitCF * CF.new(0, 0, -8)).Position else lay.center
		root.CFrame = CF.new(at.X, (lay.floorY or root.CFrame.Position.Y - 3) + 3, at.Z)
		env.tick(0.1)
	end
	check(inst.state == "won", "and clear it", inst.state)
	for _ = 1, 30 do
		env.tick(0.1)
	end
	D.leave(player)
	for _ = 1, 100 do
		env.tick(0.1)
	end
end
check(gd.favour == fav + 6 and life.money > money, "your guild likes you more, and you were paid", gd.favour - fav)
local line = told(n1, "favour with Crimson Kite")
check(line ~= nil and string.find(line, "Member", 1, true) ~= nil, "told so, and what it's good for", line)
hall()
local first, second = talk(who[2].name), talk(who[3].name)
local place = string.lower(string.sub(tostring(inc.label), 1, 12))
check(string.find(string.lower(first), place, 1, true) ~= nil and string.find(string.lower(second), place, 1, true) ~= nil and first ~= second, "in the hall they talk about it, each their own way", first .. " / " .. second)

print("3. its wars")
local GWs = S.HunterLive.guildWars
local C = GWs.challenge
local function challenge(): any
	C.open, C.nextAt = nil, 0
	C.step(env.now())
	return C.open
end
-- (a Hunter who holds the points and puts one of theirs down every `every` quarter seconds)
local function fight(every: number): (any, any)
	S.leaveResidence(player)
	local c = challenge()
	local a = Guilds.alertById(life, c.told[player])
	local r = S.handlers.gdAct(player, session, { id = a.id })
	local w = GWs.warOf(def.id)
	check(r.ok and w ~= nil, "FIGHT THEM: the war is on", r.error)
	if not w then
		return nil, nil
	end
	local from, k = #env.pushed, 1
	for t = 1, 1400 do
		if w.state ~= "live" then
			break
		end
		local ch = player.Character
		local h = ch:FindFirstChildOfClass("Humanoid")
		h.Health = h.MaxHealth
		if every > 0 then
			if w.points[k].owner == "a" then
				k = k % 3 + 1
			end
			ch:PivotTo(CF.new(w.points[k].at + V3.new(0, 3, 0)))
			if t % every == 0 then
				local best, gap = nil, 45
				for _, m in w.foes do
					local d = (m.model.PrimaryPart.CFrame.Position - w.points[k].at).Magnitude
					if m.hum.Health > 0 and d < gap then
						best, gap = m, d
					end
				end
				if best then
					best.hum.Health = if best.warMaster then best.hum.Health - best.hum.MaxHealth / 12 else 0
				end
			end
		else
			ch:PivotTo(CF.new(w.field + V3.new(600, 3, 0)))
		end
		env.tick(0.25)
	end
	for i = from + 1, #env.pushed do
		local e = env.pushed[i].payload
		if type(e) == "table" and e.over then
			return w, e.over
		end
	end
	return w, nil
end
fav, money = gd.favour, life.money
local w1, o1 = fight(16)
check(o1 and o1.won and o1.share == nil and o1.money > 0 and life.money == money + o1.money, "a war won pays what the challenge said", o1 and o1.line)
check(o1 and o1.favour == 6 and gd.favour == fav + 6, "with favour, and the screen says so", gd.favour - fav)
hall()
first = talk(who[2].name)
check(w1 and string.find(first, w1.b.guild.short, 1, true) ~= nil or string.find(first, "fight", 1, true) ~= nil, "and the hall knows", first)
fav, money = gd.favour, life.money
local w2, o2 = fight(0)
check(o2 and not o2.won and o2.money == 0 and o2.favour == -3 and gd.favour == math.max(0, fav - 3), "nobody of yours on the field: lost, nothing paid, and it costs you", o2 and o2.line)
check(o2 and (o2.lost == nil or string.find(o2.lost, "left your guild", 1, true) ~= nil), "whoever walks out over it has a name", o2 and o2.lost)
local GW = GWs.GW
do
	-- (the same, by the rules: lost by a little)
	local close = GW.new({ id = 900, a = w1.a, b = w1.b, now = 0 })
	close.score.a, close.score.b = 200, 300
	GW.finish(close, "b", "target")
	local o = GW.outcome(close, "a")
	check(not o.won and o.money > 0 and o.money < GW.prize(w1.b.guild.tier) / 4 and o.rep == 1, "lost, but you stood your ground: part of the prize, and nobody holds it against you", o.money .. " " .. o.rep)
end
do
	-- who gets what: in it, knew of it and stayed away, never told
	local won = GW.new({ id = 901, a = w1.a, b = w1.b, now = 0 })
	won.score.a, won.score.b, won.kills.a = 300, 120, 9
	GW.finish(won, "a", "target")
	local all = GW.prize(w1.b.guild.tier)
	local there, away, untold = GW.outcome(won, "a", { went = true, told = true }), GW.outcome(won, "a", { told = true }), GW.outcome(won, "a", {})
	check(there.money == all and there.rep == 6 and there.recruit ~= nil and there.share == nil, "who fought has all of it", there.money)
	check(away.money == math.floor(all / 4) and away.rep == 1 and away.recruit == nil and away.share == "away", "who knew and stayed away has a quarter", away.money)
	check(untold.money == 0 and untold.rep == 0 and untold.share == "untold", "nobody is paid, or blamed, for a war they weren't told of", untold.money)
	GW.finish(won, "b", "target")
	check(GW.outcome(won, "a", { told = true }).money == 0 and GW.outcome(won, "a", {}).rep == 0, "lost: nothing for who stayed away, no blame for who never knew")
end
hall()
first = talk(who[2].name)
check(first ~= "" and (string.find(first, w2.b.guild.short, 1, true) ~= nil or string.find(first, "ground", 1, true) ~= nil), "they take it with you", first)

print("4. challenges left alone")
S.leaveResidence(player)
local c3 = challenge()
fav = gd.favour
local alert3 = Guilds.alertById(life, c3.told[player])
check(string.find(alert3.text, "the win is theirs", 1, true) ~= nil, "it says what no answer means", alert3.text)
local function points(g: any): number
	return Guilds.record.points(life, g, life.year)
end
local mine0, theirs0, past0, pushed0 = points(def), points(c3.from), (GW.against(life, c3.from.id) or { l = 0 }).l, #env.pushed
C.step(c3.till + 1)
check(alert3.expired and alert3.text == "Nobody answered. The win is theirs.", "nobody answers: the line is closed", alert3.text)
local past = GW.against(life, c3.from.id)
check(past and past.l == past0 + 1 and past.last == "l", "they have the win: a loss on your record against them", past and past.l)
check(points(def) == mine0 - GWs.STANDING and points(c3.from) == theirs0 + GWs.STANDING and gd.favour == fav, "your guild's standing drops a little, theirs rises; nobody blames you alone", points(def) - mine0)
local notices = {}
for i = pushed0 + 1, #env.pushed do
	local e = env.pushed[i].payload
	if type(e) == "table" and e.toast then
		table.insert(notices, e.toast)
	end
end
check(#notices == 1 and string.find(notices[1], c3.from.short, 1, true) ~= nil and string.find(notices[1], "loses standing", 1, true) ~= nil, "said once, out loud", table.concat(notices, " / "))
C.step(c3.till + 5)
check(points(def) == mine0 - GWs.STANDING, "and once only")
hall()
first = talk(who[3].name)
check(string.find(first, c3.from.short, 1, true) ~= nil, "but the hall noticed", first)
S.leaveResidence(player)
local c4 = challenge()
local no = S.handlers.gdAct(player, session, { id = Guilds.alertById(life, c4.told[player]).id, no = true })
check(no.ok and C.open == nil and gd.favour == fav and points(def) == mine0 - GWs.STANDING, "NO: that's all it takes, and it costs nothing", no.error)

print("5. rising, and leaving")
gd.favour = 40
hall()
local ask = talk(master)
local n5 = #life.log
local done = talk(master)
check(string.find(ask, "Member", 1, true) ~= nil and string.find(done, "Two of our people", 1, true) ~= nil, "its master moves you up, and says what it gives you", ask .. " / " .. done)
check(told(n5, "of Crimson Kite now") ~= nil and told(n5, "Guild Hunter") == nil, "in the guild's name, not the job's", life.log[#life.log].text)
S.leaveResidence(player)
local left = S.handlers.gdLeave(player, session)
check(left.ok and gd.guild == nil and gd.favour == 0 and gd.heard == nil, "you hand back your badge", left.error)
hall()
local after = talk(master)
check(string.find(after, "this year", 1, true) ~= nil and string.find(after, "Kite", 1, true) == nil, "and its master tells you when you may ask again", after)
for _, w in env.warnings or {} do
	if string.find(tostring(w), "failed", 1, true) then
		check(false, "no errors on the server", string.sub(tostring(w), 1, 240))
	end
end
print(if failures == 0 then "guild life: all held" else string.format("guild life: %d FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
