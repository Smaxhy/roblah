--!nonstrict
--[[
	A GATE GOES ON (BitLeveling): nothing that happens to one Hunter spoils it for the others. Installed by
	server/HunterLive/Dungeon with its hands (H); the fight's own books are Engine/Battle (pass, part) and
	server/Battles (S.fightWith, S.fightOut: who is in whose fight).

	WHO LEADS. A Gate lives on the life of whoever went in first (inst.host, inst.hostLife, life.battle). When
	they walk out, fall for good or lose the connection while somebody else is still up in there, it goes to
	the next one standing, in the order they came in, and goes on. One line says so ("Mina leads now.").

	WHO IS OUT OF IT. Walked out, or carried out: their own part is settled at once, and once (the XP of a Gate
	pulled out of, what their life says about it, the raid card if it was theirs), so they are free for the next
	Gate while the others fight on. inst.settled[player] says so, and the end of the Gate leaves them alone.

		P.pass(inst, from) -> Player?      the next one leads (nil: nobody can, and the Gate has to end)
		P.leads(inst, heir, lead) -> ()    the one line about it (lead: what happened to the one before)
		P.out(inst, player) -> ()          their own part of it, now
		P.apart(inst) -> { [Player]: any } at its end: whoever is settled is taken out of inst.players (nobody
		                                   is paid twice); put back after, for the results plate to name them
		P.stale(inst) -> boolean           the one who led it has another fight by now: the others go on
]]

local GatePass = {}

function GatePass.install(H: any): any
	local P: any = {}
	local L, D, S, sim, byPlayer = H.L, H.D, H.S, H.sim, H.byPlayer
	local lifeOf = H.lifeOfPlayer
	local Battle = S.Engine.Battle

	-- still in it, with the life they came in with
	local function inside(inst: any, p: any): boolean
		local life = lifeOf(p)
		return p.Parent ~= nil and byPlayer[p] == inst and life ~= nil and life.alive == true and inst.lifeRefs ~= nil and inst.lifeRefs[p] == life
	end
	P.inside = inside

	-- the next one: on their feet, the first who came in, and somebody who holds the Gate's rank before
	-- anybody who is carried. (Down, with the raid's own party up to help them: they can still lead it.)
	local function heirOf(inst: any, from: any): any
		local up: { [any]: boolean } = {}
		for _, p in H.standing(inst) do
			up[p] = true
		end
		local first, carried, down = nil, nil, nil
		for _, p in inst.recOrder or {} do
			if p ~= from and inside(inst, p) then
				local st = inst.players[p]
				if up[p] or st == "reviving" then
					if inst.carried and inst.carried[p] then
						carried = carried or p
					else
						first = first or p
					end
				elseif st == "down" then
					down = down or p
				end
			end
		end
		return first or carried or (if H.alliesUp(inst) > 0 then down else nil)
	end
	P.heirOf = heirOf

	function P.pass(inst: any, from: any): any
		if inst.done or inst.dream then
			return nil
		end
		local heir = heirOf(inst, from)
		if not heir then
			return nil
		end
		local life, was = lifeOf(heir), inst.hostLife
		local rest, users = {}, {}
		for p, st in inst.players do
			if p ~= from and st ~= "fled" and inside(inst, p) then
				table.insert(rest, (lifeOf(p)))
				table.insert(users, p.UserId)
			end
		end
		if not Battle.pass(sim, was, life, rest, inst.battle) then
			return nil
		end
		if sim.pack.mainStories and sim.pack.mainStories.leave then
			sim.pack.mainStories.leave(was)
		end
		inst.host, inst.hostLife, inst.battle, inst.leadNow = heir, life, life.battle, heir
		if S.fightWith then
			S.fightWith(heir.UserId, users, from.UserId)
		end
		-- (the raid's own party follows whoever leads now, and still knows whose people they are)
		for _, r in inst.allies or {} do
			r.relLife = r.relLife or r.hostLife
			r.hostLife = life
		end
		if inst.trialLife then
			inst.trialLife = life
		end
		-- (whoever came for the one before, and for nobody else: MemoryGates)
		if D.memory and D.memory.passed then
			pcall(D.memory.passed, inst)
		end
		return heir
	end

	-- one line for each of them, and the one it has gone to knows it's them
	function P.leads(inst: any, heir: any, lead: string?)
		local before = if lead then lead .. " " else ""
		for p in inst.players do
			if p.Parent and byPlayer[p] == inst then
				L.event:FireClient(p, { fx = "story", who = "", tone = "party", line = before .. (if p == heir then "You lead now." else H.nameOf(heir) .. " leads now.") })
			end
		end
	end

	-- where they stand: their Health goes back to their life, as a share of what it holds
	function P.health(inst: any, player: any, life: any): number?
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 or inst.dream then
			return nil
		end
		local share = math.clamp(h.Health / math.max(1, h.MaxHealth), 0.02, 1)
		life.stats[sim.vital] = math.max(1, math.floor(sim:maxHealthOf(life) * share))
		return share
	end

	function P.out(inst: any, player: any)
		inst.settled = inst.settled or {}
		if inst.settled[player] then
			return
		end
		inst.settled[player] = true
		local life, session = lifeOf(player)
		if not life or not session or inst.lifeRefs[player] ~= life then
			return
		end
		P.health(inst, player, life)
		if sim.pack.carry then
			sim.pack.carry.leave(life)
		end
		-- (the city's own books, for this one alone: the XP, the levy, the street)
		if L.onFinish and not inst.dream then
			local ok, err = pcall(L.onFinish, setmetatable({ players = { [player] = "fled" } }, { __index = inst }), "fled")
			if not ok then
				warn("[GatePass] their own part: " .. tostring(err))
			end
		end
		local key = tostring(life.id)
		local report = Battle.part(sim, inst.hostLife, life, inst.reports[key])
		inst.reports[key] = nil
		life.battleWith = nil
		if S.fightOut then
			S.fightOut(player.UserId)
		end
		if player.Parent then
			local res = S.lifeResponse(session, report)
			if report.homeWord and life.alive then
				res.notice = { level = "small", key = "homeWord", text = report.homeWord }
			end
			res.battleDone = life.battleDone or { outcome = "fled" }
			res.dungeonDone = { outcome = "fled" }
			S.pushTo(player, res)
		end
	end

	function P.apart(inst: any): { [any]: any }
		local out = {}
		for p in inst.settled or {} do
			out[p] = inst.players[p]
			inst.players[p] = nil
		end
		return out
	end

	function P.stale(inst: any): boolean
		local was = inst.host
		local heir = P.pass(inst, was)
		if not heir then
			return false
		end
		H.unmark(inst, was)
		pcall(H.putOutside, was)
		inst.players[was] = nil
		P.leads(inst, heir, H.nameOf(was) .. " is out of the Gate.")
		H.tell(inst)
		return true
	end

	return P
end

return GatePass
