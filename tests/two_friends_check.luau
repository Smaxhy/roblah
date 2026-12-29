--[[
	TWO FRIENDS, FROM THE TITLE TO THE HAUL. Mina plays with the real screens (the app and the walked city on
	the UI rig, tools/ui/rig); Kai is a second player on the same real server. What each of them is told, and
	what stands on Mina's screen, is looked at the way they would.
		lune run tests/two_friends_check                 pc
		lune run tests/two_friends_check phone
		lune run tests/two_friends_check pc DIR          also writes a picture's dump at each moment to DIR
		                                                 (node tools/gui_render/shoot.js draws them), and a
		                                                 diary of every word either of them got
	Exit code 1 on any failure.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local Rig = require("../tools/ui/rig")

local DEVICE = process.args[1] or "pc"
local DIR = process.args[2]
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local pending: { any } = {}
if DIR then
	fs.writeDir(DIR)
end

local failures = 0
local function check(ok: any, msg: string, detail: any?): boolean
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		failures += 1
	end
	return ok and true or false
end
local function diary(line: string)
	if DIR then
		print("      | " .. line)
	end
end
local function plain(s: string): string
	return (string.gsub(string.gsub(s, "<[^>]*>", ""), "%s+", " "))
end

-- every word that stands on Mina's screen; with `new`, only what wasn't there at the last look
local before: { [string]: boolean } = {}
local function words(): { string }
	local out = {}
	for _, d in h.realPlayerGui:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and d.TextTransparency < 0.85 and h.visible(d) then
			table.insert(out, plain(d.Text))
		end
	end
	return out
end
local function look(tag: string)
	local now, news = {}, {}
	for _, w in words() do
		if not now[w] then
			now[w] = true
			if not before[w] and #w > 1 then
				table.insert(news, w)
			end
		end
	end
	before = now
	if DIR then
		diary("MINA SEES (" .. tag .. "): " .. table.concat(news, " / "))
		local json = Rig.dump(h, tag)
		table.insert(pending, { path = DIR .. "/" .. tag .. ".json", data = json })
	end
end
local function onScreen(text: string): boolean
	local want = string.upper(text)
	for _, w in words() do
		if string.find(string.upper(w), want, 1, true) then
			return true
		end
	end
	return false
end

-- the innermost button on the screen with this word on it
local function press(text: string): boolean
	local want = string.upper(text)
	local best, bestN = nil, math.huge
	for _, d in h.realPlayerGui:GetDescendants() do
		if d:IsA("GuiButton") and h.visible(d) then
			local hit = d:IsA("TextButton") and string.find(string.upper(d.Text), want, 1, true) ~= nil
			for _, l in d:GetDescendants() do
				hit = hit or ((l:IsA("TextLabel") or l:IsA("TextButton")) and string.find(string.upper(l.Text), want, 1, true) ~= nil)
			end
			local n = #d:GetDescendants()
			if hit and n < bestN then
				best, bestN = d, n
			end
		end
	end
	return best ~= nil and h.press(h.wrap(best))
end

local mark = 0
-- what the server told one of them since the last time, in words
local function told(p: any, name: string, since: number?)
	if not DIR then
		return
	end
	local seen = {}
	local function text(v: any, key: string?, deep: number, out: { string })
		if deep > 4 then
			return
		end
		if type(v) == "string" and #v > 3 and string.find(v, " ", 1, true) and key ~= "at" then
			table.insert(out, plain(v))
		elseif type(v) == "table" then
			for k, x in v do
				if k ~= "life" and k ~= "view" and k ~= "bag" and k ~= "log" and k ~= "dungeon" and k ~= "meta" then
					text(x, tostring(k), deep + 1, out)
				end
			end
		end
	end
	for i = (since or mark) + 1, #h.pushes do
		local e = h.pushes[i]
		if e.player == p and type(e.payload) == "table" then
			local out = {}
			text(e.payload, nil, 0, out)
			local line = (e.payload.fx and ("[" .. tostring(e.payload.fx) .. "] ") or "") .. table.concat(out, " / ")
			if #out > 0 and not seen[line] then
				seen[line] = true
				diary(name .. " IS TOLD: " .. string.sub(line, 1, 220))
			end
		end
	end
end

Rig.run(h, function()
	local ok, err = pcall(function()
		do
			-- (up before the app, so that both have a life in it; the app's helper would start it again)
			local Server = h.require(h.serverRoot)
			Server.start()
			Server.start = function() end
		end
		local S = h.S
		if not check(S and S.HunterLive and S.HunterLive.dungeons, "the server is up") then
			return
		end
		local sim, HW = S.sim, S.Engine.HunterWorld
		local D = S.HunterLive.dungeons
		D.forceGoal = "clear"
		local me: any = nil
		for _ = 1, 100 do
			for p in S.sessions do
				me = p
			end
			if me then
				break
			end
			h.wait(0.2)
		end
		if not check(me ~= nil, "Mina's save is open") then
			return
		end
		-- (every answer to a press that has to do with friends)
		for _, name in { "frJoin", "frGo", "frCall", "frAnswer", "frBack", "frBackTo", "meetFriend", "fsAsk", "hwRespond", "raidChoice", "dungeonLeave", "dungeonEnter" } do
			local inner = S.handlers[name]
			if inner then
				S.handlers[name] = function(p: any, ...)
					local a = inner(p, ...)
					if type(a) == "table" then
						diary(string.format("(%s, %s: %s)", if p == me then "Mina" else "Kai", name, if a.ok then "ok" .. (if a.toast then ", " .. tostring(a.toast) else "") else tostring(a.error)))
					end
					return a
				end
			end
		end
		me.Name = "Mina"
		-- (what the server sends to her goes straight to the app: listened to as well)
		for _, d in h.sharedRoot:FindFirstChild("Remotes"):GetChildren() do
			if d:IsA("RemoteEvent") then
				d.OnClientEvent:Connect(function(data)
					table.insert(h.pushes, { player = me, payload = data })
				end)
			end
		end
		-- (and what her screen sends goes to the server as Roblox would bring it)
		h.roblox.implementMethod("RemoteEvent", "FireServer", function(ev, action: any, data: any)
			local sigs = h.signalsOf[h.wrap(ev)]
			local sig = sigs and sigs.OnServerEvent
			if sig then
				sig:Fire(me, action, data)
			end
		end)
		local kaiCall, kai = h.addPlayer("Kai", 802)
		h.wait(0.3)
		h.befriend(me.UserId, 802)
		local function life(p: any, first: string, class: string, seed: number): any
			local l = sim:newLife({ seed = seed, difficulty = "normal" })
			l.first = first
			l.age, l.year, l.form = 24, 6, "hunter_c"
			l.flags.awakened, l.flags.licensed, l.flags["class_" .. class] = true, true, true
			l.pending, l.queue, l.scheduled = nil, {}, {}
			for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
				l.stats[key] = math.floor(sim:statCap(l, key) * 0.5)
			end
			l.stats[sim.vital] = sim:maxHealthOf(l)
			l.money = 5000
			HW.state(l).mode = "normal"
			local s = S.sessions[p]
			s.profile.Data.life = l
			s.profile.Data.flags = s.profile.Data.flags or {}
			s.profile.Data.flags.seenIntro = true
			return l
		end
		life(me, "Mina", "fighter", 5101)
		life(kai, "Kai", "healer", 5102)
		kaiCall("hello", { openingFinished = true })
		kaiCall("openingDone", { openingFinished = true })
		h.wait(0.5)
		local r = kaiCall("hwWalk", { on = true })
		check(r and r.ok, "Kai is out in the city already", r and r.error)
		S.HunterLive.homes.forget(kai)
		local Map = h.require(h.serverRoot.HunterLive.Map)
		local street = (Map.home or Map.ORIGIN) + Vector3.new(0, 4, 0)
		local function put(p: any, at: Vector3)
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root then
				root.CFrame = CFrame.new(at)
			end
		end
		local function at(p: any): any
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			return root and root.CFrame.Position
		end
		local function hum(p: any): any
			return p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		end
		put(kai, street + Vector3.new(160, 0, 0))

		print("1. the title")
		h.startApp()
		local HL: any = h.require(h.clientRoot.HunterLive)
		h.vtask.spawn(function()
			pcall(HL.start)
		end)
		h.wait(2)
		check(h.has("Tile_CONTINUE"), "Mina's title is up, with CONTINUE")
		h.wait(4)
		look("1-title")
		check(onScreen("Kai is here"), "it says that Kai is here")

		print("2. finding each other")
		check(h.press("Tile_FRIENDS"), "she presses WITH FRIENDS")
		h.wait(1.5)
		look("2-with-friends")
		check(onScreen("Kai"), "Kai is in it")
		mark = #h.pushes
		local went = false
		went = h.press("Go")
		h.wait(2.5)
		h.settle()
		look("3-after-the-press")
		told(me, "MINA")
		told(kai, "KAI")
		local a, b = at(me), at(kai)
		check(went and a and b and (a - b).Magnitude < 40, "one press on his name, and she stands by him", a and b and (a - b).Magnitude or "she isn't in the city")
		check(onScreen("You're with Kai") and onScreen("TO A GATE"), "and she is asked at once whether they want a Gate")
		if not (at(me)) then
			h.closeSheets()
			h.press("Tile_CONTINUE")
			h.wait(0.5)
			h.actions.walkCity()
			h.wait(2)
			S.HunterLive.homes.forget(me)
			put(me, street + Vector3.new(150, 0, 0))
		end

		print("3. together in the city")
		mark = #h.pushes
		h.wait(9)
		look("4-city-together")
		told(me, "MINA")
		told(kai, "KAI")
		local crew = S.Crews.crewOf(me.UserId)
		check(crew and table.find(crew.members, 802) ~= nil, "they are one party by themselves")

		print("4. a Gate")
		local inc = S.HunterLive.spawn({ kind = "gate", rank = 3 })
		h.wait(0.5)
		mark = #h.pushes
		put(kai, inc.pos + Vector3.new(6, 3, 6))
		put(me, inc.pos + Vector3.new(200, 3, 6))
		h.wait(0.3)
		do
			local l = S.sessions[me].profile.Data.life
			diary(string.format("Mina: pending %s, at home %s, walks %s, mates %d", tostring(l.pending), tostring(me.Character and me.Character:GetAttribute("AtHome")), tostring(me.Character and me.Character:GetAttribute("HunterLive")), #S.HunterLive.friends.mates(me)))
		end
		r = kaiCall("hwRespond", { id = inc.id })
		diary("Kai steps up: " .. tostring(r and r.ok) .. " " .. tostring(r and (r.error or r.toast)))
		-- (how long she waits for the line about it)
		local function until_(what: () -> boolean, most: number): number?
			local t0 = h.now()
			while h.now() - t0 < most do
				if what() then
					return h.now() - t0
				end
				h.wait(0.1)
			end
			return nil
		end
		local took = until_(function()
			return onScreen("Kai is at a Gate")
		end, 15)
		diary("JOIN came after " .. tostring(took))
		check(took ~= nil and took < 2, "Mina has the line about it within two seconds", took)
		check(not onScreen("TO A GATE"), "one question at a time: his Gate takes the other's place")
		look("5-kai-at-a-gate")
		told(me, "MINA")
		told(kai, "KAI")
		mark = #h.pushes
		check(press("JOIN"), "Mina's line has JOIN on it")
		h.wait(1)
		a, b = at(me), at(kai)
		check(a and b and (a - b).Magnitude < 30, "she stands at the Gate with him")
		look("6-at-the-gate")
		told(kai, "KAI")
		mark = #h.pushes
		r = kaiCall("raidChoice", { mode = "solo" })
		diary("Kai goes in: " .. tostring(r and r.ok) .. " " .. tostring(r and (r.error or r.toast)))
		h.wait(3)
		h.settle()
		local inst = D.of(kai)
		if not check(r and r.ok and inst and D.of(me) == inst, "Kai says GO IN, and both are in it", r and r.error) then
			return
		end
		look("7-inside")
		told(me, "MINA")
		told(kai, "KAI")

		-- (the monsters stand still for the looks: what they do is tests/gate_leader_check's)
		local function hold()
			for _, room in inst.rooms do
				for _, m in room.monsters or {} do
					m.nextHit, m.stunnedUntil = os.clock() + 1e6, os.clock() + 1e6
				end
			end
		end
		local room = inst.rooms[inst.at]
		local c = room.layout.center + Vector3.new(0, 3, 0)
		put(me, c)
		put(kai, c + Vector3.new(24, 0, 0))
		h.wait(1)
		hold()

		print("5. Kai is hurt, and falls")
		mark = #h.pushes
		hum(kai).Health = hum(kai).MaxHealth * 0.22
		h.wait(1.5)
		look("8-kai-hurt")
		told(me, "MINA")
		mark = #h.pushes
		hum(kai).Health = 0
		D.onDown(kai)
		h.wait(1.2)
		look("9-kai-down")
		told(me, "MINA")
		told(kai, "KAI")
		check(inst.players[kai] == "down", "Kai is down", inst.players[kai])
		check(onScreen("HELP KAI"), "a red mark over him calls Mina: HELP KAI")
		check(onScreen("Kai is down. Go and help them up"), "and one line says what to do")
		mark = #h.pushes
		put(me, at(kai) + Vector3.new(3, 0, 0))
		h.wait(0.6)
		look("10-by-kai")
		D.revive(me, kai)
		h.wait(0.8)
		look("11-kai-up")
		told(me, "MINA")
		told(kai, "KAI")
		check(inst.players[kai] == "in", "she gets him up", inst.players[kai])

		print("6. Mina falls")
		put(kai, c + Vector3.new(44, 0, 0))
		h.wait(0.3)
		mark = #h.pushes
		hum(me).Health = 0
		D.onDown(me)
		h.wait(1.4)
		look("12-mina-down")
		told(me, "MINA")
		told(kai, "KAI")
		check(onScreen("You're down") and onScreen("Kai is ") and onScreen(" m away"), "Mina is down, and sees how far away Kai is")
		mark = #h.pushes
		local lies = inst.marks[me]
		put(kai, lies.CFrame.Position + Vector3.new(3, 3, 0))
		h.wait(0.4)
		check(onScreen("Kai is right by you"), "he stands by her")
		-- (he holds the prompt over her)
		local prompt = lies:FindFirstChildOfClass("ProximityPrompt")
		local sig = h.signalsOf[prompt] and h.signalsOf[prompt].PromptButtonHoldBegan
		if sig then
			sig:Fire(kai)
		end
		h.wait(1)
		check(onScreen("Kai is helping you up"), "and she sees that he is helping her")
		look("12b-kai-helps")
		D.revive(kai, me)
		h.wait(1)
		look("13-mina-up")
		told(me, "MINA")
		told(kai, "KAI")

		print("7. what they find")
		mark = #h.pushes
		-- (an enchanted one: there is a weapon in it for sure)
		local chest = D.spawnChest(inst, room.layout.center + Vector3.new(6, 0, 0), room.layout.floorY, false, "enchanted")
		D.openChest(chest, kai)
		h.wait(0.8)
		local mateGot = nil
		for i = mark + 1, #h.pushes do
			local e = h.pushes[i]
			if e.player == me and type(e.payload) == "table" and e.payload.fx == "mateGot" then
				mateGot = e.payload
			end
		end
		check(mateGot and mateGot.item and mateGot.item.name and onScreen("Kai: " .. mateGot.item.name), "she sees at once what he found: " .. tostring(mateGot and mateGot.item and mateGot.item.name))
		look("14-kai-opens-a-chest")
		told(me, "MINA")
		told(kai, "KAI")

		print("8. to the end")
		mark = #h.pushes
		-- (every monster falls to one of the two, until the Gate is won. atBoss: something that happens in the boss's
		-- hall while the boss is still up)
		local function win(g: any, atBoss: (() -> ())?)
			for _ = 1, 700 do
				if g.done then
					break
				end
				local now = g.rooms[g.at]
				if atBoss and g.at >= #g.rooms and #(now.monsters or {}) > 0 then
					atBoss()
					atBoss = nil
				end
				for i, p in { me, kai } do
					local hm = hum(p)
					if D.of(p) == g and hm then
						if hm.Health > 0 then
							hm.Health = hm.MaxHealth
						end
						put(p, now.layout.center + Vector3.new(i * 4, 3, 0))
					end
				end
				for _, list in { now.monsters or {}, now.side and now.side.monsters or {} } do
					for i, m in list do
						local left = D.hpOf(m)
						if left > 0 then
							D.group.note(g, if i % 3 == 0 or D.of(me) ~= g then kai else me, { dealt = left, kills = 1 })
							m.hum.Health = 0
						end
					end
				end
				h.wait(0.5)
			end
			return g.done and g.state == "won"
		end
		-- (the results come once the boss's chest is open and what was in it is read: nothing lies over it before)
		local function openHoard(): boolean
			local t = 0
			D.takeHoard(me)
			while t < 30 and not h.gui.Parent:FindFirstChild("Summary", true) do
				h.wait(0.2)
				t += 0.2
				local pop = h.gui.Parent:FindFirstChild("ChestPop", true)
				local ok = t > 3 and pop and pop:FindFirstChild("Ok", true)
				if ok then
					ok.Activated:Fire()
				end
			end
			h.wait(1)
			return h.gui.Parent:FindFirstChild("Summary", true) ~= nil
		end
		check(win(inst), "the Gate is won", inst.state)
		h.wait(5)
		look("15a-the-chest-first")
		check(not onScreen("Together: ") and D.hoardsLeft(inst, me) > 0, "nothing lies over the boss's chest", D.hoardsLeft(inst, me))
		local before = S.sessions[me].profile.Data.life.money
		check(openHoard(), "she opens it, reads what was in it, and the results come")
		look("15-results")
		told(me, "MINA")
		told(kai, "KAI")
		check(onScreen("Together: ") and onScreen(" monsters in "), "what the two of them did, together")
		check(onScreen("NEXT GATE WITH KAI"), "the first button: NEXT GATE WITH KAI")
		check(onScreen("1 of 3 Gates together tonight"), "and the evening's goal: 1 of 3 Gates together")
		local best = D.group.bestOf(inst, kai)
		check(best and onScreen(best.name), "Kai's best find by its name: " .. tostring(best and best.name))
		-- (a small thank-you, both ways)
		check(press("SAY THANKS"), "she says thanks")
		h.wait(0.4)
		check(onScreen("THANKED") and inst.thanks ~= nil and inst.thanks[me] == true, "once, and the server has it")
		D.thank(kai)
		D.thank(kai)
		h.wait(0.4)
		check(onScreen("SAYS THANKS") and onScreen("THANKED"), "and his thanks stand by his name")
		-- (he opens the boss's hoard with her results up: his row says what was in it)
		local purse = { [me] = before, [kai] = S.sessions[kai].profile.Data.life.money }
		D.takeHoard(kai)
		h.wait(1.2)
		D.tell(inst)
		h.wait(0.3)
		best = D.group.bestOf(inst, kai)
		check(best and onScreen(best.name), "his best find is said anew when he opens the hoard: " .. tostring(best and best.name))
		look("15b-thanks")

		print("9. again, with one press each")
		mark = #h.pushes
		-- (the boss's hoard: how many of its chests are there, and how many somebody has opened)
		local function hoards(g: any, p: any): (number, number)
			local n, opened = 0, 0
			for _, c in g.chests or {} do
				n += if c.big then 1 else 0
				opened += if c.big and c.opened[p] then 1 else 0
			end
			return opened, n
		end
		local chests = inst.chests
		local _, all = hoards(inst, me)
		check(all > 0 and hoards(inst, me) == all and hoards(inst, kai) == all, "both have opened the boss's hoard", all)
		check(press("NEXT GATE WITH KAI"), "Mina presses it")
		h.wait(0.6)
		look("16-ready")
		told(kai, "KAI")
		check(onScreen("READY") and onScreen("You go in when Kai does"), "it says READY, and that Kai leads")
		check(D.of(me) == inst and D.of(kai) == inst, "nobody is moved yet")
		local yes = nil
		for i = #h.pushes, mark, -1 do
			local e = h.pushes[i]
			local v = e and e.player == kai and type(e.payload) == "table" and type(e.payload.dungeon) == "table" and e.payload.dungeon.next
			if v then
				yes = v.yes
				break
			end
		end
		check(yes and yes[1] == "Mina", "Kai's button says that Mina comes with him", yes and table.concat(yes, ", "))
		mark = #h.pushes
		D.goOn(kai)
		h.wait(3)
		h.settle()
		look("17-the-next-gate")
		told(me, "MINA")
		told(kai, "KAI")
		local second = D.of(kai)
		check(second and second ~= inst and D.of(me) == second, "Kai presses his: both of them are in the next Gate")
		inst.chests = chests
		check(hoards(inst, me) == all and hoards(inst, kai) == all, "and each has what was in the boss's hoard", hoards(inst, me) .. " and " .. hoards(inst, kai) .. " of " .. all)
		check(S.sessions[me].profile.Data.life.money > purse[me] and S.sessions[kai].profile.Data.life.money > purse[kai], "in their own pocket")
		check(not onScreen("GATE CLEARED") and not onScreen("WHAT YOU GOT"), "with no window left to close")
		if not second then
			return
		end

		print("10. Kai goes on without her")
		h.wait(1)
		check(win(second), "the second Gate is won too", second.state)
		h.wait(5)
		check(openHoard(), "she reads her results")
		mark = #h.pushes
		chests = second.chests
		local his, all2 = hoards(second, kai)
		check(all2 > 0 and his == 0, "his chest is still shut", his)
		D.goOn(kai)
		h.wait(3)
		local was = second.chests
		second.chests = chests
		check(hoards(second, kai) == all2, "and what was in it comes with him", hoards(second, kai) .. " of " .. all2)
		second.chests = was
		look("18-kai-has-gone-on")
		told(me, "MINA")
		local third = D.of(kai)
		check(third and third ~= second and D.of(me) == second, "he is in the third; she is still reading")
		check(onScreen("2 of 3 Gates together tonight. One more"), "2 of 3 together")
		check(onScreen("JOIN KAI") and onScreen("Kai is in the next Gate"), "her button says JOIN KAI")
		check(not onScreen("Kai is in a Gate"), "and no card says it again")
		check(press("JOIN KAI"), "she presses it")
		h.wait(3)
		h.settle()
		look("19-beside-kai")
		told(me, "MINA")
		told(kai, "KAI")
		check(third and D.of(me) == third, "and is in there with him")
		if not third then
			return
		end

		print("11. home, and what next")
		-- (Mina is on the floor as the boss falls, and nobody can help her up in a Gate that is over)
		mark = #h.pushes
		check(win(third, function()
			hum(me).Health = 0
			D.onDown(me)
			h.wait(1)
			check(third.players[me] == "down" and onScreen("You're down"), "Mina is down, with the boss still up", third.players[me])
		end), "the third Gate is won", third.state)
		h.wait(0.6)
		check(third.players[me] == "in" and hum(me) and hum(me).Health > 0, "she is up again, beside Kai", third.players[me])
		check(not onScreen("You're down"), "nothing on her screen says she is down")
		look("19b-up-again")
		told(me, "MINA")
		h.wait(5)
		check(openHoard(), "the third one's results")
		mark = #h.pushes
		for _, p in { me, kai } do
			local c = third.clears and third.clears[p]
			local e = S.sessions[p].profile.Data.evening
			check(c and (c.bonus.together or 0) > 0 and e and e.n == 0 and e.paid ~= nil, "three together: " .. p.Name .. " has the evening's crystals", c and c.bonus.together)
		end
		check(onScreen("3 Gates together tonight: +"), "and reads it")
		look("20-three-together")
		D.leave(kai)
		h.wait(0.6)
		look("20b-kai-has-left")
		local left = false
		for _, w in words() do
			left = left or w == "LEFT"
		end
		check(not left, "he was there to the end: his row doesn't say LEFT")
		check(onScreen("NEXT GATE") and not onScreen("WITH KAI"), "Kai has gone home: the button is her own now")
		told(me, "MINA")
		D.leave(me)
		h.wait(3)
		h.settle()
		look("21-out-again")
		told(me, "MINA")
		told(kai, "KAI")
		a, b = at(me), at(kai)
		check(a and b, "both are out in the city again")
		diary("apart: " .. tostring(a and b and math.floor((a - b).Magnitude)) .. " studs")
	end)
	if not ok then
		check(false, "the evening ran to its end", err)
	end
end, function()
	for _, w in pending do
		fs.writeFile(w.path, w.data)
	end
	pending = {}
end, 4000)
for _, w in pending do
	fs.writeFile(w.path, w.data)
end
if DIR then
	local shown = 0
	for _, e in h.errors do
		shown += 1
		if shown <= 12 then
			print("      ! " .. string.sub(tostring(e), 1, 300))
		end
	end
end
print(if failures == 0 then "two_friends_check: all ok" else string.format("two_friends_check: %d FAILED", failures))
if failures > 0 then
	process.exit(1)
end
