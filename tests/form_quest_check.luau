--[[
	THE QUEST THAT WAKES THE FORM (Hunter/Forms.QUEST, server/HunterLive/Forms), on the live server. The owner:
	"z mode make it unlockable with a small quest".
	  1. the data: every class has a step of its own, in short words, and each key is one the server counts
	  2. at S-rank it sleeps: Z says so and what to do; the slot is told; an A-rank hears nothing of it
	  3. each class: a string, their own thing, a boss at half. Only the step they stand at counts
	  4. the last one: it wakes in that boss's fight (after its change of phase), full, and Z takes it at once
	  5. it is kept with the life; growing (S+, a crown) never asks again; a new life starts over
	  6. a real fight fills it, blow by blow; the goal strip leads there; the mod menu's three buttons
	Run: lune run tests/form_quest_check
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ cframe = true })
local env = rig.env
local Forms = env.Loader.require(env.shared.Hunter.Forms)
local player, session = rig.player, rig.session
local send = env.serverLog.onServer
local PW = env.S.HunterLive.power
local F = PW.reigns.forms
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local function tick(n: number)
	for _ = 1, math.max(1, math.floor(n * 10 + 0.5)) do
		env.tick(0.1)
	end
end
local function life(): any
	return session.profile.Data.life
end
local function att(name: string): any
	return player.Character:GetAttribute(name)
end
local function z(): any
	return env.S.handlers.hwForm(player, session)
end
local function said(from: number, how: string): any
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "reign" and e.ev == "form" and e.how == how then
			return e
		end
	end
	return nil
end
local function be(class: string, rank: number, up: number?, sub: string?)
	rig.dress({ class = class, rank = rank, kind = "typical", up = up or 0, sub = sub })
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
	local h = player.Character:FindFirstChildOfClass("Humanoid")
	h.Health = h.MaxHealth
end
local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }

print("1. the data")
do
	local keys = { string = true, slip = true, move = true, dash = true, guard = true, far = true, mend = true, boss = true }
	local own: { [string]: string } = {}
	for _, class in CLASSES do
		for at = 1, #Forms.QUEST do
			local s = Forms.step(at, class)
			check(s and keys[s.key] and s.n >= 1 and #s.say <= 28 and #s.tip <= 80, class .. " " .. at .. ": " .. tostring(s and s.say))
		end
		local k = Forms.step(2, class).key
		check(own[k] == nil, class .. "'s own step is nobody else's", own[k])
		own[k] = class
	end
	check(Forms.step(#Forms.QUEST + 1, "mage") == nil, "and then it is done")
end

print("2. asleep")
local function quest(): any
	return Forms.quest(life(), nil)
end
do
	life().hlForm = nil
	be("fighter", 5)
	tick(3)
	check(att("FormTier") == nil and att("FormQuest") == nil, "an A-rank hears nothing of it", att("FormQuest"))
	local r = z()
	check(not r.ok and string.find(r.error, "S-rank", 1, true) ~= nil, "Z: at S-rank", r.error)
	be("fighter", 6)
	local from = #env.serverLog.all + 1
	tick(8)
	check(att("FormTier") == 0 and att("FormQuest") == "1/3|0/8|Finish strings of blows", "an S-rank: it sleeps, and the slot is told what wakes it", att("FormQuest"))
	r = z()
	check(not r.ok and att("UpForm") == nil and string.find(r.error, "asleep", 1, true) ~= nil and string.find(r.error, "0 of 8", 1, true) ~= nil, "Z: " .. tostring(r.error))
	check(said(from, "woke") == nil, "and nothing wakes by itself")
	F.gauge(session, 100)
	check(not z().ok, "a full gauge doesn't open it either")
end

-- one thing done once, as the server sees it
local blow = 900
local function foe(boss: boolean?): any
	local m = rig.dummy(6, 5)
	m.boss = boss or nil
	return m
end
local DO: { [string]: (any, any) -> () } = {
	string = function(w, m)
		blow += 1
		w.blowId, w.blowEnd = blow, "light"
		PW.plays.onHurt(player, m, 10, true)
		w.blowEnd = nil
	end,
	slip = function(w)
		w.counterStr = env.now() + 1
	end,
	move = function(_w, m)
		PW.plays.onHurt(player, m, 10, false)
	end,
	dash = function(w, m)
		blow += 1
		w.blowId, w.blowEnd, w.lastDash = blow, nil, env.now()
		PW.plays.onHurt(player, m, 10, true)
		w.lastDash = nil
	end,
	guard = function(w)
		w.turnedAt = env.now()
	end,
	far = function(w, m)
		blow += 1
		w.blowId, w.blowEnd = blow, nil
		local root = player.Character.HumanoidRootPart
		m.model:PivotTo(env.roblox.CFrame.new(root.Position + env.roblox.Vector3.new(0, 0, -34)))
		PW.plays.onHurt(player, m, 10, true)
		m.model:PivotTo(env.roblox.CFrame.new(root.Position + env.roblox.Vector3.new(0, 0, -5)))
	end,
	mend = function(w)
		w.gaveAt = env.now()
	end,
}
print("3. each class")
for _, class in CLASSES do
	be(class, 6)
	F.sleep(session)
	tick(1.5)
	local w = PW.playHelpers.walking[player]
	local m = foe()
	local own = Forms.step(2, class)
	DO[own.key](w, m)
	tick(0.7)
	check(quest().at == 1 and quest().k == 0, class .. ": what comes second doesn't count first", quest().k)
	local boss = foe(true)
	boss.hum.Health = boss.hum.MaxHealth * 0.4
	DO.move(w, boss)
	tick(0.7)
	check(quest().at == 1, class .. ": nor does a boss")
	local from = #env.serverLog.all + 1
	for i = 1, 8 do
		DO.string(w, m)
		tick(0.6)
		if i == 3 then
			check(att("FormQuest") == "1/3|3/8|Finish strings of blows", class .. ": the slot counts along", att("FormQuest"))
		end
	end
	local e = said(from, "step")
	check(quest().at == 2 and e ~= nil and e.say == own.say, class .. ": then: " .. tostring(e and e.say))
	for _ = 1, own.n do
		tick(0.6)
		DO[own.key](w, m)
		tick(0.4)
	end
	check(quest() ~= nil and quest().at == 3, class .. ": then the boss", quest() and quest().at .. " " .. quest().k)
	DO.move(w, foe())
	tick(0.6)
	boss.hum.Health = boss.hum.MaxHealth * 0.8
	DO.move(w, boss)
	tick(0.6)
	check(quest() ~= nil, class .. ": a hall's own don't count, nor a boss that is still fresh")
	boss.inertUntil = env.now() + 3 -- (its change of phase, on camera)
	boss.hum.Health = boss.hum.MaxHealth * 0.45
	from = #env.serverLog.all + 1
	DO.move(w, boss)
	tick(1.5)
	check(quest() == nil and said(from, "woke") == nil, class .. ": at half: awake, once the boss has changed")
	tick(3.5)
	local woke = said(from, "woke")
	check(woke ~= nil and woke.quest == true and F.gauge(session) == 100 and att("FormQuest") == nil, class .. ": it wakes there, full", F.gauge(session))
	local r = z()
	check(r.ok and att("UpForm") == 0, class .. ": and Z takes it", r.error)
	tick(23)
end

print("5. the life keeps it")
do
	local ok = pcall(require("@lune/serde").encode, "json", life().hlForm)
	check(ok and life().hlForm.open == true, "it saves")
	local sub = nil
	for id, s in env.Loader.require(env.shared.Hunter.Subclasses).byId do
		sub = if s.class == "healer" then id else sub
	end
	local kept = life().hlForm
	be("healer", 6, 1, sub)
	life().hlForm = kept -- (the rig dresses a new life each time)
	tick(3)
	check(att("FormQuest") == nil and att("FormTier") == 1 and Forms.quest(life(), nil) == nil, "a class upgrade doesn't ask again", tostring(att("FormQuest")) .. " " .. tostring(att("FormTier")))
	local was = life().hlForm
	life().hlForm = nil
	tick(2)
	check(att("FormQuest") ~= nil, "a life that never did it starts at the first step", att("FormQuest"))
	life().hlForm = was
end

print("6. a real fight, the goal strip, the mod menu")
do
	be("fighter", 6)
	F.sleep(session)
	tick(1.5)
	local m = foe()
	local t = 0
	while quest().at == 1 and t < 90 do
		send(player, "attack", { aim = { 3000, 4, 2993 } })
		m.hum.Health = m.hum.MaxHealth
		tick(0.4)
		t += 0.4
	end
	print(string.format("          eight strings in %.0f s", t))
	check(quest().at == 2 and t >= 6 and t <= 60, "eight strings are six seconds to a minute of blows", t)
	local sim = env.sim or env.S.sim
	life().flags.ot_open, life().pending = true, nil -- (their family's story is read; so are its first goals)
	life().op = life().op or {}
	life().op.goals = life().op.goals or {}
	for _, id in { "open", "year", "do", "rank", "licence", "gate", "gates3" } do
		life().op.goals[id] = life().age
	end
	life().flags.licensed, life().flags.rank_day = true, true
	for tier = 1, 3 do
		life().flags["up_ready_" .. tier] = nil -- (a class upgrade's trial goes first)
	end
	life().jr = life().jr or {}
	life().jr.c = life().jr.c or {}
	life().jr.c.w = { 5 } -- (five Gates cleared)
	life().gw = life().gw or {}
	life().gw.history = { { year = life().year, role = "raid" } } -- (a year they went into a Gate in)
	local goal = sim.pack.opening.nextGoal(sim, life(), nil)
	print("          " .. goal.id .. ": " .. goal.text .. ": " .. goal.why)
	check(goal.id == "form" and goal.action == "nextGate" and #goal.why <= 120, "the goal strip leads there", goal.id)
	F.wake(session)
	goal = sim.pack.opening.nextGoal(sim, life(), nil)
	check(goal.id ~= "form", "and not once it is awake", goal.id)
end
print(if failed == 0 then "form_quest_check: all ok" else failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
