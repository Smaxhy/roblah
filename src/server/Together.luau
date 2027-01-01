--[[
	PLAYING TOGETHER, AND PLAYING ALONE (BitLeveling, server). The owner: "if you're having a solo
	run the game revolves more around you and with friends as well", "a better experience to
	play with your friends in a less confusing way".

	TRADE between two players in this server, with a confirm screen:
	  tradeAsk { userId }          ask someone (they get a prompt; one ask a target per 10 s)
	  tradeAnswer { userId, accept }
	  tradeSet { money, items }    what you put in (weapons, wearables, crystals, cores: the
	                               Auction House's own item kinds; server/AuctionHouse/Items).
	                               ANY change on either side clears both confirms and moves the
	                               trade's version on.
	  tradeConfirm { version }     you agree to exactly this version. When both have, the swap
	                               is checked again (each still has what they put in, each has
	                               room) and made all at once, or not at all.
	  tradeCancel, tradeState
	  No trade in a fight, a Gate, a duel or a card; one trade at a time; nothing is taken until
	  both confirmed the same version (nobody can swap an item out at the last second).

	PARTY FINDER (in the city: its board, or the Together menu):
	  partyPost { goal }  put yourself on the board (a Gate, a guild war, the world boss, just
	                      walking); partyList; partyAsk { userId } asks to join their crew (they
	                      get a prompt; yes sends the crew's own invite: server/Crews);
	                      partyUnpost. Posts last 10 minutes.

	THE SPOTLIGHT (alone in the server, or with no crew):
	  - a RIVAL forms around you (life.spot.rival: an original name, your class's opposite,
	    a rank that keeps up with yours). Now and then (never in a fight) it challenges you:
	    spotAnswer { accept } fights it in the street (server/HunterLive/NpcHunters, after you
	    alone; losing leaves you standing, never dead). Each win and loss is its story.
	  - the city's moments come to you: a break, a world boss, a Gate nearby is told to you by
	    name, first ("You're the only Hunter in the city...").
	  - (server/HunterLive/Dungeon) a walked raid you go into alone brings a partner Hunter of
	    your rank, the class your party lacks.
	WITH FRIENDS: a crew walking together is told so (one line, once), and the crew's Gates are
	shared (server/HunterLive/Dungeon's group raids: one owner for the Gate's state, everyone's
	own drops, the clear split fairly).

		Together.install(S)
		Together.step(now)   (the server's heartbeat, about once a second)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Together = {}
Together.TUNE = {
	askEvery = 10, -- seconds between two asks of the same player
	askFor = 30, -- seconds an ask stays open
	postFor = 600, -- seconds a party post stays up
	maxItems = 6, -- things a side can put in one trade
	maxMoney = 100000,
	rivalEvery = 2400, -- seconds alone before your rival comes again
	rivalFirst = 900, -- seconds alone before it first comes
	rivalLeash = 140,
}
local T = Together.TUNE

-- original rivals' names (nobody from canon)
Together.RIVALS = {
	"Kang Seo-jin", "Yoon Ha-neul", "Baek Ji-ho", "Lim Da-on", "Cha Min-gyu", "Oh Seung-ah",
	"Jeon Tae-rim", "Shin Ye-jun", "Park Ha-ram", "Moon Gyeol", "Han Ri-u", "Seol Ah-in",
}
-- the class a rival is, against yours (the one that troubles you most)
Together.FOIL = { fighter = "assassin", tanker = "mage", assassin = "tanker", ranger = "assassin", mage = "fighter", healer = "fighter" }

local S: any = nil
local trades: { [Player]: any } = {}
local asks: { [Player]: { [Player]: number } } = {}
local lastAsk: { [string]: number } = {}
local posts: { [Player]: any } = {}
local partyAsks: { [Player]: { [Player]: number } } = {}
local spot: { [Player]: any } = {}
local tradeSerial = 0

local function lifeOf(player: Player): any
	local s = S.sessions[player]
	local life = s and s.profile and s.profile.Data and s.profile.Data.life
	return if life and life.alive then life else nil
end
local function busy(player: Player): string?
	local life = lifeOf(player)
	if not life then
		return "Start a life first."
	end
	if life.battle or life.battleWith or life.duel or life.run or life.pending then
		return "Finish what you're doing first."
	end
	local ch = player.Character
	if ch and (ch:GetAttribute("Dungeon") or ch:GetAttribute("Arena")) then
		return "Not inside a Gate or a duel."
	end
	return nil
end
local function items(): any
	return S.AuctionHouse and S.AuctionHouse.items
end
local function push(player: Player?, payload: any)
	if player and player.Parent then
		pcall(S.pushTo, player, payload)
	end
end

-- ── TRADE ──
local function sideOf(t: any, player: Player): string?
	return if t.a == player then "a" elseif t.b == player then "b" else nil
end
local function viewOf(t: any, player: Player): any
	local me = sideOf(t, player) or "a"
	local them = if me == "a" then "b" else "a"
	local function side(s: string): any
		local o = t.offer[s]
		local list = {}
		for _, it in o.items do
			local okN, name = pcall(function()
				return items().name(it)
			end)
			table.insert(list, { name = if okN then name else "?", item = it })
		end
		return { name = t[s].DisplayName, money = o.money, items = list, confirmed = t.confirm[s] }
	end
	return { id = t.id, version = t.version, me = side(me), them = side(them) }
end
local function pushTrade(t: any, extra: any?)
	for _, p in { t.a, t.b } do
		local msg: any = { trade = viewOf(t, p) }
		for k, v in extra or {} do
			msg[k] = v
		end
		push(p, msg)
	end
end
local function closeTrade(t: any, why: string?)
	trades[t.a], trades[t.b] = nil, nil
	t.closed = true
	for _, p in { t.a, t.b } do
		push(p, { trade = false, toast = why })
	end
end

-- the swap, all at once (or not at all)
local function commit(t: any): (boolean, string?)
	local I = items()
	local lives = { a = lifeOf(t.a), b = lifeOf(t.b) }
	if not lives.a or not lives.b then
		return false, "A life ended."
	end
	for _, s in { "a", "b" } do
		local life, o = lives[s], t.offer[s]
		if (tonumber(life.money) or 0) < o.money then
			return false, t[s].DisplayName .. " doesn't have that much money any more."
		end
		for _, it in o.items do
			local ok, why = I.has(life, it)
			if not ok then
				return false, t[s].DisplayName .. ": " .. tostring(why)
			end
		end
	end
	-- (room: what each gets, against what each gives up; checked one at a time on a copy)
	for _, s in { "a", "b" } do
		local other = if s == "a" then "b" else "a"
		for _, it in t.offer[other].items do
			if I.canGive then
				local ok, why = I.canGive(lives[s], it)
				if ok == false then
					return false, t[s].DisplayName .. ": " .. tostring(why or "no room")
				end
			end
		end
	end
	-- take everything first, then give (a failure on taking puts back what was taken)
	local taken = { a = {}, b = {} }
	for _, s in { "a", "b" } do
		for _, it in t.offer[s].items do
			if not I.take(lives[s], it) then
				for s2, list in taken do
					for _, it2 in list do
						pcall(I.give, lives[s2], it2)
					end
				end
				return false, "Something moved. Nothing was traded."
			end
			table.insert(taken[s], it)
		end
	end
	for _, s in { "a", "b" } do
		local other = if s == "a" then "b" else "a"
		for _, it in taken[other] do
			I.give(lives[s], it)
			-- (a weapon's levels go with it: Hunter/WeaponLevels keeps them by its id)
			if it.k == "w" and type(lives[other].weaponXp) == "table" and lives[other].weaponXp[it.g] then
				lives[s].weaponXp = lives[s].weaponXp or {}
				lives[s].weaponXp[it.g] = math.max(lives[s].weaponXp[it.g] or 0, lives[other].weaponXp[it.g])
			end
		end
	end
	lives.a.money -= t.offer.a.money
	lives.b.money -= t.offer.b.money
	lives.a.money += t.offer.b.money
	lives.b.money += t.offer.a.money
	for _, s in { "a", "b" } do
		local other = if s == "a" then "b" else "a"
		lives[s].log = lives[s].log or {}
		table.insert(lives[s].log, { age = lives[s].age, text = "You traded with " .. t[other].DisplayName .. ".", kind = "trade" })
	end
	return true, nil
end

-- ── PARTY FINDER ──
Together.GOALS = { gate = "a Gate", war = "a guild war", boss = "the world boss", walk = "walking the city" }

-- ── SPOTLIGHT ──
local function alone(player: Player): boolean
	local others = 0
	for _, p in Players:GetPlayers() do
		if p ~= player and p.Character and p.Character:GetAttribute("HunterLive") then
			others += 1
		end
	end
	if others == 0 then
		return true
	end
	local Crews = S.Crews
	local crew = Crews and Crews.crewOf and Crews.crewOf(player.UserId)
	return crew == nil or #(crew.members or {}) <= 1
end
Together.alone = alone

function Together.rivalOf(life: any, seed: number?): any
	life.spot = life.spot or {}
	local sp = life.spot
	if not sp.rival then
		local n = #Together.RIVALS
		local i = ((seed or tonumber(life.id) or 1) % n) + 1
		local cls = nil
		for _, c in { "fighter", "tanker", "assassin", "ranger", "mage", "healer" } do
			if life.flags and life.flags["class_" .. c] then
				cls = c
			end
		end
		sp.rival = { name = Together.RIVALS[i], class = Together.FOIL[cls or "fighter"] or "fighter", wins = 0, losses = 0 }
	end
	return sp.rival
end

local function rankOf(player: Player): number
	local life = lifeOf(player)
	local HW = S.Engine and S.Engine.HunterWorld
	if not (life and HW) then
		return 1
	end
	local ok, r = pcall(HW.playerRank, S.sim, life)
	return if ok and r then math.max(1, r) else 1
end

local function rivalFight(player: Player)
	local st = spot[player]
	local life = lifeOf(player)
	local NH = S.HunterLive and S.HunterLive.npcHunters
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (st and life and NH and root) then
		return false, "Not now."
	end
	local rival = Together.rivalOf(life)
	-- (it keeps up with you: your rank, a little stronger after each of your wins)
	local strength = 1 + 0.06 * math.min(5, rival.losses or 0)
	local look = root.CFrame.LookVector
	local at = root.Position + Vector3.new(look.X, 0, look.Z) * 16
	local m = NH.spawn({ rank = rankOf(player), class = rival.class, name = rival.name, strength = strength, seed = rival.name }, at, {
		incident = "rival" .. player.UserId,
		only = function(kind: string, victim: any): boolean
			return kind == "player" and victim == player
		end,
		hurtBy = function(l: any): boolean
			return l == nil or l == life
		end,
		title = "Your rival",
		face = root.Position,
		onDeath = function()
			rival.losses = (rival.losses or 0) + 1
			life.money = (life.money or 0) + math.max(1, rankOf(player) * 2)
			life.log = life.log or {}
			table.insert(life.log, { age = life.age, text = string.format("You beat your rival %s in the street. They'll be back.", rival.name), kind = "rival" })
			st.fight = nil
			push(player, { toast = string.format("You beat %s! They walk off, already planning the next one.", rival.name), spotlight = { kind = "rivalDone", won = true } })
		end,
	})
	if not m then
		return false, "Not now."
	end
	m.onLethal = function(_m: any, victim: Player, h: Humanoid): boolean
		if victim ~= player then
			return false
		end
		h.Health = math.max(1, h.MaxHealth * 0.25)
		rival.wins = (rival.wins or 0) + 1
		life.log = life.log or {}
		table.insert(life.log, { age = life.age, text = string.format("Your rival %s put you on the ground, and left you there to think about it.", rival.name), kind = "rival" })
		st.fight = nil
		push(player, { toast = string.format("%s wins this round. \"Get stronger,\" they say, and leave.", rival.name), spotlight = { kind = "rivalDone", won = false } })
		task.delay(1, function()
			pcall(NH.remove, m)
		end)
		return true
	end
	st.fight = { m = m, at = os.clock() }
	return true, nil
end

function Together.step(now: number)
	-- (asks run out)
	for target, list in asks do
		for from, at in list do
			if now - at > T.askFor then
				list[from] = nil
			end
		end
	end
	for p, post in posts do
		if now - post.at > T.postFor or p.Parent == nil then
			posts[p] = nil
		end
	end
	-- (a trade whose side left, or went into a fight, closes)
	for p, t in trades do
		if not t.closed and (t.a.Parent == nil or t.b.Parent == nil or busy(t.a) or busy(t.b)) then
			closeTrade(t, "The trade was closed.")
		end
	end
	-- the spotlight
	local voice = S.HunterLive and S.HunterLive.voice
	for _, player in Players:GetPlayers() do
		local ch = player.Character
		local walkingNow = ch and ch:GetAttribute("HunterLive") and not ch:GetAttribute("Dungeon")
		local st = spot[player]
		if not st then
			st = { since = now, lastRival = now - T.rivalEvery + T.rivalFirst, together = {} }
			spot[player] = st
		end
		if walkingNow then
			local solo = alone(player)
			st.solo = solo
			-- (your rival, now and then, never in a fight or a card)
			if solo and not st.fight and not st.asked and now - st.lastRival >= T.rivalEvery and not busy(player) and (not voice or voice.may(player)) then
				local life = lifeOf(player)
				if life and rankOf(player) >= 1 then
					local rival = Together.rivalOf(life)
					st.asked = now
					st.lastRival = now
					if voice then
						voice.took(player)
					end
					push(player, { spotlight = { kind = "rival", name = rival.name, class = rival.class, wins = rival.wins or 0, losses = rival.losses or 0 }, notice = { key = "rival", level = "important", title = "YOUR RIVAL", text = rival.name .. " wants a fight. Open the Together menu to answer.", tone = "warning", ends = workspace:GetServerTimeNow() + 60 } })
				end
			end
			if st.asked and now - st.asked > 60 then
				st.asked = nil
			end
			-- (a fight that's run off)
			if st.fight then
				local m = st.fight.m
				local mr = m and m.model and m.model.PrimaryPart
				local root = ch:FindFirstChild("HumanoidRootPart")
				if not mr or m.fallen or (root and (root.Position - mr.Position).Magnitude > T.rivalLeash) then
					if mr and not m.fallen then
						pcall(S.HunterLive.npcHunters.remove, m)
						push(player, { toast = "Your rival lost you in the streets. Next time." })
					end
					st.fight = nil
				end
			end
			-- WITH FRIENDS: a crew walking together is told so, once a session
			local Crews = S.Crews
			local crew = Crews and Crews.crewOf and Crews.crewOf(player.UserId)
			if crew and #(crew.members or {}) >= 2 and not st.together[crew.id] then
				local root = ch:FindFirstChild("HumanoidRootPart")
				local near = {}
				for _, uid in crew.members do
					local o = Players:GetPlayerByUserId(uid)
					local orr = o and o ~= player and o.Character and o.Character:FindFirstChild("HumanoidRootPart")
					if orr and root and (orr.Position - root.Position).Magnitude < 60 then
						table.insert(near, o.DisplayName)
					end
				end
				local F = S.HunterLive and S.HunterLive.friends
				if #near > 0 and F and F.toldOf and F.toldOf[player] then
					st.together[crew.id] = true -- (friends: said the moment they were one party)
				elseif #near > 0 then
					st.together[crew.id] = true
					push(player, { toast = "Your party is together: " .. table.concat(near, ", ") .. ". Go into a Gate together and everyone gets their own drops." })
				end
			end
		end
	end
end

function Together.install(s: any)
	S = s
	local handlers = S.handlers
	pcall(function()
		S.Crews = S.Crews or require(script.Parent:WaitForChild("Crews"))
	end)

	-- TRADE
	function handlers.tradeAsk(player: Player, _session: any, payload: any)
		local target = type(payload) == "table" and tonumber(payload.userId) and Players:GetPlayerByUserId(payload.userId)
		if not target or target == player or not S.sessions[target] then
			return { ok = false, error = "That player isn't here." }
		end
		local why = busy(player)
		if why then
			return { ok = false, error = why }
		end
		if trades[player] or trades[target] then
			return { ok = false, error = "One trade at a time." }
		end
		local key = player.UserId .. ">" .. target.UserId
		local now = os.clock()
		if now - (lastAsk[key] or -1e9) < T.askEvery then
			return { ok = false, error = "Wait a moment before asking again." }
		end
		lastAsk[key] = now
		asks[target] = asks[target] or {}
		asks[target][player] = now
		push(target, { tradeOffer = { userId = player.UserId, name = player.DisplayName }, toast = player.DisplayName .. " wants to trade. Open the Together menu to answer." })
		return { ok = true, toast = "Trade request sent to " .. target.DisplayName .. "." }
	end

	function handlers.tradeAnswer(player: Player, _session: any, payload: any)
		local from = type(payload) == "table" and tonumber(payload.userId) and Players:GetPlayerByUserId(payload.userId)
		local at = from and asks[player] and asks[player][from]
		if asks[player] and from then
			asks[player][from] = nil
		end
		if not from or not at then
			return { ok = false, error = "That trade request ran out." }
		end
		if payload.accept ~= true then
			push(from, { toast = player.DisplayName .. " said no to the trade." })
			return { ok = true }
		end
		local why = busy(player) or busy(from)
		if why then
			return { ok = false, error = why }
		end
		if trades[player] or trades[from] then
			return { ok = false, error = "One trade at a time." }
		end
		tradeSerial += 1
		local t = { id = tradeSerial, a = from, b = player, version = 1, offer = { a = { money = 0, items = {} }, b = { money = 0, items = {} } }, confirm = { a = false, b = false } }
		trades[from], trades[player] = t, t
		pushTrade(t)
		return { ok = true, trade = viewOf(t, player) }
	end

	function handlers.tradeSet(player: Player, _session: any, payload: any)
		local t = trades[player]
		local s = t and sideOf(t, player)
		if not t or not s then
			return { ok = false, error = "No trade open." }
		end
		if type(payload) ~= "table" then
			return { ok = false, error = "Bad request." }
		end
		local life = lifeOf(player)
		local money = math.floor(tonumber(payload.money) or 0)
		if money < 0 or money > T.maxMoney or money ~= money then
			return { ok = false, error = "That amount won't do." }
		end
		if life and money > (tonumber(life.money) or 0) then
			return { ok = false, error = "You don't have that much." }
		end
		local list = {}
		local I = items()
		for i, raw in (type(payload.items) == "table" and payload.items or {}) do
			if i > T.maxItems then
				return { ok = false, error = string.format("Up to %d things a trade.", T.maxItems) }
			end
			local it, why = I.fromRequest(raw)
			if not it then
				return { ok = false, error = why }
			end
			local ok, why2 = I.has(life, it)
			if not ok then
				return { ok = false, error = why2 }
			end
			table.insert(list, it)
		end
		t.offer[s] = { money = money, items = list }
		-- (any change: both confirms go, the version moves on)
		t.confirm.a, t.confirm.b = false, false
		t.version += 1
		pushTrade(t)
		return { ok = true, trade = viewOf(t, player) }
	end

	function handlers.tradeConfirm(player: Player, _session: any, payload: any)
		local t = trades[player]
		local s = t and sideOf(t, player)
		if not t or not s then
			return { ok = false, error = "No trade open." }
		end
		if type(payload) ~= "table" or tonumber(payload.version) ~= t.version then
			return { ok = false, error = "The trade changed. Check it again, then confirm.", trade = viewOf(t, player) }
		end
		t.confirm[s] = true
		if t.confirm.a and t.confirm.b then
			local ok, why = commit(t)
			if ok then
				closeTrade(t, "Trade done.")
				for _, p in { t.a, t.b } do
					local sess = S.sessions[p]
					if sess and S.lifeResponse then
						local okR, res = pcall(S.lifeResponse, sess, { entries = {} })
						if okR and res then
							push(p, res)
						end
					end
				end
				return { ok = true, done = true }
			end
			t.confirm.a, t.confirm.b = false, false
			t.version += 1
			pushTrade(t, { toast = why })
			return { ok = false, error = why }
		end
		pushTrade(t)
		return { ok = true, trade = viewOf(t, player) }
	end

	function handlers.tradeCancel(player: Player)
		local t = trades[player]
		if t then
			closeTrade(t, player.DisplayName .. " closed the trade.")
		end
		return { ok = true }
	end

	function handlers.tradeState(player: Player)
		local t = trades[player]
		local out: any = { ok = true, trade = t and viewOf(t, player) or nil, asks = {}, people = {}, mine = {}, partyAsks = {} }
		for from in asks[player] or {} do
			table.insert(out.asks, { userId = from.UserId, name = from.DisplayName })
		end
		for from in partyAsks[player] or {} do
			table.insert(out.partyAsks, { userId = from.UserId, name = from.DisplayName })
		end
		for _, p in Players:GetPlayers() do
			if p ~= player and S.sessions[p] then
				table.insert(out.people, { userId = p.UserId, name = p.DisplayName })
			end
		end
		-- (what you could put in: the weapons in your stash)
		local life = lifeOf(player)
		local I = items()
		for _, id in (life and life.stash) or {} do
			local okN, name = pcall(function()
				return I.name({ k = "w", g = id })
			end)
			if I.fromRequest({ gear = id }) then -- (not what is nobody's to give away)
				table.insert(out.mine, { gear = id, name = if okN then name else id })
			end
		end
		out.money = life and math.floor(life.money or 0) or 0
		return out
	end

	-- PARTY FINDER
	function handlers.partyPost(player: Player, _session: any, payload: any)
		local goal = type(payload) == "table" and payload.goal
		if not Together.GOALS[goal] then
			return { ok = false, error = "Pick what you want to do." }
		end
		posts[player] = { goal = goal, at = os.clock(), rank = rankOf(player) }
		return { ok = true, toast = "You're on the party board for " .. Together.GOALS[goal] .. "." }
	end
	function handlers.partyUnpost(player: Player)
		posts[player] = nil
		return { ok = true }
	end
	function handlers.partyList(player: Player)
		local out = {}
		for p, post in posts do
			if p ~= player and p.Parent then
				local crew = S.Crews and S.Crews.crewOf and S.Crews.crewOf(p.UserId)
				table.insert(out, { userId = p.UserId, name = p.DisplayName, goal = post.goal, goalText = Together.GOALS[post.goal], rank = post.rank, crew = crew and #(crew.members or {}) or 1 })
			end
		end
		table.sort(out, function(x, y)
			return x.name < y.name
		end)
		-- (and the friends here: meet them in the city)
		local friends = {}
		for _, p in Players:GetPlayers() do
			if p ~= player then
				local ok, yes = pcall(player.IsFriendsWith, player, p.UserId)
				if ok and yes then
					table.insert(friends, { userId = p.UserId, name = p.DisplayName })
				end
			end
		end
		return { ok = true, posts = out, mine = posts[player] and posts[player].goal or nil, friends = friends, goals = Together.GOALS }
	end
	function handlers.partyAsk(player: Player, _session: any, payload: any)
		local target = type(payload) == "table" and tonumber(payload.userId) and Players:GetPlayerByUserId(payload.userId)
		if not target or target == player or not posts[target] then
			return { ok = false, error = "They're not looking for a party any more." }
		end
		local key = "p" .. player.UserId .. ">" .. target.UserId
		if os.clock() - (lastAsk[key] or -1e9) < T.askEvery then
			return { ok = false, error = "Wait a moment before asking again." }
		end
		lastAsk[key] = os.clock()
		partyAsks[target] = partyAsks[target] or {}
		partyAsks[target][player] = os.clock()
		push(target, { partyAsk = { userId = player.UserId, name = player.DisplayName }, toast = player.DisplayName .. " wants to join your party. Open the Together menu to answer." })
		return { ok = true, toast = "Asked " .. target.DisplayName .. "." }
	end
	function handlers.partyAnswer(player: Player, session: any, payload: any)
		local from = type(payload) == "table" and tonumber(payload.userId) and Players:GetPlayerByUserId(payload.userId)
		local at = from and partyAsks[player] and partyAsks[player][from]
		if partyAsks[player] and from then
			partyAsks[player][from] = nil
		end
		if not from or not at or os.clock() - at > T.askFor then
			return { ok = false, error = "That request ran out." }
		end
		if payload.accept ~= true then
			push(from, { toast = player.DisplayName .. " has a full party right now." })
			return { ok = true }
		end
		-- (the crew's own invite: they answer it like any crew invite)
		if handlers.crewInvite then
			return handlers.crewInvite(player, session, { userId = from.UserId })
		end
		return { ok = false, error = "Parties aren't open on this server." }
	end

	-- SPOTLIGHT
	function handlers.spotAnswer(player: Player, _session: any, payload: any)
		local st = spot[player]
		if not st or not st.asked then
			return { ok = false, error = "Nobody's waiting for you." }
		end
		st.asked = nil
		if type(payload) ~= "table" or payload.accept ~= true then
			return { ok = true, toast = "\"Coward,\" your rival says. \"Next time, then.\"" }
		end
		local why = busy(player)
		if why then
			return { ok = false, error = why }
		end
		local ok, why2 = rivalFight(player)
		return { ok = ok, error = why2, toast = if ok then "Your rival steps out of the crowd." else nil }
	end
	-- (all = true: the whole "Players here" page in one answer. It was three questions, one after the other)
	function handlers.spotState(player: Player, _session: any, payload: any)
		local life = lifeOf(player)
		local st = spot[player]
		local rival = life and Together.rivalOf(life)
		local all = type(payload) == "table" and payload.all == true
		return { ok = true, tr = if all then handlers.tradeState(player) else nil, party = if all then handlers.partyList(player) else nil, solo = st and st.solo or false, asked = st and st.asked ~= nil or false, rival = rival and { name = rival.name, class = rival.class, wins = rival.wins or 0, losses = rival.losses or 0 } or nil }
	end

	Players.PlayerRemoving:Connect(function(p)
		local t = trades[p]
		if t then
			closeTrade(t, p.DisplayName .. " left.")
		end
		posts[p] = nil
		asks[p] = nil
		partyAsks[p] = nil
		local st = spot[p]
		if st and st.fight and st.fight.m and S.HunterLive and S.HunterLive.npcHunters then
			pcall(S.HunterLive.npcHunters.remove, st.fight.m)
		end
		spot[p] = nil
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 1 then
			acc = 0
			pcall(Together.step, os.clock())
		end
	end)
	-- (tests)
	Together._trades, Together._spot, Together._posts = trades, spot, posts
	Together.rivalFight = rivalFight
	return Together
end

return Together
