--[[
	ONE OF THEM COMES WHEN YOU CALL (server/HunterLive/Measure, after act 5's "let everybody go"; the numbers, the lines
	and whose turn it is: Games/BitLeveling/MeasureEnd CALL). Once a day (the UTC day, kept with the life) one of the four
	Monarchs stands beside whoever left the door open: one line, its great blow, and home again. Everybody there sees it.

	WHERE: a boss has to be up. In a Gate, or in the city where something big is being fought. Not in a trial, an exam, a
	story's own Gate or a fight between two Hunters: those are yours to do. One Monarch a boss, however many could call.
	WHAT IT DOES: a FIXED share of the boss's full Health (less for one a whole crowd is fighting) and it never takes the
	last of it; whatever else is standing in the circle goes. Who called, and how strong they are, changes nothing.
	If the boss can't be hurt at that moment (it is changing, its shield is up) the blow waits for it.

		local K = KingCall.install({ S, event, lifeOf, Arc })
		K.call(player, session) -> { ok, error?, king? }     handler hwKingCall (client/Movement: hold FORM)
		K.tell(player, life)      KingCall on the character: whose turn it is, nil when nobody will come today
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local KingCall = {}
local V3 = Vector3.new

local function flat(a: Vector3, b: Vector3): number
	return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function KingCall.install(L: any): any
	local S, event = L.S, L.event
	local End, Pact = L.Arc.last, L.Arc.kings
	local C = End.CALL
	local Lords: any = nil
	pcall(function()
		Lords = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Invasion"):WaitForChild("Lords"))
	end)
	local came: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- (a boss that has had one)
	local K: any = { came = came }

	local function nameOf(id: string): string
		local l = Lords and Lords.byId[id]
		return if l then l.name else "Monarch"
	end
	function K.tell(player: Player, life: any)
		local ch = player.Character
		if ch then
			ch:SetAttribute("KingCall", if End.mayCall(life) then nameOf((End.caller(life, Pact.ORDER, Pact.king(life)))) else nil)
		end
	end

	-- where they are, and what stands there: { m, share, floorY, parent, room?, inst?, folk } or why not
	local function place(player: Player): (any?, string?)
		local HL = S.HunterLive
		local ch = player.Character
		local h, root = ch and ch:FindFirstChildOfClass("Humanoid"), ch and ch:FindFirstChild("HumanoidRootPart")
		if not (HL and h and root) or h.Health <= 0 or not ch:GetAttribute("HunterLive") then
			return nil, "Not right now."
		end
		if HL.arenaOf(player) then
			return nil, "This is between the two of you."
		end
		local at = root.CFrame.Position
		local D = HL.dungeons
		local inst = D and D.of(player)
		if inst then
			-- (trial: the class trials and the rank exams; storyDef: those and the acts of the Measure; story: any
			-- Gate somebody has written, the practice Gates too)
			if inst.story or inst.storyDef or inst.trial then
				return nil, "This one is yours to do. They'd only stand there and watch."
			end
			local room, boss = inst.rooms[inst.at], inst.boss
			if inst.done or not (boss and boss.m) or boss.m.hurtBy or D.hpOf(boss.m) <= 0 then
				return nil, "They only come for a boss."
			end
			local folk = {}
			for p, st in inst.players do
				if st == "in" then
					table.insert(folk, p)
				end
			end
			return { m = boss.m, share = C.boss, floorY = room.layout.floorY, parent = inst.layout.model, room = room.layout, inst = inst, folk = folk, from = at }
		end
		local E = HL.events
		if E and E.away and E.away(player) then
			return nil, "They can't hear you this far from the city."
		end
		local best, near = nil, C.near
		for _, m in HL.npcs.monsters do
			-- (hurtBy: a fight that is somebody's own, a rogue Hunter's or a guild master's. Nobody else may join it)
			local r = m.boss and not m.dungeon and not m.rival and not m.hurtBy and m.hum and m.hum.Health > 0 and m.model and m.model.PrimaryPart
			if r and flat(r.CFrame.Position, at) < near then
				best, near = m, flat(r.CFrame.Position, at)
			end
		end
		if not best then
			return nil, "They only come for a boss."
		end
		local folk = {}
		local there = best.model.PrimaryPart.CFrame.Position
		for p in S.sessions do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if r and p.Character:GetAttribute("HunterLive") and flat(r.CFrame.Position, there) < C.seen then
				table.insert(folk, p)
			end
		end
		return { m = best, share = if best.worldBoss then C.crowd else C.boss, floorY = there.Y - 3, parent = HL.npcs.folder or workspace, folk = folk, from = at }
	end

	local function say(p: any, msg: any)
		for _, who in p.folk do
			if who.Parent then
				pcall(function()
					event:FireClient(who, if type(msg) == "function" then msg(who) else msg)
				end)
			end
		end
	end
	local function still(p: any): boolean
		return not (p.inst and p.inst.done) and p.m.model ~= nil and p.m.model.Parent ~= nil and p.m.hum.Health > 0
	end
	local function footOf(p: any): Vector3
		local r = p.m.model and p.m.model.PrimaryPart
		if r then
			p.at = V3(r.CFrame.Position.X, p.floorY, r.CFrame.Position.Z)
		end
		return p.at
	end
	-- so much of it and no more, whoever called; never the last of a boss
	local function blow(p: any, life: any): boolean
		local hurt = S.HunterLive.hurt
		local hum = p.m.hum
		local was, most = hum.Health, hum.MaxHealth
		local n = math.min(most * p.share, was - most * C.leave)
		if n <= 0 then
			return true
		end
		-- (its own guard has its say: a shield, an entrance, the last tenth that has to be seen. What a guard adds isn't
		-- added here: n is all there is. byKing: a rule about HOW it wants to be hit isn't asked of a Monarch, BossRules)
		local m, before = p.m, p.m.guard
		local function most_(x: any, amount: number, crit: boolean?, by: any): (number, boolean?)
			local through, soaked = amount, nil
			if before then
				through, soaked = before(x, amount, crit, by)
			end
			return math.min(through, n), soaked
		end
		m.guard, m.byKing = most_, true
		local ok, err = pcall(hurt, m, n, nil, false, true, nil, nil, 6, nil, true)
		m.byKing = nil
		if m.guard == most_ then
			m.guard = before
		end
		if not ok then
			error(err, 0)
		end
		if hum.Health >= was then
			return false -- (nothing got through: it is changing, or its shield is up)
		end
		local at = footOf(p)
		for _, m in table.clone(S.HunterLive.npcs.monsters) do
			local r = m ~= p.m and not m.boss and not m.rival and not m.hurtBy and m.dungeon == p.m.dungeon and m.hum and m.hum.Health > 0 and m.model and m.model.PrimaryPart
			if r and flat(r.CFrame.Position, at) <= C.circle then
				pcall(hurt, m, if m.elite or m.mid or m.turned then m.hum.MaxHealth * C.elite else m.hum.MaxHealth * 2, life, false, true, nil, nil, 6, nil, true)
			end
		end
		return true
	end

	function K.call(player: Player, session: any): any
		local life = L.lifeOf(session)
		if not life or not End.friends(life) then
			return { ok = false, error = "Nobody would come." }
		elseif not End.mayCall(life) then
			return { ok = false, error = "One of them was here today. Tomorrow another one will come." }
		end
		local p, why = place(player)
		if not p then
			return { ok = false, error = why }
		elseif came[p.m] then
			return { ok = false, error = "One of them has been here for this one. That's enough for any boss." }
		elseif p.m.hum.Health < p.m.hum.MaxHealth * C.least then
			return { ok = false, error = "It's nearly down. You can do this one yourself." }
		end
		local kings = nil
		pcall(function()
			kings = S.HunterLive.dungeons.classTrial.measure.kings
		end)
		local foot = footOf(p)
		if not (kings and kings.body and S.HunterLive.hurt and foot) then
			return { ok = false, error = "Not right now." }
		end
		local id, skipped = End.caller(life, Pact.ORDER, Pact.king(life), p.m.monarch)
		-- beside the line from the boss to whoever called: seen, and in nobody's way
		local out = V3(p.from.X - foot.X, 0, p.from.Z - foot.Z)
		out = CFrame.Angles(0, math.rad(38), 0):VectorToWorldSpace(if out.Magnitude > 1 then out.Unit else V3(0, 0, 1))
		local spot = foot + out * math.clamp(flat(p.from, foot) * 0.7, 13, 30)
		if p.room then
			local c, s = p.room.center, p.room.size
			spot = V3(math.clamp(spot.X, c.X - s.X / 2 + 7, c.X + s.X / 2 - 7), p.floorY, math.clamp(spot.Z, c.Z - s.Y / 2 + 7, c.Z + s.Y / 2 - 7))
		end
		local body = kings.body(id, spot, p.floorY, p.parent, "yours")
		if not body then
			return { ok = false, error = "Not right now." }
		end
		End.noteCall(life, skipped)
		came[p.m] = true
		K.tell(player, life)
		local face = V3(foot.X - spot.X, 0, foot.Z - spot.Z)
		face = if face.Magnitude > 0.5 then face.Unit else V3(0, 0, -1)
		kings.stand(body, spot, face)
		local function show(how: string, at: Vector3, o: any)
			say(p, { fx = "kingCall", how = how, king = id, at = { at.X, at.Y, at.Z }, dir = { face.X, 0, face.Z }, radius = o.radius, time = o.time })
		end
		show("come", spot, { radius = 7 })
		say(p, function(who: Player)
			return { fx = "story", who = nameOf(id), tone = "good", line = string.gsub(End.CALLS[id], "{you}", player.DisplayName) }
		end)
		local function home()
			show("go", spot, { radius = 7 })
			task.delay(0.35, function()
				pcall(function()
					body.model:Destroy()
				end)
			end)
		end
		show("mark", foot, { radius = C.circle, time = C.after })
		kings.motion(body.model, "slam", C.after)
		local tries = 0
		local function strike()
			if not still(p) then
				return home()
			end
			local ok, landed = pcall(blow, p, life)
			if not ok then
				warn("[KingCall] " .. tostring(landed))
			elseif not landed and tries < C.waits then
				tries += 1
				task.delay(0.5, function()
					if tries % 4 == 0 then
						kings.motion(body.model, "slam", 0.5)
					end
					strike()
				end)
				return
			end
			show("blow", footOf(p), { radius = C.circle })
			task.delay(C.stay, home)
		end
		task.delay(C.after, strike)
		return { ok = true, king = id }
	end
	function S.handlers.hwKingCall(player: Player, session: any): any
		return K.call(player, session)
	end
	return K
end

return KingCall
