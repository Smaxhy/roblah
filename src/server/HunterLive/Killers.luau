--[[
	HUNTER-KILLERS, FOUGHT FOR REAL (BitLeveling, server). The owner: "strong hunters who are
	actually able to kill S ranks".

	A story card's fight with a Hunter-killer (Events/WS_GuildWar: the Grey Wind, the Smiling
	One, the Glass Needle; their spar has live = true) is, while you walk the city, fought in the
	street instead of in turns: the killer appears in front of you as a hostile NPC Hunter
	(server/HunterLive/NpcHunters) a rank above you (S stays S), tougher than a Hunter of its
	rank and with the real moves of its class, and it fights only you.

	  it falls          you win: the card's win lands (Sim:sparSettle)
	  you'd fall        you don't die in the street: you're left on 1 Health, the killer stands
	                    over you and the card's lose lands (its mercy card asks what happens next:
	                    that card can still end the life)
	  you walk away     (more than 120 studs) or log off: a loss
	A player in a Gate, a duel or without a body is given the old screen in turns instead.

		Killers.install(L) -> Killers    L = { S, sim, NpcHunters, rankOf, lifeOf, walking }
		Killers.start(player, session, life) -> view?   (Duels' choose wrapper asks)
		Killers.step(now)
]]

local Killers = {}
Killers.active = {} :: { [any]: any }
Killers.TUNE = { hpMult = 1.8, leash = 120, rankUp = 1, timeout = 240 }

local L: any = {}

function Killers.install(l: any)
	L = l
	return Killers
end

local function rootOf(p: Player): BasePart?
	local ch = p.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function settle(player: Player, won: boolean, why: string)
	local k = Killers.active[player]
	if not k or k.done then
		return
	end
	k.done = true
	Killers.active[player] = nil
	local session = L.S.sessions[player]
	local life = session and session.profile and session.profile.Data and session.profile.Data.life
	local report = nil
	if life and life.duel and life.duel.live then
		local ok, r = pcall(L.sim.sparSettle, L.sim, life, won)
		report = ok and r or nil
	end
	if k.m and k.m.model and k.m.model.Parent then
		-- (the killer leaves: it won, or it's taken away)
		task.delay(if won then 1.5 else 3, function()
			pcall(L.NpcHunters.remove, k.m)
		end)
	end
	pcall(L.S.pushTo, player, {
		liveDuel = { over = true, won = won, why = why, name = k.name },
		toast = if won then (k.name .. " is down. You won.") else (k.name .. " stands over you."),
	})
	-- (the life's screen catches up: the card's ending, and its mercy card if there is one)
	if report and session and L.S.lifeResponse then
		local ok, res = pcall(L.S.lifeResponse, session, report)
		if ok and res then
			pcall(L.S.pushTo, player, res)
		end
	end
end
Killers.settle = settle

function Killers.start(player: Player, session: any, life: any): any?
	local d = life and life.duel
	if not (d and d.npc and d.state) then
		return nil
	end
	local origin = d.state.origin or {}
	local event = origin.eventId and L.sim.eventsById[origin.eventId]
	local choice = event and event.choices and event.choices[origin.choice or 0]
	local spec = choice and choice.spar
	if not (spec and spec.live) then
		return nil
	end
	-- (walking the city, not in a Gate or a duel)
	local w = L.walking[player]
	local root = rootOf(player)
	local ch = player.Character
	if not w or w.dungeon or not root or not ch or ch:GetAttribute("Dungeon") or ch:GetAttribute("Arena") or not L.NpcHunters then
		return nil
	end
	local prank = math.max(1, L.rankOf(session) or 1)
	local rank = math.min(6, prank + Killers.TUNE.rankUp)
	local look = root.CFrame.LookVector
	local at = root.Position + Vector3.new(look.X, 0, look.Z) * 18
	local m = L.NpcHunters.spawn({ rank = rank, class = spec.class, name = spec.name, strength = spec.strength or 1.2, seed = spec.name, sub = nil }, at, {
		incident = "killer" .. player.UserId,
		only = function(kind: string, victim: any): boolean
			return kind == "player" and victim == player
		end,
		hurtBy = function(l: any): boolean
			return l == nil or l == life
		end,
		boss = false,
		title = "Hunter-killer",
		face = root.Position,
		onDeath = function()
			settle(player, true, "won")
		end,
	})
	if not m then
		return nil
	end
	m.hum.MaxHealth *= Killers.TUNE.hpMult
	m.hum.Health = m.hum.MaxHealth
	m.model:SetAttribute("Boss", true)
	m.model:SetAttribute("BossName", spec.name)
	-- (a blow that would kill you: you're left on 1 Health and it's over, lost)
	m.onLethal = function(_m: any, victim: Player, h: Humanoid): boolean
		if victim ~= player then
			return false
		end
		h.Health = 1
		settle(player, false, "down")
		return true
	end
	d.live = true
	Killers.active[player] = { m = m, name = spec.name, at = os.clock(), start = root.Position }
	return { name = spec.name, rank = rank, class = m.hunter and m.hunter.class, hp = m.hum.MaxHealth }
end

function Killers.step(now: number)
	for player, k in Killers.active do
		local root = rootOf(player)
		local mr = k.m and k.m.model and k.m.model.PrimaryPart
		if player.Parent == nil or not root then
			settle(player, false, "left")
		elseif mr and (root.Position - mr.Position).Magnitude > Killers.TUNE.leash then
			settle(player, false, "ran")
		elseif now - k.at > Killers.TUNE.timeout then
			settle(player, false, "time")
		end
	end
end

return Killers
