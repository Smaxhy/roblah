--[[
	HUNTER WORK: THE ASSOCIATION'S MISSIONS BOARD (BitLeveling, server). More to do as a Hunter
	than Gates: jobs taken at a board and done live in the walked city, work-licence exams,
	reputation, sponsors, a Hunter to hire, and mana crystals made clear.

	THE BOARD stands at the Association (a prompt: { workBoard = view, open = true }). Five
	missions near your rank, the same for everyone for ten minutes (HunterWork.board):
	  bounty      put down N monsters, in a Gate or in the streets
	  inspection  stand at an open Gate while the reader works; it says what the Gate really is
	              (a Red Gate or a Double Dungeon makes the needle jump)
	  collection  pick up N mana crystals
	  escort      walk a collection crew to a place; stay close; something comes for them
	  mining      mine the crystal veins at a place; something guards them
	  contract    a client hired you: hold a place against waves for a while
	One mission at a time. A finished one pays money and REPUTATION (life.work.rep); a tier of
	reputation raises the pay and opens SPONSORS (one at a time: a share on every job and a perk).

	EXAMS: three work-licence grades (Field, Senior, Master). Each is a fee and a live trial in
	the Association's yard: put the exam monsters down before the clock runs out.

	HIRE A HUNTER (Senior Licence): an NPC Hunter (server/HunterLive/NpcHunters) fights at your
	side for a few minutes.

	MANA CRYSTALS: walk near one and it's picked up; a label floats over each one and over a
	weapon cache; the count of Forge crystals is on the character (attribute "Crystals", the
	HUD's chip); the first one of a life explains itself.

		M.view(player) -> view          M.take(player, id), M.drop(player), M.exam(player, id),
		M.sponsor(player, id), M.hire(player)   each -> res
		M.kill(m, life), M.picked(player, life, rank, pay)   (init's hooks)
		M.step(now)
	Handler: hwWork { op = "view" | "take" | "drop" | "exam" | "sponsor" | "hire", id? }.
	To clients: { workBoard = view, open? }, { work = { title, line, progress, of, left?, at? } | false }.
]]

local Players = game:GetService("Players")

local Missions = {}

function Missions.install(L: any): any
	local Kit = require(script.Parent:WaitForChild("WorkKit"))
	local W = Kit.data()
	local S, sim, HW, Map, Npcs = L.S, L.sim, L.HW, L.Map, L.Npcs
	local M: any = { run = {}, serial = 0 }
	local run: { [any]: any } = M.run
	local rng = Random.new(os.time() % 100000 + 4421)
	local ownSerial = 0
	local function ownIncident(): number
		ownSerial += 1
		return 970000 + ownSerial
	end

	local function lifeOfPlayer(player: any): any
		local session = S.sessions[player]
		return session and L.lifeOf(session) or nil
	end
	local function prankOf(player: any): number
		local session = S.sessions[player]
		return math.clamp(math.max(1, session and L.rankOf(session) or 1), 1, 6)
	end
	local function tell(player: any, data: any)
		pcall(function()
			L.event:FireClient(player, data)
		end)
	end
	local function toast(player: any, text: string, level: string?)
		pcall(S.pushTo, player, { toast = text, toastLevel = level })
	end
	local function boardSeed(): number
		return math.floor(os.time() / W.BOARD_REFRESH)
	end
	local function yard(): Vector3
		return (Map.marks and (Map.marks.hq_entrance or Map.marks.plaza)) or Vector3.new(0, 3, 0)
	end
	local function playerOfLife(life: any): any
		for player in L.walking do
			if lifeOfPlayer(player) == life then
				return player
			end
		end
		return nil
	end

	-- a place for a job: a site a way off from `from` (never where a Gate stands)
	local function placeFor(from: Vector3, minD: number, maxD: number, preferOpen: boolean?): any
		local best, bd = nil, math.huge
		for _, s in Map.sites or {} do
			local d = Kit.flat(s.pos, from)
			local taken = false
			for _, inc in L.incidents do
				if inc.site == s or Kit.flat(inc.pos, s.pos) < 50 then
					taken = true
				end
			end
			if not taken then
				local score = if d < minD then (minD - d) + 1000 elseif d > maxD then (d - maxD) + 500 else math.abs(d - (minD + maxD) / 2)
				-- (an escort walks a straight line: a place with nothing built in the way first)
				if preferOpen and score < 500 and Map.lineOpen then
					local okL, open = pcall(Map.lineOpen, from, s.pos, 2)
					if not (okL and open) then
						score += 300
					end
				end
				if score < bd then
					best, bd = s, score
				end
			end
		end
		return best
	end

	-- ── what a Hunter sees ──
	local function progressView(player: any): any
		local life = lifeOfPlayer(player)
		local a = life and W.state(life).active
		local r = run[player]
		if r and r.exam then
			return { title = "LICENSE EXAM: " .. r.exam.name, line = "Put the exam monsters down before the clock runs out.", progress = r.kills or 0, of = r.exam.foes, left = math.max(0, math.ceil(r.deadline - os.clock())), at = Kit.v3t(r.at), exam = true }
		end
		if not a then
			return false
		end
		local v: any = { id = a.id, kind = a.kind, title = string.upper(a.name), line = W.missionLine(a, a.place), progress = math.floor(a.progress or 0), of = a.n, rank = a.rank }
		if r and r.at then
			v.at = Kit.v3t(r.at)
		end
		if r and r.note then
			v.note = r.note
		end
		return v
	end
	M.progressView = progressView

	function M.view(player: any): any
		local life = lifeOfPlayer(player)
		if not life then
			return { ok = false }
		end
		local work = W.state(life)
		local tierN, tier = W.repTier(work.rep)
		local seed = boardSeed()
		if work.seed ~= seed then
			work.seed = seed
			work.took = {}
		end
		work.took = work.took or {}
		local prank = prankOf(player)
		local missions = {}
		for _, m in W.board(seed, prank) do
			local ok, why = W.canTake(work, m)
			local pay, rep = W.missionPay(m, work)
			table.insert(missions, { id = m.id, kind = m.kind, name = m.name, icon = m.icon, rank = m.rank, line = W.missionLine(m, nil), pay = pay, rep = rep, locked = (not ok) or nil, why = why, done = work.took[m.id] == true or nil })
		end
		local exams = {}
		for _, e in W.EXAMS do
			local ok, why = W.canExam(work, e, life.money or 0)
			table.insert(exams, { id = e.id, name = e.name, line = e.line, fee = e.fee, rep = e.rep, held = work.grade >= e.grade or nil, ok = ok or nil, why = why })
		end
		local sponsors = {}
		for _, sp in W.SPONSORS do
			local ok, why = W.canSponsor(work, sp)
			table.insert(sponsors, { id = sp.id, name = sp.name, line = sp.line, stipend = math.floor(sp.stipend * 100 + 0.5), ok = ok or nil, why = why, mine = work.sponsor == sp.id or nil })
		end
		local nextTier = W.REP[tierN + 1]
		return {
			ok = true, rep = work.rep, tier = tier.name, tierN = tierN, nextAt = nextTier and nextTier.at or nil, nextName = nextTier and nextTier.name or nil,
			grade = work.grade, licence = if work.grade > 0 then W.EXAMS[work.grade].name else "Hunter License", done = work.done,
			missions = missions, active = progressView(player), exams = exams, sponsors = sponsors, sponsor = work.sponsor,
			hire = { cost = W.HIRE.cost[prank], ok = work.grade >= W.HIRE.grade or nil, why = if work.grade >= W.HIRE.grade then nil else ("Needs the " .. W.EXAMS[W.HIRE.grade].name .. "."), on = (run[player] and run[player].hired ~= nil) or nil },
			crystals = (life.mats and life.mats.crystals) or 0, crystalHelp = W.CRYSTALS.lines,
			refresh = W.BOARD_REFRESH - (os.time() % W.BOARD_REFRESH),
		}
	end

	local function pushProgress(player: any)
		tell(player, { work = progressView(player) })
	end

	-- ── a run's things: gone when it ends ──
	local function runOf(player: any): any
		local r = run[player]
		if not r then
			r = { monsters = {}, parts = {}, crew = {} }
			run[player] = r
		end
		r.monsters, r.parts, r.crew = r.monsters or {}, r.parts or {}, r.crew or {}
		return r
	end
	local function clearRun(player: any, keepHired: boolean?)
		local r = run[player]
		if not r then
			return
		end
		for _, m in r.monsters or {} do
			pcall(Npcs.removeMonster, m)
		end
		for _, p in r.parts or {} do
			pcall(function()
				p:Destroy()
			end)
		end
		for _, c in r.crew or {} do
			pcall(Npcs.removeResponder, c)
		end
		local hired, hiredUntil = r.hired, r.hiredUntil
		run[player] = nil
		if keepHired and hired then
			run[player] = { monsters = {}, parts = {}, crew = {}, hired = hired, hiredUntil = hiredUntil }
		elseif hired then
			pcall(Npcs.removeResponder, hired)
		end
	end
	local function spawnFoes(player: any, n: number, rank: number, at: Vector3, radius: number): { any }
		local r = runOf(player)
		local inc = ownIncident()
		local out = {}
		for k = 1, n do
			local a = k / math.max(1, n) * math.pi * 2
			local ok, m = pcall(Npcs.spawnMonster, rank, at + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius), inc)
			if ok and m then
				m.workOf = player
				pcall(function()
					m.model:SetAttribute("Work", player.UserId)
				end)
				table.insert(r.monsters, m)
				table.insert(out, m)
			end
		end
		return out
	end
	local function aliveOf(list: { any }): number
		local n = 0
		for _, m in list do
			if m.hum.Health > 0 and not Kit.gone(m.model) then
				n += 1
			end
		end
		return n
	end

	-- ── a mission ends ──
	local function finish(player: any, outcome: string, line: string?)
		local life = lifeOfPlayer(player)
		if not life then
			clearRun(player, true)
			return
		end
		local work = W.state(life)
		local a = work.active
		work.active = nil
		clearRun(player, true)
		if not a then
			return
		end
		if outcome == "done" then
			local before = W.repTier(work.rep)
			local money, rep = W.missionPay(a, work)
			work.rep += rep
			work.done += 1
			work.kinds[a.kind] = (work.kinds[a.kind] or 0) + 1
			work.took = work.took or {}
			work.took[a.id] = true
			life.flags.work_first = true
			local after, tier = W.repTier(work.rep)
			if after > before then
				life.flags["work_tier_" .. after] = true
			end
			local sp = work.sponsor and W.SPONSOR_BY_ID[work.sponsor]
			Kit.grant(L, player, {
				money = money,
				log = string.format("You finished a job for the Association (%s). It paid %s%s.", string.lower(a.name), Kit.cash(S, money), if sp then (", with " .. sp.name .. "'s share") else ""),
			}, string.format("MISSION DONE  •  %s  •  +%s  •  +%d reputation%s", a.name, Kit.cash(S, money), rep, if after > before then ("  •  You are now " .. tier.name) else ""), { workBoard = M.view(player) })
			if L.progress and L.progress.grant then
				pcall(L.progress.grant, player, S.sessions[player], 60 + a.rank * 40, "mission")
			end
			if line then
				toast(player, line)
			end
		else
			work.rep = math.max(0, work.rep - 2)
			toast(player, line or ("Mission dropped: " .. a.name .. "."), "warning")
			tell(player, { workBoard = M.view(player) })
		end
		tell(player, { work = false })
	end
	M.finish = finish

	-- ── taking one ──
	local SETUP: { [string]: (any, any, any, any) -> (boolean, string?) } = {}
	function SETUP.bounty(_player, _life, a, _r)
		a.place = nil
		return true, nil
	end
	SETUP.collection = SETUP.bounty
	function SETUP.inspection(player, _life, a, r)
		local open = nil
		for _, inc in L.incidents do
			if not inc.broken and not inc.closing then
				open = inc
			end
		end
		if not open and #L.incidents < 3 then
			local ok, inc = pcall(L.spawnIncident, { rank = a.rank, kind = "gate" })
			open = if ok then inc else nil
		end
		a.place = open and tostring(open.label) or "the next Gate that opens"
		r.at = open and open.pos or nil
		r.note = if open then ("The Gate at " .. tostring(open.label)) else "No Gate is open. Wait for the next alert."
		local _ = player
		return true, nil
	end
	function SETUP.escort(player, _life, a, r)
		local root = Kit.rootOf(player)
		local from = if root then root.Position else yard()
		local site = placeFor(from, 120, 320, true)
		if not site then
			return false, "No crew needs walking anywhere right now."
		end
		a.place = site.label
		r.at = site.pos
		r.from = from
		r.total = math.max(1, Kit.flat(from, site.pos))
		for k = 1, 2 do
			local ok, c = pcall(Npcs.responder, "staff", from + Vector3.new(k * 3 - 4, 0, 4), site.pos)
			if ok and c then
				pcall(function()
					c.model.Name = "Collection crew"
					c.model:SetAttribute("Escort", player.UserId)
				end)
				table.insert(r.crew, c)
			end
		end
		r.crewPos = from
		r.ambushAt = 0.5
		return #r.crew > 0, "The crew didn't turn up. Try another job."
	end
	function SETUP.mining(player, _life, a, r)
		local root = Kit.rootOf(player)
		local from = if root then root.Position else yard()
		local site = placeFor(from, 90, 260)
		if not site then
			return false, "No veins to mine right now."
		end
		local def = W.MISSIONS.mining
		a.place = site.label
		r.at = site.pos
		r.veins = {}
		for k = 1, a.n do
			local ang = k / a.n * math.pi * 2
			local at = site.pos + Vector3.new(math.cos(ang) * 11, 0, math.sin(ang) * 11)
			-- (the rock and the stones growing out of it: Hunter/ChestLooks, client/ChestShow)
			local vein = (require(script.Parent:WaitForChild("ChestStand")) :: any).vein(CFrame.new(at) * CFrame.Angles(0, ang, 0), nil)
			vein:SetAttribute("Work", player.UserId)
			vein.Parent = L.world
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Mine"
			prompt.ObjectText = "Crystal vein"
			prompt.HoldDuration = def.hold
			prompt.MaxActivationDistance = 9
			prompt.RequiresLineOfSight = false
			prompt.Parent = vein
			local entry = { part = vein, mined = false }
			table.insert(r.veins, entry)
			table.insert(r.parts, vein)
			pcall(function()
				prompt.Triggered:Connect(function(who)
					M.mine(who, entry)
				end)
			end)
		end
		spawnFoes(player, def.guards, a.rank, site.pos, 6)
		return true, nil
	end
	function SETUP.contract(player, _life, a, r)
		local root = Kit.rootOf(player)
		local from = if root then root.Position else yard()
		local site = placeFor(from, 80, 240)
		if not site then
			return false, "No client is asking right now."
		end
		a.place = site.label
		r.at = site.pos
		r.held = 0
		r.wave = 0
		return true, nil
	end

	function M.take(player: any, id: any): any
		local life = lifeOfPlayer(player)
		if not life or not L.walking[player] then
			return { ok = false, error = "Walk the city first." }
		end
		if not life.flags.licensed then
			return { ok = false, error = "The board is for licensed Hunters." }
		end
		local work = W.state(life)
		if work.active or (run[player] and run[player].exam) then
			return { ok = false, error = "Finish the job you have first (or drop it)." }
		end
		local seed = boardSeed()
		if work.seed ~= seed then
			work.seed, work.took = seed, {}
		end
		local pick = nil
		for _, m in W.board(seed, prankOf(player)) do
			if m.id == id then
				pick = m
			end
		end
		if not pick then
			return { ok = false, error = "That job is off the board. Look again." }
		end
		if work.took and work.took[pick.id] then
			return { ok = false, error = "You already did that one. New jobs come every ten minutes." }
		end
		local ok, why = W.canTake(work, pick)
		if not ok then
			return { ok = false, error = why }
		end
		local a = { id = pick.id, kind = pick.kind, rank = pick.rank, n = pick.n, pay = pick.pay, rep = pick.rep, name = pick.name, progress = 0 }
		local r = runOf(player)
		local okS, good, whyS = pcall(SETUP[pick.kind], player, life, a, r)
		if not okS or not good then
			clearRun(player, true)
			return { ok = false, error = (okS and whyS) or "That job fell through. Try another." }
		end
		work.active = a
		pushProgress(player)
		return { ok = true, toast = "JOB TAKEN  •  " .. a.name .. ": " .. W.missionLine(a, a.place), workBoard = M.view(player) }
	end

	function M.drop(player: any): any
		local life = lifeOfPlayer(player)
		if not life or not W.state(life).active then
			return { ok = false, error = "You have no job." }
		end
		finish(player, "dropped", nil)
		return { ok = true, workBoard = M.view(player) }
	end

	local function advance(player: any, a: any, by: number)
		a.progress = math.min(a.n, (a.progress or 0) + by)
		if a.progress >= a.n then
			finish(player, "done", nil)
		else
			pushProgress(player)
		end
	end

	-- a vein mined
	function M.mine(player: any, entry: any): boolean
		local life = lifeOfPlayer(player)
		local a = life and W.state(life).active
		local r = run[player]
		if not (a and a.kind == "mining" and r and r.veins and table.find(r.veins, entry)) or entry.mined then
			return false
		end
		local root = Kit.rootOf(player)
		if not root or (root.Position - entry.part.Position).Magnitude > 14 then
			return false
		end
		entry.mined = true
		pcall(function()
			entry.part:Destroy()
		end)
		local def = W.MISSIONS.mining
		local sp = W.state(life).sponsor
		local got = math.max(1, math.floor(def.crystals[a.rank] / a.n * (if sp == "auric" then 2 else 1) + 0.5))
		if L.Forge and L.Forge.gain then
			pcall(L.Forge.gain, life, got)
		end
		toast(player, string.format("+%d Forge crystals from the vein", got))
		advance(player, a, 1)
		return true
	end

	-- ── init's hooks ──
	function M.kill(m: any, life: any)
		local player = playerOfLife(life)
		if not player or m.summoned then
			return
		end
		local r = run[player]
		if r and r.exam and m.workOf == player and r.examFoes and table.find(r.examFoes, m) then
			r.kills = (r.kills or 0) + 1
			pushProgress(player)
			return
		end
		local a = W.state(life).active
		if a and a.kind == "bounty" then
			advance(player, a, 1)
		end
	end
	function M.picked(player: any, life: any, _rank: number, _pay: number)
		local work = W.state(life)
		if work.sponsor == "ironlace" and L.Forge and L.Forge.gain then
			pcall(L.Forge.gain, life, 1)
		end
		if not life.flags.work_crystal then
			life.flags.work_crystal = true
			toast(player, W.CRYSTALS.first)
		end
		pcall(function()
			player.Character:SetAttribute("Crystals", (life.mats and life.mats.crystals) or 0)
		end)
		local a = work.active
		if a and a.kind == "collection" then
			advance(player, a, 1)
		end
	end

	-- ── exams, sponsors, a Hunter for hire ──
	function M.exam(player: any, id: any): any
		local life = lifeOfPlayer(player)
		local e = W.EXAM_BY_ID[tostring(id)]
		if not life or not e or not L.walking[player] then
			return { ok = false, error = "Walk up to the board first." }
		end
		local work = W.state(life)
		if work.active or (run[player] and run[player].exam) then
			return { ok = false, error = "Finish what you're doing first." }
		end
		local why0 = L.busy and L.busy(player)
		if why0 then
			return { ok = false, error = why0 }
		end
		local ok, why = W.canExam(work, e, life.money or 0)
		if not ok then
			return { ok = false, error = why }
		end
		life.money -= e.fee
		local r = runOf(player)
		local root = Kit.rootOf(player)
		r.exam = e
		r.at = (if root then root.Position else yard()) + Vector3.new(0, 0, 18)
		r.deadline = os.clock() + e.seconds
		r.kills = 0
		r.examFoes = spawnFoes(player, e.foes, prankOf(player), r.at, 9)
		pushProgress(player)
		return { ok = true, toast = string.format("EXAM STARTED  •  %s: put down %d monsters in %d seconds.", e.name, e.foes, e.seconds), workBoard = M.view(player) }
	end
	local function examEnd(player: any, passed: boolean)
		local r = run[player]
		local e = r and r.exam
		if not e then
			return
		end
		r.exam = nil
		clearRun(player, true)
		local life = lifeOfPlayer(player)
		if life and passed then
			local work = W.state(life)
			work.grade = math.max(work.grade, e.grade)
			life.flags["work_grade_" .. e.grade] = true
			Kit.grant(L, player, { log = string.format("You passed the Association's exam for the %s.", e.name) }, "EXAM PASSED  •  You hold the " .. e.name .. ". " .. e.line, { workBoard = M.view(player) })
		elseif life then
			toast(player, "EXAM FAILED  •  The clock ran out. You can take it again.", "warning")
			tell(player, { workBoard = M.view(player) })
		end
		tell(player, { work = false })
	end

	function M.sponsor(player: any, id: any): any
		local life = lifeOfPlayer(player)
		local sp = W.SPONSOR_BY_ID[tostring(id)]
		if not life then
			return { ok = false, error = "Start a life first." }
		end
		local work = W.state(life)
		if id == false or id == "none" then
			work.sponsor = nil
			return { ok = true, workBoard = M.view(player), toast = "You have no sponsor now." }
		end
		if not sp then
			return { ok = false, error = "No such sponsor." }
		end
		local ok, why = W.canSponsor(work, sp)
		if not ok then
			return { ok = false, error = why }
		end
		work.sponsor = sp.id
		life.flags.work_sponsored = true
		return { ok = true, workBoard = M.view(player), toast = string.format("SPONSOR  •  %s signed you. +%d%% on every job. %s", sp.name, math.floor(sp.stipend * 100 + 0.5), sp.line) }
	end

	function M.hire(player: any): any
		local life = lifeOfPlayer(player)
		if not life or not L.walking[player] then
			return { ok = false, error = "Walk the city first." }
		end
		local work = W.state(life)
		if work.grade < W.HIRE.grade then
			return { ok = false, error = "Needs the " .. W.EXAMS[W.HIRE.grade].name .. "." }
		end
		local r = runOf(player)
		if r.hired and not Kit.gone(r.hired.model) then
			return { ok = false, error = "Your hired Hunter is still with you." }
		end
		local rank = prankOf(player)
		local cost = W.HIRE.cost[rank]
		if (life.money or 0) < cost then
			return { ok = false, error = "A Hunter of your rank costs " .. Kit.cash(S, cost) .. "." }
		end
		local root = Kit.rootOf(player)
		if not (root and Npcs.hunters and Npcs.hunters.friendly) then
			return { ok = false, error = "Nobody is free right now." }
		end
		local ok, h = pcall(Npcs.hunters.friendly, rank, nil, root.Position + Vector3.new(4, 0, 4), { hostLife = life, follow = root.Position, name = "Hired Hunter", tag = "hired" })
		if not ok or not h then
			return { ok = false, error = "Nobody is free right now." }
		end
		life.money -= cost
		r.hired = h
		r.hiredUntil = os.clock() + W.HIRE.seconds
		return { ok = true, workBoard = M.view(player), toast = string.format("HIRED  •  A %s-rank Hunter fights beside you for %d minutes (%s).", W.LETTERS[rank], math.floor(W.HIRE.seconds / 60), Kit.cash(S, cost)) }
	end

	-- ── the clock ──
	local STEP: { [string]: (any, any, any, any, number, number) -> () } = {}
	function STEP.inspection(player, _life, a, r, now, dt)
		local root = Kit.rootOf(player)
		local def = W.MISSIONS.inspection
		local near = nil
		for _, inc in L.incidents do
			if not inc.broken and not inc.closing and root and Kit.flat(root.Position, inc.pos) <= 28 and math.abs(root.Position.Y - inc.pos.Y) < 40 then
				near = inc
			end
		end
		if not near then
			r.hold = 0
			-- (keep the marker on a Gate that's open)
			if not r.at or now - (r.lookedAt or 0) > 3 then
				r.lookedAt = now
				r.at, r.note = nil, "No Gate is open. Wait for the next alert."
				for _, inc in L.incidents do
					if not inc.broken and not inc.closing then
						r.at, r.note = inc.pos, "The Gate at " .. tostring(inc.label)
					end
				end
			end
			return
		end
		r.hold = (r.hold or 0) + dt
		r.note = string.format("Reading the Gate... %d s", math.max(0, math.ceil(def.hold - r.hold)))
		if r.hold >= def.hold then
			local odd = near.kind == "red" or near.kind == "double"
			near.inspected = true
			finish(player, "done", if odd
				then string.format("THE NEEDLE JUMPED at %s: this Gate is not what it reads as. Go in ready, or not at all.", tostring(near.label))
				else string.format("The reading holds at %s: %s-rank, as posted.", tostring(near.label), W.LETTERS[math.clamp(near.readRank or 1, 1, 6)]))
		end
	end
	function STEP.escort(player, _life, a, r, now, dt)
		local def = W.MISSIONS.escort
		local root = Kit.rootOf(player)
		if not root or #r.crew == 0 then
			return
		end
		local here = r.crewPos
		local left = Kit.flat(here, r.at)
		a.progress = 0
		-- the ambush, halfway
		if r.ambushAt and left <= r.total * (1 - r.ambushAt) then
			r.ambushAt = nil
			r.ambush = spawnFoes(player, def.ambush, a.rank, here + (r.at - here).Unit * 14, 5)
			toast(player, "Something is coming for the crew!", "danger")
		end
		local fighting = r.ambush and aliveOf(r.ambush) > 0
		local near = Kit.flat(root.Position, here) <= def.near
		if fighting then
			r.note = "Keep the crew safe: put down what came for them."
		elseif not near then
			r.note = "The crew stopped. Go back to them."
		else
			local step = math.min(left, def.speed * dt)
			local dir = Vector3.new(r.at.X - here.X, 0, r.at.Z - here.Z)
			if dir.Magnitude > 0.01 then
				here += dir.Unit * step
			end
			r.crewPos = here
			for k, c in r.crew do
				pcall(function()
					c.model:PivotTo(CFrame.new(here + Vector3.new(k * 3 - 4, 3, 0)))
				end)
			end
			r.note = string.format("%d m to go", math.floor(Kit.flat(here, r.at) / 10 + 0.5) * 10)
		end
		if Kit.flat(r.crewPos, r.at) <= 6 then
			finish(player, "done", "The crew is at work. They'll remember who walked them there.")
		end
		local _ = now
	end
	function STEP.mining(player, _life, a, r, _now, _dt)
		r.note = if aliveOf(r.monsters) > 0 then "Something guards the veins." else "Hold the prompt on a vein to mine it."
		local _ = player
		local _2 = a
	end
	function STEP.contract(player, _life, a, r, now, dt)
		local def = W.MISSIONS.contract
		local root = Kit.rootOf(player)
		if not root then
			return
		end
		local d = Kit.flat(root.Position, r.at)
		if d > 45 then
			r.note = if r.held > 0 then "You left the place. Go back." else "Go to the place marked."
			return
		end
		r.held += dt
		a.progress = math.min(a.n, math.floor(r.held))
		local wantWave = math.min(def.waves, math.floor(r.held / (a.n / def.waves)) + 1)
		if wantWave > r.wave then
			r.wave = wantWave
			spawnFoes(player, def.per, a.rank, r.at, 16)
			toast(player, string.format("Wave %d of %d is coming for the client.", r.wave, def.waves), "danger")
		end
		r.note = string.format("Hold: %d s left", math.max(0, math.ceil(a.n - r.held)))
		if r.held >= a.n then
			finish(player, "done", "The client is safe, and says so to everyone.")
		end
		local _ = now
	end

	local crystalSeen: { [any]: { [any]: boolean } } = setmetatable({}, { __mode = "k" }) :: any
	local function autoPickup(player: any, root: BasePart)
		local folder = L.crystals and L.crystals.folder
		local pick = L.crystals and L.crystals.pickUp
		if not (folder and pick) then
			return
		end
		local seen = crystalSeen[player]
		if not seen then
			seen = setmetatable({}, { __mode = "k" }) :: any
			crystalSeen[player] = seen
		end
		for _, c in folder:GetChildren() do
			if c.Name == "ManaCrystal" and not seen[c] and (c.Position - root.Position).Magnitude <= W.CRYSTALS.autoRadius then
				seen[c] = true
				pcall(pick, player, c)
			end
		end
	end

	local lastStep, lastSecond = nil, 0
	function M.step(now: number)
		local dt = math.clamp(now - (lastStep or now), 0, 1)
		lastStep = now
		local second = now - lastSecond >= 1
		if second then
			lastSecond = now
		end
		if M.labelDrops then
			pcall(M.labelDrops)
		end
		for player in L.walking do
			local life = lifeOfPlayer(player)
			local root = Kit.rootOf(player)
			if life and root and player.Parent then
				autoPickup(player, root)
				local work = W.state(life)
				local a = work.active
				local r = run[player]
				if r and r.exam then
					if (r.kills or 0) >= r.exam.foes or aliveOf(r.examFoes or {}) == 0 then
						examEnd(player, true)
					elseif now >= r.deadline then
						examEnd(player, false)
					elseif second then
						pushProgress(player)
					end
				elseif a then
					-- (a job from before a rejoin has nothing in the world: it starts over)
					if not r or (a.kind ~= "bounty" and a.kind ~= "collection" and not r.at and a.kind ~= "inspection") then
						r = runOf(player)
						local okS, good = pcall(SETUP[a.kind], player, life, a, r)
						if not okS or not good then
							finish(player, "dropped", "That job fell through: " .. a.name .. ".")
							continue
						end
					end
					local fn = STEP[a.kind]
					if fn then
						local okF, err = pcall(fn, player, life, a, r, now, dt)
						if not okF then
							warn("[Missions] " .. a.kind .. ": " .. tostring(err))
							finish(player, "dropped", "That job fell through: " .. a.name .. ".")
							continue
						end
					end
					if second and W.state(life).active == a then
						pushProgress(player)
					end
				end
				-- a hired Hunter follows, and goes home when the time is up
				r = run[player]
				if r and r.hired then
					if now >= (r.hiredUntil or 0) or Kit.gone(r.hired.model) or r.hired.hum.Health <= 0 then
						pcall(Npcs.removeResponder, r.hired)
						r.hired = nil
						toast(player, "Your hired Hunter's time is up.")
					else
						r.hired.follow = root.Position
					end
				end
				if second then
					pcall(function()
						player.Character:SetAttribute("Crystals", (life.mats and life.mats.crystals) or 0)
					end)
				end
			end
		end
		-- (someone who stopped walking: their job's things go; the job waits on the life)
		for player in run do
			if not L.walking[player] or not player.Parent then
				clearRun(player, false)
			end
		end
	end

	-- ── labels on what drops ──
	local function label(part: any, text: string, color: Color3)
		local bb = Instance.new("BillboardGui")
		bb.Name = "DropLabel"
		bb.Size = UDim2.fromOffset(150, 22)
		bb.StudsOffset = Vector3.new(0, 2.2, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 60
		bb.LightInfluence = 0
		bb.Parent = part
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.GothamBold
		t.TextSize = 13
		t.TextColor3 = color
		t.TextStrokeTransparency = 0.4
		t.Text = text
		t.Parent = bb
	end
	-- (looked for on the clock, not on ChildAdded: a crystal is put in the folder already whole)
	local function labelDrops()
		local folder = L.crystals and L.crystals.folder
		if not folder then
			return
		end
		for _, c in folder:GetChildren() do
			if not c:GetAttribute("Labelled") then
				c:SetAttribute("Labelled", true)
				pcall(function()
					if c.Name == "ManaCrystal" then
						local rank = math.clamp(tonumber(c:GetAttribute("Rank")) or 1, 1, 6)
						-- (a heap of them says it once: three names over one another were no name at all)
						local alone = true
						for _, other in folder:GetChildren() do
							if other ~= c and other.Name == "ManaCrystal" and other:FindFirstChild("DropLabel") and (other.Position - c.Position).Magnitude < 9 then
								alone = false
								break
							end
						end
						if alone then
							label(c, W.LETTERS[rank] .. " MANA CRYSTAL", Color3.fromRGB(150, 220, 255))
						end
						local p = c:FindFirstChildOfClass("ProximityPrompt")
						if p then
							p.ActionText = "Pick up"
							p.ObjectText = W.LETTERS[rank] .. "-rank mana crystal (or just walk over it)"
						end
					elseif c.Name == "WeaponCache" then
						label(c, "WEAPON CACHE", Color3.fromRGB(255, 206, 110))
						local p = c:FindFirstChildOfClass("ProximityPrompt")
						if p then
							p.ObjectText = "Weapon cache: a weapon inside"
						end
					end
				end)
			end
		end
	end
	M.labelDrops = labelDrops

	-- ── the board, and the handler ──
	task.spawn(function()
		local at = Map.marks and (Map.marks.hq_entrance or Map.marks.plaza)
		if not at or not L.world then
			return
		end
		Kit.board(L.world, {
			name = "MissionBoard", at = Map.boardSpots and Map.boardSpots.missions or at + Vector3.new(0, 3, 9), text = "MISSIONS\nBOARD", color = Color3.fromRGB(140, 230, 170),
			action = "Missions board", object = "Jobs · exams · sponsors",
			onUse = function(player: any)
				tell(player, { workBoard = M.view(player), open = true })
			end,
		})
	end)
	pcall(function()
		Players.PlayerRemoving:Connect(function(p)
			clearRun(p, false)
		end)
	end)
	local handlers = S.handlers
	if handlers then
		function handlers.hwWork(player: any, _session: any, payload: any)
			local op = type(payload) == "table" and payload.op or "view"
			local id = type(payload) == "table" and payload.id or nil
			if op == "take" then
				return M.take(player, id)
			elseif op == "drop" then
				return M.drop(player)
			elseif op == "exam" then
				return M.exam(player, id)
			elseif op == "sponsor" then
				return M.sponsor(player, id)
			elseif op == "hire" then
				return M.hire(player)
			end
			local v = M.view(player)
			return { ok = v.ok ~= false, workBoard = v, error = if v.ok == false then "Start a life first." else nil }
		end
	end
	return M
end

return Missions
