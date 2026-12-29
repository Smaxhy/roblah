--[[
	THE ASSOCIATION IN THE WALKED CITY (BitLeveling, server). The rules are in
	src/shared/Games/BitLeveling (Association, Crafting, Assets) and the handlers that work from
	any screen are in server/HunterEstate; this is what needs the city itself.

	AT THE HQ (beside the missions board): two prompts.
		ASSOCIATION DESK   standing, Gate permits, licence renewals, fines, bounty slips,
		                   appraisal of monster cores, the crystal exchange, crystal quests
		                   -> push { openAssoc = true, assoc = view }
		ASSOCIATION BENCH  crafting (scrolls made here): opens the Forge on its CRAFT tab
		                   -> push { openCraft = true }
	  (How the desk and bench LOOK is the city art's: these are plain boards with prompts.)

	WHAT THE CITY TELLS THE ASSOCIATION (init's hook lists; no edits to other modules):
		kill     every monster put down counts toward a bounty slip
		picked   a mana crystal picked up is also kept whole (a grade and a kind), and what it
		         sold for counts toward the year's levy
		gateEnd  a cleared Gate counts toward the levy; scroll enchants count down; a Hunter who
		         walked alone into a Gate over their rank with no permit is fined (a strike)
	A suspended or lapsed licence can't take jobs or exams at the missions board (the hwWork
	handler is wrapped here; Missions itself is untouched). An aircraft makes travel free
	(WorldTravel's fareFor is wrapped the same way).

	WHAT ASSETS DO OUT HERE:
		asGate   { practice? }   your private Gate (or your training hall's practice Gate) opens
		                         at the nearest free site
		asGuards {}              your bodyguards come and fight beside you for a while
	S.assocAssign(player, life, rank) opens the Gate a permit assigns.
]]

local Players = game:GetService("Players")

local Mod = {}

function Mod.install(L: any): any
	local Kit = require(script.Parent:WaitForChild("WorkKit"))
	local S, sim, Map, Npcs = L.S, L.sim, L.Map, L.Npcs
	local Estate = sim.pack.estate
	if not Estate then
		return nil
	end
	local Association, Crafting, Assets = Estate.Association, Estate.Crafting, Estate.Assets
	local Forge = L.Forge
	local M: any = { guards = {}, cool = {} }
	local LETTERS = Crafting.LETTERS
	local GATE_COOL, PRACTICE_COOL, GUARD_COOL, GUARD_TIME = 300, 600, 900, 480

	local function lifeOfPlayer(player: any): any
		local session = S.sessions[player]
		return session and L.lifeOf(session) or nil
	end
	local function playerOfLife(life: any): any
		for player in L.walking do
			if lifeOfPlayer(player) == life then
				return player
			end
		end
		return nil
	end
	local function toast(player: any, text: string, level: string?)
		pcall(S.pushTo, player, { toast = text, toastLevel = level })
	end
	local function hq(): Vector3
		return (Map.marks and (Map.marks.hq_entrance or Map.marks.plaza)) or Vector3.new(0, 3, 0)
	end

	-- ── the desk and the bench ──
	local spots: { any } = {}
	function S.isWalking(player: any): boolean
		return L.walking[player] ~= nil
	end
	S.liveBusy = L.busy
	function S.assocDeskAt(player: any): boolean
		local root = Kit.rootOf(player)
		if not root then
			return false
		end
		for _, part in spots do
			if not Kit.gone(part) and (root.Position - part.CFrame.Position).Magnitude <= 26 then
				return true
			end
		end
		return false
	end
	local function deskView(player: any): any?
		local session = S.sessions[player]
		local h = S.handlers and S.handlers.hqView
		if not (session and h) then
			return nil
		end
		local ok, res = pcall(h, player, session, {})
		return ok and type(res) == "table" and res.assoc or nil
	end
	task.spawn(function()
		if not L.world then
			return
		end
		local at = hq()
		local desk = Kit.board(L.world, {
			name = "AssociationDesk", at = Map.boardSpots and Map.boardSpots.desk or at + Vector3.new(10, 3, 9), text = "ASSOCIATION\nDESK", color = Color3.fromRGB(255, 206, 110),
			action = "Association desk", object = "Permits · exchange · license · quests",
			onUse = function(player: any)
				pcall(S.pushTo, player, { openAssoc = true, assoc = deskView(player) })
			end,
		})
		local bench = Kit.board(L.world, {
			name = "AssociationBench", at = Map.boardSpots and Map.boardSpots.bench or at + Vector3.new(-10, 3, 9), text = "CRAFTING\nBENCH", color = Color3.fromRGB(150, 220, 255),
			action = "Crafting bench", object = "Scrolls · parts · refining",
			onUse = function(player: any)
				pcall(S.pushTo, player, { openCraft = true })
			end,
		})
		table.insert(spots, desk)
		table.insert(spots, bench)
	end)

	-- ── init's hooks ──
	function M.kill(m: any, life: any)
		if type(life) == "table" and life.flags and life.flags.licensed and type(m) == "table" and not m.summoned then
			Association.kill(life, tonumber(m.rank) or 1)
		end
	end
	function M.picked(player: any, life: any, rank: number, pay: number)
		local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
		local kind = Crafting.gain(life, nil, r, 1)
		Association.earn(life, tonumber(pay) or 0)
		local fx = Assets.fx(life)
		if fx.pickup > 0 and Forge and Forge.gain then
			pcall(Forge.gain, life, fx.pickup)
		end
		if not life.flags.craft_crystal then
			life.flags.craft_crystal = true
			toast(player, string.format("You kept a whole %s-grade %s crystal too. Crystals craft parts, gear and scrolls on the Forge's CRAFT tab.", LETTERS[r], Crafting.KIND[kind].name))
		end
	end
	function M.gateEnd(inst: any, outcome: string)
		if type(inst) ~= "table" then
			return
		end
		local rank = math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)
		-- (who went in: is anyone there of the Gate's rank? then nobody raided over their permit)
		local top = 0
		for p in inst.players or {} do
			local life = lifeOfPlayer(p)
			if life then
				top = math.max(top, Association.prankOf(sim, life))
			end
		end
		for _, r in inst.recs or {} do
			top = math.max(top, tonumber(r.rank) or 0) -- (and whoever was there and has left)
		end
		for p, st in inst.players or {} do
			local life = lifeOfPlayer(p)
			if life and life.flags.licensed then
				if outcome == "won" and st ~= "fled" then
					Association.earn(life, (Forge and Forge.INCOME.chest[rank] or 1) * 7)
					local est = life.estate
					if type(est) == "table" and (tonumber(est.hidden) or 0) > 0 then
						est.hidden -= 1
						pcall(Forge.gain, life, Forge.GAIN.clear[rank], rank, 1)
						Crafting.gain(life, nil, rank, 4)
						toast(p, "Your scroll opened a hidden room on the way out: more crystals and a core.")
					end
				end
				if type(life.scrollBuffs) == "table" and #life.scrollBuffs > 0 then
					local ended = Crafting.tickBuffs(life, false)
					if #ended > 0 then
						toast(p, "A scroll's enchant has worn off.")
					end
				end
				-- the rules: alone, over your rank, no permit, in a plain Gate
				local plain = not (inst.kind == "red" or inst.kind == "double" or inst.safe or inst.story or inst.raid)
				local carried = type(inst.carried) == "table" and inst.carried[p]
				if plain and not carried and top < rank and rank > Association.allowedRank(sim, life) then
					local amount, suspended = Association.fine(life, "unlicensed", rank, Association.branchOf(sim, life))
					toast(p, string.format("FINED  •  %s. You walked into %s-rank Gate over your permit: %s to pay at the desk.%s", Association.PEOPLE.inspector.name, (if rank == 1 or rank >= 5 then "an " else "a ") .. LETTERS[rank], Kit.cash(S, amount), if suspended then " Three strikes: your license is SUSPENDED for a year." else " That is a strike."), "warning")
				end
			end
		end
	end

	-- ── a suspended licence at the missions board; an aircraft at the travel desk ──
	local handlers = S.handlers
	if handlers and handlers.hwWork then
		local inner = handlers.hwWork
		handlers.hwWork = function(player: any, session: any, payload: any)
			local op = type(payload) == "table" and payload.op
			if op == "take" or op == "exam" or op == "hire" then
				local life = lifeOfPlayer(player)
				local why = life and life.flags.licensed and Association.blocked(life)
				if why then
					return { ok = false, error = why }
				end
			end
			return inner(player, session, payload)
		end
	end
	if L.travel and type(L.travel.fareFor) == "function" then
		local inner = L.travel.fareFor
		L.travel.fareFor = function(player: any, city: any): number
			local fare = inner(player, city)
			local life = lifeOfPlayer(player)
			if life and fare > 0 then
				local fx = Assets.fx(life)
				if fx.fareAll > 0 then
					return 0
				end
				if fx.fareHome > 0 then
					-- (where you are now: WorldTravel's own reading)
					local from = "korea"
					pcall(function()
						local _, hereId = L.travel.where(player)
						from = (L.travel.byId[hereId] and L.travel.byId[hereId].country) or from
					end)
					if type(city) == "table" and city.country == from then
						return 0
					end
				end
			end
			return fare
		end
	end

	-- ── Gates the Association (or your own licence) opens for you ──
	local function openGate(player: any, rank: number): (any, string?)
		local root = Kit.rootOf(player)
		if not root then
			return nil, "Walk the city first."
		end
		if #L.incidents >= 8 then
			return nil, "Too many Gates are open in the city right now. Try again soon."
		end
		-- (the nearest place to them that is well away from every open Gate: Pacing.spread)
		local free, open = {}, {}
		for _, s in Map.sites or {} do
			if Kit.flat(s.pos, root.Position) > 30 then
				table.insert(free, s)
			end
		end
		table.sort(free, function(a, b)
			return Kit.flat(a.pos, root.Position) < Kit.flat(b.pos, root.Position)
		end)
		for _, inc in L.incidents do
			table.insert(open, inc.pos)
		end
		local best = require(script.Parent:WaitForChild("Pacing")).spread(free, open, 1)[1]
		if not best then
			return nil, "No free place for a Gate right now."
		end
		local ok, inc = pcall(L.spawnIncident, { rank = rank, kind = "gate", site = best })
		if not ok or not inc then
			return nil, "The Gate wouldn't open. Try again soon."
		end
		return inc, nil
	end
	function S.assocAssign(player: any, _life: any, rank: number): string?
		if not L.walking[player] then
			return nil
		end
		local inc = openGate(player, math.clamp(rank, 1, 6))
		return inc and tostring(inc.label or inc.placeName or "a place nearby") or nil
	end
	local function ready(player: any, key: string, wait: number): (boolean, number)
		local c = M.cool[player]
		if not c then
			c = {}
			M.cool[player] = c
		end
		local left = (c[key] or 0) - os.clock()
		if left > 0 then
			return false, math.ceil(left)
		end
		c[key] = os.clock() + wait
		return true, 0
	end
	local function unready(player: any, key: string)
		if M.cool[player] then
			M.cool[player][key] = nil
		end
	end
	if handlers then
		function handlers.asGate(player: any, _session: any, payload: any)
			local life = lifeOfPlayer(player)
			if not life or not L.walking[player] then
				return { ok = false, error = "Walk the city first: your Gate opens out there." }
			end
			local why = L.busy and L.busy(player)
			if why then
				return { ok = false, error = why }
			end
			local fx = Assets.fx(life)
			local practice = type(payload) == "table" and payload.practice == true
			local prank = Association.prankOf(sim, life)
			local rank, key, wait
			if practice then
				if fx.practice <= 0 then
					return { ok = false, error = "A practice Gate comes with a Sparring Complex (the training hall's second tier)." }
				end
				rank, key, wait = math.max(1, prank - 1), "practice", PRACTICE_COOL
			else
				if fx.gate <= 0 then
					return { ok = false, error = "You don't hold a private Gate license. Buy one in MY PLACES." }
				end
				rank, key, wait = math.clamp(math.floor(tonumber(type(payload) == "table" and payload.rank) or fx.gate), 1, fx.gate), "gate", GATE_COOL
			end
			local okR, left = ready(player, key, wait)
			if not okR then
				return { ok = false, error = string.format("Your Gate is settling. It can open again in %d seconds.", left) }
			end
			local inc, whyG = openGate(player, rank)
			if not inc then
				unready(player, key)
				return { ok = false, error = whyG }
			end
			-- (a Gate of your own is always within your rights)
			local s = Association.state(life)
			if not (type(s.permit) == "table" and s.permit.age == life.age and s.permit.rank >= rank) then
				s.permit = { rank = rank, age = life.age or 0 }
			end
			return { ok = true, toast = string.format("%s  •  %s-rank, at %s. It is yours: go in when you like.", if practice then "PRACTICE GATE OPEN" else "YOUR GATE IS OPEN", LETTERS[rank], tostring(inc.label or inc.placeName or "a place nearby")) }
		end
		function handlers.asGuards(player: any)
			local life = lifeOfPlayer(player)
			local root = Kit.rootOf(player)
			if not life or not root or not L.walking[player] then
				return { ok = false, error = "Walk the city first: your guards meet you out there." }
			end
			local fx = Assets.fx(life)
			if not fx.guards then
				return { ok = false, error = "You have no bodyguards. Hire a team in MY PLACES." }
			end
			if not (Npcs.hunters and Npcs.hunters.friendly) then
				return { ok = false, error = "Nobody is free right now." }
			end
			local okR, left = ready(player, "guards", GUARD_COOL)
			if not okR then
				return { ok = false, error = string.format("Your guards are resting. They can come again in %d seconds.", left) }
			end
			local list = {}
			for k = 1, fx.guards[1] do
				local ok, h = pcall(Npcs.hunters.friendly, fx.guards[2], nil, root.Position + Vector3.new(k * 4 - 6, 0, 5), { hostLife = life, follow = root.Position, name = "Bodyguard", tag = "guard" })
				if ok and h then
					table.insert(list, h)
				end
			end
			if #list == 0 then
				unready(player, "guards")
				return { ok = false, error = "Nobody is free right now." }
			end
			M.guards[player] = { list = list, till = os.clock() + GUARD_TIME }
			return { ok = true, toast = string.format("YOUR GUARDS ARE HERE  •  %d %s-rank Hunter%s for %d minutes.", #list, LETTERS[fx.guards[2]], if #list == 1 then "" else "s", GUARD_TIME / 60) }
		end
	end

	local function sendHome(player: any)
		local g = M.guards[player]
		M.guards[player] = nil
		for _, h in (g and g.list) or {} do
			pcall(Npcs.removeResponder, h)
		end
	end
	function M.step(now: number)
		for player, g in M.guards do
			local root = Kit.rootOf(player)
			if not L.walking[player] or not root or os.clock() >= g.till then
				sendHome(player)
				if player.Parent then
					toast(player, "Your guards have gone back to their post.")
				end
			else
				for _, h in g.list do
					h.follow = root.Position
				end
			end
		end
		local _ = now
	end
	pcall(function()
		Players.PlayerRemoving:Connect(function(p)
			sendHome(p)
			M.cool[p] = nil
		end)
	end)
	return M
end

return Mod
