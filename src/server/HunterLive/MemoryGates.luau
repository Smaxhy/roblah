--[[
	WHO REMEMBERS YOU, IN THE GATE (BitLeveling, server). Games/BitLeveling/MemoryGates decides who it
	is and has every word; this stands them up, and makes each trade do its one thing you can see.

		M = MemoryGates.install(hands, D, L)
		M.enters(inst, player)        each Hunter through the way in (Dungeon: place, before the party
		                              comes in): a trade's part, and for the host who is standing there
		M.waits(inst, at, floorY)     the exit has opened (Dungeon: exitGate): what came of it, a
		                              trade's part, and whoever is standing at the light

	INSIDE THE WAY IN  whoever remembers you stands beside it and says why, once. Nobody comes along
	that you didn't ask (the owner's rule): talk to them, and it's one thing of three (UI/TalkBox).
	They come with you, or they say what they've seen (the boss's weak point much sooner), or it's a
	potion. Walk past, and that's all right too.

	AT THE EXIT  they stand by the light. Walk up to them, or try to leave, and the panel opens once
	(UI/TalkBox, the same as anybody in the street): a price, a fight, or the truth again. LATER, or
	leaving a second time, and they let you go; they'll be back. The fight is with two Hunters of
	your rank (NpcHunters); a blow that would kill leaves you on 1 Health, and you've lost it. Your
	own team stands aside: it's not their quarrel.
]]

local NpcHunters = require(script.Parent:WaitForChild("NpcHunters")) :: any

local MemoryGates = {}
MemoryGates.NEAR = 13 -- (this close to them, and they speak)
MemoryGates.HUSH = 5 -- (seconds after the end of a Gate before they do)
MemoryGates.FIGHT = 90 -- (seconds, and somebody calls the wardens)
MemoryGates.FAIR = 0.7 -- (they let you get your breath back first)
MemoryGates.STUDY = 9 -- (a researcher's weak point: seconds, not Dungeon.TUNING.NEWS_EVERY)
MemoryGates.LUNCH, MemoryGates.HUNGRY = 0.3, 0.7

function MemoryGates.install(hands: any, D: any, L: any): any
	local S, sim, Npcs = L.S, L.sim, L.Npcs
	local pack = sim.pack
	local X: any = { live = {} } -- (live: [inst] = the party at its exit)
	local function rules(): any
		return pack.memoryGates
	end
	local function lifeOf(player: any): (any, any)
		local session = S.sessions[player]
		return session and L.lifeOf(session) or nil, session
	end
	local function tell(player: any, who: string, line: string?, tone: string?)
		if line and player.Parent then
			L.event:FireClient(player, { fx = "story", who = who, line = line, tone = tone or "info" })
		end
	end
	local function trade(player: any): (string?, any)
		local life = lifeOf(player)
		if not life or not rules() then
			return nil, life
		end
		return (rules().trade(life)), life
	end
	-- the trade's own line, the first few times it happens
	local function says(player: any, life: any, id: string, n: number?)
		tell(player, "Your trade", rules().says(life, id, n), "good")
	end
	-- the life's screens catch up with what changed
	local function push(player: any, session: any, report: any)
		local ok, res = pcall(S.lifeResponse, session, report)
		if ok and type(res) == "table" then
			pcall(S.pushTo, player, res)
		end
	end
	local function plain(inst: any): boolean
		return inst.raid and not inst.practice and not inst.storyDef and not inst.forest and not inst.maiden and not inst.story
	end
	local function has(inst: any, id: string): (any, any)
		for player, st in inst.players do
			if st == "in" and player.Parent then
				local t, life = trade(player)
				if t == id then
					return player, life
				end
			end
		end
		return nil, nil
	end

	-- ── in there ──
	local function watch(inst: any)
		if inst.memWatch then
			return
		end
		inst.memWatch = true
		task.spawn(function()
			while not inst.done and D.instanceOf(inst.id) == inst do
				local room = inst.rooms[inst.at]
				local quiet = room == nil or room.state ~= "fight"
				-- (a shop's lunch: between two halls, when somebody could do with it)
				if quiet and not inst.memLunch then
					local by, life = has(inst, "shop")
					local hungry = false
					for _, p in hands.standing(inst) do
						local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
						hungry = hungry or (h ~= nil and h.Health > 0 and h.Health < h.MaxHealth * MemoryGates.HUNGRY)
					end
					if by and hungry then
						inst.memLunch = true
						for _, p in hands.standing(inst) do
							hands.heal(inst, p, MemoryGates.LUNCH)
						end
						for _, r in inst.allies or {} do
							if r.hum and r.hum.Health > 0 then
								r.hum.Health = math.min(r.hum.MaxHealth, r.hum.Health + r.hum.MaxHealth * MemoryGates.LUNCH)
							end
						end
						says(by, life, "shop")
					end
				end
				-- (a builder's ear: the loose stone says where it is, once its hall is quiet)
				local s = inst.secret
				if s and s.state == "shut" and not s.heard and s.slab and s.slab.Parent and inst.rooms[s.room] and inst.rooms[s.room].state == "cleared" then
					local by, life = has(inst, "construction")
					if by then
						s.heard = true
						local g = Instance.new("BillboardGui")
						g.Name = "SecretLabel"
						g.Size, g.StudsOffsetWorldSpace = UDim2.fromOffset(170, 26), Vector3.new(0, 3.4, 0)
						g.MaxDistance, g.LightInfluence, g.AlwaysOnTop = 220, 0, true
						local t = Instance.new("TextLabel")
						t.Name, t.Text, t.Font = "Words", "Hollow", Enum.Font.GothamBold
						t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
						t.TextColor3, t.TextStrokeTransparency = Color3.fromRGB(255, 226, 170), 0.45
						t.Parent = g
						g.Parent = s.slab
						s.words = t
						local l = Instance.new("PointLight")
						l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 214, 130), 16, 1.6, false
						l.Parent = s.slab
						says(by, life, "construction")
					end
				end
				-- (a researcher has read about it)
				if inst.boss and not inst.boss.mid and not inst.memStudy then
					inst.memStudy = true
					local by, life = has(inst, "researcher")
					if by then
						inst.newsEvery = MemoryGates.STUDY
						says(by, life, "researcher")
					end
				end
				task.wait(0.5)
			end
		end)
	end

	-- ── inside the way in ──
	-- (the panel's answers about somebody in a Gate come here)
	local answer, answerDoor
	local function wrap()
		if X.wrapped or not S.handlers then
			return
		end
		X.wrapped = true
		local was = S.handlers.lifeTalk
		S.handlers.lifeTalk = function(p: any, session: any, q: any): any
			if type(q) == "table" and type(q.key) == "string" and string.sub(q.key, 1, 3) == "mg:" then
				return (if string.sub(q.key, 1, 5) == "mg:d:" then answerDoor else answer)(p, q)
			end
			return if was then was(p, session, q) else { ok = false, error = "They've gone." }
		end
	end
	local function seats(inst: any): number
		return (D.MAX_ALLIES or 4) - #(inst.allies or {})
	end
	-- asked, they fight beside you to the end of it
	local function join(inst: any, W: any): boolean
		local r, a = W.r, W.d.ally
		if not r.model.Parent or r.hum.Health <= 0 then
			return false
		end
		local at = inst.extras and table.find(inst.extras, r)
		if at then
			table.remove(inst.extras, at)
		end
		r.model.PrimaryPart.Anchored = false
		local cls = Npcs.dressAlly and Npcs.dressAlly(r, a.rank, a.class)
		local hp = math.floor((D.allyHp[a.rank] or 600) * ((cls and cls.hp) or 1))
		r.scene, r.kind, r.fighter, r.dungeon, r.rank, r.ally, r.hostLife = nil, "hunter", true, inst.id, a.rank, a, inst.hostLife
		r.hum.MaxHealth, r.hum.Health, r.hum.WalkSpeed = hp, hp, 20
		r.hpNow, r.maxNow = hp, hp
		r.model:SetAttribute("Ally", a.name)
		r.model:SetAttribute("Rank", a.rank)
		r.model:SetAttribute("Class", a.class)
		local n = #(inst.allies or {})
		r.slot, r.row = (if n % 2 == 0 then -1 else 1) * 3.6, math.floor(n / 2)
		inst.allies = inst.allies or {}
		table.insert(inst.allies, r)
		W.d.joined = true
		return true
	end
	answerDoor = function(player: any, q: any): any
		local inst = D.of(player)
		local W = inst and inst.memDoor
		local gone = { ok = false, error = "They've gone." }
		if not W or W.key ~= q.key or W.done or inst.done or player ~= inst.host or (lifeOf(player)) ~= W.life then
			return gone
		end
		local v = rules().atDoor(W.life, W.d.n, seats(inst))
		local c = v and v.choices[tonumber(q.n) or 0]
		if not c then
			return gone
		end
		if c.id == "come" then
			if not join(inst, W) then
				return gone
			end
		elseif c.id == "look" then
			inst.newsEvery = math.min(inst.newsEvery or math.huge, MemoryGates.STUDY)
		else
			local w = L.walking[player]
			if w then
				w.potions = (w.potions or 0) + 1
				if player.Character then
					player.Character:SetAttribute("Potions", w.potions)
				end
			end
		end
		W.done = true
		pcall(function()
			W.prompt:Destroy()
		end)
		return { ok = true, text = c.says }
	end
	local function door(inst: any, host: any, life: any, d: any)
		wrap()
		local entry: CFrame = inst.layout.entry
		local at = (entry * CFrame.new(7, -3, -7)).Position
		local look = D.lookFor and D.lookFor(d.ally) or nil
		local ok, r = pcall(Npcs.responder, "hunter", at, (entry * CFrame.new(0, -3, 0)).Position, look)
		if not ok or not r or not r.model or not r.model.PrimaryPart then
			return
		end
		r.scene = true
		r.model.PrimaryPart.Anchored = true
		r.model.Name = d.who
		inst.extras = inst.extras or {}
		table.insert(inst.extras, r)
		local pp = Instance.new("ProximityPrompt")
		pp.Name, pp.ActionText, pp.ObjectText = "MemoryPrompt", "Talk", d.who
		pp.MaxActivationDistance, pp.RequiresLineOfSight, pp.HoldDuration = 12, false, 0
		pp.Parent = r.model.PrimaryPart
		local W: any = { d = d, r = r, life = life, prompt = pp, key = "mg:d:" .. inst.id .. ":" .. d.n }
		inst.memDoor = W
		W.talk = function(who: any)
			local v = who == host and not W.done and not inst.done and D.of(host) == inst and rules().atDoor(life, d.n, seats(inst))
			if v then
				L.event:FireClient(host, { lifeTalk = { key = W.key, name = d.who, title = "Inside the Gate", text = v.text, choices = v.choices, face = look and { look = look } or nil } })
			end
		end
		pp.Triggered:Connect(W.talk)
	end

	-- a Hunter comes in
	function X.enters(inst: any, player: any)
		local R = rules()
		local id, life = trade(player)
		if not R or not life then
			return
		end
		if id == "assoc_staff" then
			local w = L.walking[player]
			if w and w.memPotion ~= inst.id then
				w.memPotion = inst.id
				w.potions = (w.potions or 0) + 1
				if player.Character then
					player.Character:SetAttribute("Potions", w.potions)
				end
				says(player, life, "assoc_staff")
			end
		elseif id == "shop" or id == "construction" or id == "researcher" then
			watch(inst)
		end
		-- (whoever remembers the host: one at most, one Gate in six or so)
		local b = inst.hostLife and inst.hostLife.battle
		if player ~= inst.host or life ~= inst.hostLife or inst.memAsked or inst.alliesIn or not b or not plain(inst) then
			return
		end
		inst.memAsked = true
		local mine = math.max(1, L.HW and L.HW.playerRank(sim, life) or 1)
		local d = R.draw(life, 1, mine)
		if not d then
			return
		end
		inst.memDraw = d
		if d.kind == "ally" then
			local a = d.ally
			if a.rel_ and S.Engine and S.Engine.Party then
				local rel = sim:relationById(life, a.rel_)
				local ok, look = pcall(S.Engine.Party.lookOf, sim, life, rel)
				a.look = if ok then look else nil
			end
			a.rel_ = nil
			door(inst, player, life, d)
			-- (they say it to whoever they came for, and to everybody with them)
			D.sayLines(inst, { { who = d.who, line = d.line, tone = "party" }, { who = "Because", line = d.because, tone = "info" } })
		end
	end

	-- a paramedic in the party: the first one down in a Gate is straight back up
	local down = D.onDown
	D.onDown = function(player: any): boolean
		local inst = D.of(player)
		if inst and not inst.done and not inst.memUp and not inst.storyDef and inst.players[player] == "in" and rules() then
			local mine, life = trade(player)
			local by = if mine == "paramedic" then player else nil
			if not by then
				by, life = has(inst, "paramedic")
			end
			if by and life then
				inst.memUp = true
				inst.players[player] = "down"
				local ok, up = pcall(D.reviveBy, player, if by == player then "Your own two hands" else by.DisplayName, 0.45, if by ~= player then by else nil)
				if ok and up then
					says(by, life, "paramedic")
					return true
				end
				if inst.players[player] == "down" then
					inst.players[player] = "in"
				end
			end
		end
		return down(player)
	end

	-- the street: a Gate has broken, and a police officer is standing there
	local react = Npcs.react
	Npcs.react = function(pos: Vector3, radius: number, ...)
		react(pos, radius, ...)
		for player in L.walking do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local id, life = trade(player)
			if id == "police" and root and (root.Position - pos).Magnitude < radius + 60 then
				local n = 0
				for _, c in Npcs.civilians do
					if c.danger == pos and (c.state == "freeze" or c.state == "film" or c.state == "calm") then
						c.state = "freeze"
						if Npcs.unfreeze(c) then
							n += 1
						end
					end
				end
				if n > 0 then
					says(player, life, "police")
				end
				break
			end
		end
	end

	-- ── at the exit ──
	local function clear(P: any)
		for _, r in P.stand do
			pcall(Npcs.removeResponder, r)
		end
		P.stand = {}
		for _, m in P.foes do
			pcall(NpcHunters.remove, m)
		end
		P.foes = {}
		X.live[P.inst] = nil
	end
	local function over(P: any, how: string)
		if P.over then
			return
		end
		P.over = true
		local life, session = lifeOf(P.host)
		local text = nil
		if life == P.life and session then
			local report = sim.newReport()
			text = rules().settle(sim, life, P.n, how, P.price, report)
			if #report.entries > 0 then
				push(P.host, session, report)
			end
		end
		if how == "won" or how == "lost" or (how == "walked" and P.asked) then
			tell(P.host, "At the exit", text, if how == "lost" then "danger" else "info")
		end
		P.inst.closeAt = math.max(P.inst.closeAt or 0, os.clock() + 20)
		task.delay(if how == "won" then 2 else 0.6, clear, P)
		return text
	end
	local function ask(P: any)
		local v = rules().atExit(P.life, P.n, P.inst.rank)
		if not v then
			clear(P)
			return
		end
		P.asked, P.askedAt, P.price, P.choices = true, os.clock(), v.price, v.choices
		-- (standing in the light while they read isn't leaving: off it and on again is)
		for _, l in P.inst.lights or {} do
			l.off[P.host] = nil
		end
		P.inst.closeAt = math.max(P.inst.closeAt or 0, os.clock() + 40)
		L.event:FireClient(P.host, { lifeTalk = { key = P.key, name = v.who, title = "At the exit", text = v.text, choices = v.choices } })
	end
	local function fight(P: any)
		local inst = P.inst
		P.state, P.till = "fight", os.clock() + MemoryGates.FIGHT
		inst.closeAt = P.till + 5
		local ch = P.host.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then
			h.Health = math.max(h.Health, h.MaxHealth * MemoryGates.FAIR)
		end
		local mine = math.clamp(L.HW and L.HW.playerRank(sim, P.life) or inst.rank, 1, 6)
		for i, at in P.at do
			if i > 1 then
				local r = P.stand[i]
				if r then
					pcall(Npcs.removeResponder, r)
				end
				local m = NpcHunters.spawn({ rank = mine, class = if i == 2 then "fighter" else "ranger", name = "Hired Hunter", seed = P.key .. i, strength = 0.9 }, at, {
					incident = "exit" .. inst.id,
					only = function(kind: string, victim: any): boolean
						return kind == "player" and D.of(victim) == inst and not P.out[victim]
					end,
					hurtBy = function(l: any): boolean
						for p in inst.players do
							if (lifeOf(p)) == l then
								return true
							end
						end
						return l == nil
					end,
					title = "Hired by " .. P.who,
					face = ch and ch.PrimaryPart and ch.PrimaryPart.Position or nil,
				})
				if m then
					m.dungeon, m.leaveBe = inst.id, true
					m.onLethal = function(_: any, victim: any, hum: Humanoid): boolean
						hum.Health = 1
						P.out[victim] = true
						if victim == P.host then
							over(P, "lost")
						end
						return true
					end
					table.insert(P.foes, m)
				end
			end
		end
		P.stand = { P.stand[1] }
		if #P.foes == 0 then
			over(P, "walked")
		end
	end
	answer = function(player: any, d: any): any
		local P = nil
		for _, p in X.live do
			if p.key == d.key and p.host == player then
				P = p
			end
		end
		local gone = { ok = false, error = "They've gone." }
		if not P or P.over or P.state ~= "wait" or not P.asked or D.of(player) ~= P.inst or (lifeOf(player)) ~= P.life then
			return gone
		end
		local c = P.choices[tonumber(d.n) or 0]
		if not c then
			return gone
		end
		if c.id == "fight" then
			fight(P)
			return { ok = true, went = true }
		end
		local text = over(P, c.id)
		return if text then { ok = true, text = text } else gone
	end
	local leave = D.leave
	D.leave = function(player: any)
		local inst = D.of(player)
		local P = inst and X.live[inst]
		if P and not P.over and P.host == player then
			if not P.asked and P.state == "wait" then
				ask(P) -- (they're standing in the way of it)
				return
			elseif P.state == "wait" and os.clock() - P.askedAt < 1 then
				return -- (one press, twice)
			end
			over(P, "walked")
		end
		leave(player)
	end

	local function stand(inst: any, d: any, at: Vector3, floorY: number)
		local host = inst.host
		local life = lifeOf(host)
		if not life or life ~= inst.hostLife or not life.alive or D.of(host) ~= inst or X.live[inst] then
			return
		end
		wrap()
		-- (between the light and where the host is standing, on the room's floor)
		local here = hands.at(host) or at + Vector3.new(0, 0, 12)
		local way = Vector3.new(here.X - at.X, 0, here.Z - at.Z)
		way = if way.Magnitude > 2 then way.Unit else Vector3.new(0, 0, 1)
		local side = Vector3.new(-way.Z, 0, way.X)
		local base = Vector3.new(at.X, floorY + 3, at.Z) + way * 8
		local P: any = {
			inst = inst, host = host, life = life, n = d.n, who = d.who, key = "mg:" .. inst.id .. ":" .. d.n, state = "wait",
			at = { base, base + side * 5, base - side * 5 }, stand = {}, foes = {}, out = {}, from = os.clock(), price = 0,
		}
		for i, p in P.at do
			local ok, r = pcall(Npcs.responder, if i == 1 then "civilian" else "hunter", p, p + way * 10, nil)
			if ok and r and r.model and r.model.PrimaryPart then
				r.scene = true
				r.model.PrimaryPart.Anchored = true
				r.model.Name = if i == 1 then d.who else "Hired Hunter"
				P.stand[i] = r
			end
		end
		if not P.stand[1] then
			clear(P)
			return
		end
		X.live[inst] = P
		task.spawn(function()
			while X.live[inst] == P and not P.over do
				local now = os.clock()
				local root = host.Character and host.Character:FindFirstChild("HumanoidRootPart")
				if D.of(host) ~= inst or D.instanceOf(inst.id) ~= inst or not host.Parent then
					over(P, "walked")
				elseif P.state == "wait" then
					if not P.asked and root and now - P.from > MemoryGates.HUSH and (root.Position - base).Magnitude < MemoryGates.NEAR then
						ask(P)
					end
				else
					local up = 0
					for _, m in P.foes do
						if m.hum.Health > 0 and not m.fellAt then
							up += 1
						end
					end
					if up == 0 then
						over(P, "won")
					elseif now > P.till then
						over(P, "walked")
					end
				end
				task.wait(0.25)
			end
		end)
	end

	-- somebody else leads it now (GatePass): whoever came for the one before has nobody to talk to in there
	function X.passed(inst: any)
		local W = inst.memDoor
		if W and not W.done then
			W.done = true
			pcall(function()
				W.prompt:Destroy()
			end)
		end
		inst.memDraw = nil
	end

	function X.waits(inst: any, at: Vector3, floorY: number)
		local R = rules()
		if not R or inst.memOver then
			return
		end
		inst.memOver = true
		-- what each trade makes of a cleared Gate
		for player, st in inst.players do
			local id, life = trade(player)
			local session = S.sessions[player]
			if (st == "in" or st == "down") and life and life.alive and inst.raid and (id == "office" or id == "reporter") then
				local n = R.extra(id, inst.rank)
				local report = sim.newReport()
				life.money += n
				if id == "reporter" then
					pack.lifeLoops.move(life, "name", 3)
				end
				sim:push(life, report, { kind = "log", text = if id == "office" then "The overtime on page nine of the contract." else "Your own picture of the Gate, sold to the papers.", deltas = { money = n } })
				push(player, session, report)
				local p = hands.at(player)
				if p then
					L.event:FireClient(player, { fx = "loot", what = "chest", at = { p.X, p.Y, p.Z }, pay = n })
				end
				says(player, life, id, n)
			elseif st == "in" and life and life.alive and inst.raid and id == "collection_crew" then
				pcall(hands.crystals, inst, at + Vector3.new(0, 0, 9), 4, floorY) -- (4 asked for is two that fall)
				says(player, life, id)
			end
		end
		-- who came in for the host, who they let out, and who is standing at the light
		local life = inst.hostLife
		if not life or not life.alive or not plain(inst) then
			return
		end
		local where = inst.place
		for _, a in inst.freed or {} do
			R.freed(sim, life, a.name, a.class, where)
		end
		for _, r in inst.allies or {} do -- (a Red Gate's lost Hunters, who walk with you)
			local a = r.ally
			if a and a.rescued and a.name then
				R.freed(sim, life, a.name, a.class, where)
			end
		end
		local d = inst.memDraw
		if not d then
			return
		end
		if d.kind == "ally" then
			if d.joined then
				R.came(life, d.n, where, d.ally.down == true)
			end
		else
			stand(inst, d, at, floorY)
		end
	end
	return X
end

return MemoryGates
