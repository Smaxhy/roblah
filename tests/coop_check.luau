--[[
	PLAYING TOGETHER, AND ALONE (BitLeveling).
		lune run tests/coop_check

	  1. trading (server/Together): ask, answer, put things in, a change clears both confirms,
	     a confirm only holds for the version it saw, the swap is all or nothing (an item gone
	     since: nothing moves), money and weapons change hands, no trade in a fight
	  2. the party finder: post, list (with friends here), ask to join, the answer sends the
	     crew's own invite
	  3. the solo spotlight: a rival forms around you and challenges you when you're alone; its
	     fight is after you only and never ends the life; a walked raid gone into alone brings a
	     partner of your rank and the class you lack (server/HunterLive/Dungeon.partnerFor)
	  4. with friends: a crew walking together is told so; the server's cap is 16 (the place file
	     and the join check)
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local fs = require("@lune/fs")
local LiveRig = require("./live_rig")

local env = LiveRig.boot({ players = 3 })
local check, roblox, Loader, S = env.check, env.roblox, env.Loader, env.S
local server = env.server
local V3 = roblox.Vector3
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
for i = 1, 3 do
	local life = licensed(i * 100 + 7)
	if life then
		env.setLife(i, life)
	end
end

local okLive, errLive = env.install()
check(okLive, "the live server installs", errLive)
if not okLive then
	process.exit(1)
end
local okAH, errAH = pcall(function()
	Loader.require(server.HunterMarket).install(S)
end)
check(okAH and S.AuctionHouse and S.AuctionHouse.items, "the Auction House's items are there (the trade's own kinds)", errAH)
-- (crews: its forever-loop of a task is left out here, the rig's task.wait doesn't wait)
env.holdHeartbeat = true
S.sessionOf = S.sessionOf or function(uid: number): any
	for p, sess in S.sessions do
		if p.UserId == uid then
			return sess
		end
	end
	return nil
end
S.say = S.say or function(x: string): string
	return x
end
local okC, errC = pcall(function()
	local tsk = Loader.globals.task
	local spawn0 = tsk.spawn
	tsk.spawn = function() end
	local ok, err = pcall(function()
		Loader.require(server.Crews).install(S)
	end)
	tsk.spawn = spawn0
	assert(ok, err)
end)
check(okC, "crews install", errC)
local Together = Loader.require(server.Together)
local okT, errT = pcall(Together.install, S)
check(okT and S.handlers.tradeAsk and S.handlers.partyPost and S.handlers.spotAnswer, "server/Together installs", errT)
env.flush()
local P = env.players
for i = 1, 3 do
	S.handlers.hwWalk(P[i], env.sessions[i], { on = true })
	env.advance(0.3)
end

-- ── 1. trading ──
print("1. trading")
local A, B = P[1], P[2]
local la, lb = env.lives[1], env.lives[2]
la.money, lb.money = 50, 20
la.stash = la.stash or {}
local Weapons = HW.weapons()
local wid = nil
for _, w in Weapons.list do
	if not w.unique then
		local id = Weapons.gearId and Weapons.gearId(w.id, 1, false) or nil
		if id and env.pack.gear[id] then
			wid = id
			break
		end
	end
end
check(wid ~= nil, "a weapon to trade", wid)
if wid then
	table.insert(la.stash, wid)
end
local ask = S.handlers.tradeAsk(A, env.sessions[1], { userId = B.UserId })
check(ask.ok, "player 1 asks player 2 to trade", ask.error)
local again = S.handlers.tradeAsk(A, env.sessions[1], { userId = B.UserId })
check(not again.ok, "asking again at once is refused (no spam)")
local offered = false
for _, e in env.pushed do
	if e.player == B and type(e.payload) == "table" and e.payload.tradeOffer then
		offered = true
	end
end
check(offered, "player 2 is asked")
local ans = S.handlers.tradeAnswer(B, env.sessions[2], { userId = A.UserId, accept = true })
check(ans.ok and ans.trade and ans.trade.version == 1, "player 2 says yes: the trade screen opens", ans.error)
local setA = S.handlers.tradeSet(A, env.sessions[1], { money = 10, items = { { kind = "weapon", gear = wid } } })
check(setA.ok and #setA.trade.me.items == 1 and setA.trade.me.money == 10, "player 1 puts in a weapon and 10 million", setA.error)
local tooMuch = S.handlers.tradeSet(B, env.sessions[2], { money = 999 })
check(not tooMuch.ok, "nobody can put in money they don't have")
local setB = S.handlers.tradeSet(B, env.sessions[2], { money = 5 })
check(setB.ok, "player 2 puts in 5 million")
local v = setB.trade.version
local c1 = S.handlers.tradeConfirm(A, env.sessions[1], { version = v })
check(c1.ok and not c1.done, "player 1 confirms")
-- a change after a confirm: both confirms go
local setB2 = S.handlers.tradeSet(B, env.sessions[2], { money = 1 })
check(setB2.ok and setB2.trade.them.confirmed == false and setB2.trade.version > v, "a change clears both confirms and moves the version on")
local stale = S.handlers.tradeConfirm(B, env.sessions[2], { version = v })
check(not stale.ok, "a confirm of an old version is refused (no last-second swap)")
local v2 = setB2.trade.version
-- the item gone before the swap: nothing moves
local at = table.find(la.stash, wid)
table.remove(la.stash, at)
S.handlers.tradeConfirm(A, env.sessions[1], { version = v2 })
local failed = S.handlers.tradeConfirm(B, env.sessions[2], { version = v2 })
check(not failed.ok and la.money == 50 and lb.money == 20, "an item gone since: the swap is refused and nothing moves", failed.error)
table.insert(la.stash, wid)
local st = S.handlers.tradeState(A)
local v3 = st.trade and st.trade.version
S.handlers.tradeConfirm(A, env.sessions[1], { version = v3 })
local done = S.handlers.tradeConfirm(B, env.sessions[2], { version = v3 })
check(done.ok and done.done, "both confirm the same version: the trade is made", done.error)
check(la.money == 50 - 10 + 1 and lb.money == 20 - 1 + 10, string.format("the money moved (%d, %d)", la.money, lb.money))
check(table.find(la.stash, wid) == nil and ((lb.stash and table.find(lb.stash, wid)) or (lb.gear and lb.gear.weapon == wid)), "the weapon moved")
-- not in a fight
lb.battle = { boss = "x" }
local busyAsk = S.handlers.tradeAsk(B, env.sessions[2], { userId = A.UserId })
check(not busyAsk.ok, "no trading in the middle of a fight", busyAsk.error)
lb.battle = nil

-- ── 2. party finder ──
print("2. the party finder")
local post = S.handlers.partyPost(A, env.sessions[1], { goal = "gate" })
check(post.ok, "player 1 posts: looking for a Gate party")
local list = S.handlers.partyList(B)
check(list.ok and #list.posts == 1 and list.posts[1].name == A.DisplayName and list.posts[1].goalText, "player 2 sees it on the board, with what they want to do")
check(type(list.friends) == "table", "and the board lists friends in this server too")
local pa = S.handlers.partyAsk(B, env.sessions[2], { userId = A.UserId })
check(pa.ok, "player 2 asks to join", pa.error)
local pans = S.handlers.partyAnswer(A, env.sessions[1], { userId = B.UserId, accept = true })
check(pans and pans.ok ~= false, "player 1 says yes: the crew's own invite goes out", pans and pans.error)
local crewInvite = false
for _, e in env.pushed do
	if e.player == B and type(e.payload) == "table" and e.payload.crewInvite then
		crewInvite = true
	end
end
check(crewInvite, "player 2 gets the crew invite")
local joined = S.handlers.crewRespond(B, env.sessions[2], { userId = A.UserId, accept = true })
check(joined and joined.ok ~= false, "player 2 joins the crew", joined and joined.error)

-- ── 3. the solo spotlight ──
print("3. the solo spotlight")
local C = P[3]
local lc = env.lives[3]
local rival = Together.rivalOf(lc)
check(rival and type(rival.name) == "string" and rival.class ~= nil, "a rival forms around you (an original name, the class that troubles yours)", rival and rival.name)
-- (alone: the others leave the city)
for i = 1, 2 do
	pcall(function()
		P[i].Character:SetAttribute("HunterLive", nil)
	end)
end
check(Together.alone(C), "player 3 is alone in the city")
local stC = Together._spot[C]
if not stC then
	Together.step(env.now())
	stC = Together._spot[C]
end
stC.lastRival = env.now() - Together.TUNE.rivalEvery - 1
Together.step(env.now())
check(stC.asked ~= nil, "alone a while, your rival challenges you")
local fight = S.handlers.spotAnswer(C, env.sessions[3], { accept = true })
check(fight.ok and stC.fight and stC.fight.m, "you take it: the rival steps out of the crowd", fight.error)
if stC.fight then
	local m = stC.fight.m
	check(m.only("player", C) and not m.only("player", A), "it fights you alone")
	local h = C.Character:FindFirstChildOfClass("Humanoid")
	local saved = m.onLethal(m, C, h)
	check(saved and h.Health > 0 and lc.alive and (rival.wins or 0) == 1, "losing to it leaves you standing (its win, its story), never dead")
end
-- a walked raid gone into alone brings a partner
local Dg = S.HunterLive and S.HunterLive.dungeons
check(Dg and Dg.partnerFor, "the Dungeon knows the spotlight's partner")
if Dg and Dg.partnerFor then
	lc.flags.class_mage = true
	local p = Dg.partnerFor({ raid = true, hostLife = lc, id = 1 })
	local rank = HW.playerRank(env.sim, lc)
	if rank >= 2 then
		check(p and p.class == "healer" and p.rank == rank and p.key == "ally:spotlight", "alone in a walked raid: a partner of your rank, a healer for a mage", p and p.name)
	else
		check(p == nil, "an E-rank's first Gates stay theirs alone")
	end
	check(Dg.partnerFor({ raid = true, hostLife = lc, story = true }) == nil, "never in a story's Gate")
	lc.flags.class_mage = nil
end

-- ── 4. with friends; the server's cap ──
print("4. with friends; the cap")
for i = 1, 2 do
	pcall(function()
		P[i].Character:SetAttribute("HunterLive", true)
		P[i].Character:PivotTo(roblox.CFrame.new(V3.new(100, 4, 100 + i * 5)))
	end)
end
Together.step(env.now() + 1)
local told = false
for _, e in env.pushed do
	if e.player == A and type(e.payload) == "table" and type(e.payload.toast) == "string" and string.find(e.payload.toast, "Your party is together", 1, true) then
		told = true
	end
end
check(told, "a crew walking together is told so")
local project = fs.readFile("games/BitLeveling.project.json")
check(string.find(project, '"MaxPlayers"%s*:%s*16') ~= nil, "the place file holds 16 players")
local serverInit = fs.readFile("src/server/init.luau")
check(string.find(serverInit, "City full (16)", 1, true) ~= nil, "and the server turns away a 17th")

local fails = env.fails()
print(if fails == 0 then "coop_check: trading, the party finder, the spotlight and the cap hold." else string.format("coop_check: %d failed", fails))
process.exit(if fails == 0 then 0 else 1)
