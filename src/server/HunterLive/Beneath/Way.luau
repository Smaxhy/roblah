--[[
	HOW THE DUNGEON BENEATH IS FOUND (Shared/Beneath/Config.FIND says how often). A Gate above S, or now and then an
	S one, is over: its boss is down, its chest stands there. The light of the way out doesn't come, and the door you
	came in by is a wall. Then the wall behind the boss breaks, and something very old comes out of it.

	Nobody is ever told that this can happen, and nobody is held: press at it and go down; or don't, and after
	FIND.back seconds the stone goes still and the way out is there again. LEAVE in the menu works all the time.

	Or THE HIDDEN QUEST (Config.QUEST): from A rank on, in the middle of a Gate, its letters are suddenly there. That
	Gate's boss down, and the way is there for certain.

		W.cleared(inst, room)        one of its rooms is clear: the first one may bring the quest
		W.give(inst)                 the quest, now         W.boss(inst)   its boss has come: said once more
		W.forceQuest = true          the next Gate has it (the mod menu)
		W.found(inst) -> boolean     a Gate was won: is it this one? (true: Dungeon makes no way out, W does)
		W.step(inst, now)            while it stands there
		W.force = true               the next Gate that is won has it (the mod menu)
		W.enter(player, mates?) -> err?     straight down, from wherever they are
	On a life (HunterWorld.state): beneath = { n = such Gates since it was last found, q = Gates since the quest last came, found, won }.
]]
local Way = {}
local V3 = Vector3.new

Way.TUNE = {
	quiet = 6, -- (seconds after the boss: the chest, the silence, no door)
	scene = 7.5, -- (the gate comes out of the wall)
	join = 8, -- (the first one goes down: this long for the others to say so too)
}

function Way.install(B: any): any
	local W: any = { force = false, forceQuest = false }
	local D, X = B.D, B.X
	local L, S, sim = X.L, X.S, X.sim
	local T, FIND, QUEST = Way.TUNE, B.Config.FIND, B.Config.QUEST
	local Battle = X.Battle

	local function levelOf(session: any): number
		local up = S.HunterLive and S.HunterLive.upgrades
		local ok, n = pcall(function()
			return up.levelOf(session)
		end)
		return if ok and type(n) == "number" then n else 0
	end
	local function bookOf(life: any): any
		local gw = X.HW.state(life)
		gw.beneath = if type(gw.beneath) == "table" then gw.beneath else {}
		return gw.beneath
	end
	W.bookOf = bookOf
	-- strong enough to be let see it at all
	function W.may(player: Player): boolean
		local session, life = S.sessions[player], X.lifeOf(player)
		return session ~= nil and life ~= nil and life.alive ~= false and life.flags ~= nil and life.flags.licensed == true
			and (X.HW.playerRank(sim, life) or 0) >= FIND.rank and levelOf(session) >= FIND.level
	end
	local function line(inst: any, words: string, tone: string?)
		X.fxTo(inst, "story", { who = "", line = words, tone = tone })
	end

	-- an ordinary Gate, with a last room to put a door into
	local function plain(inst: any): boolean
		local last = inst.rooms[#inst.rooms]
		return B.Config.LIVE and B.Gate.LIVE and inst.raid and inst.kind == "raid" and not (inst.story or inst.maiden or inst.practice or inst.battle.practice)
			and last ~= nil and last.layout ~= nil
	end
	-- ── the hidden quest ──
	function W.mayQuest(player: Player): boolean
		local life = X.lifeOf(player)
		return S.sessions[player] ~= nil and life ~= nil and life.alive ~= false and life.flags ~= nil and life.flags.licensed == true
			and (X.HW.playerRank(sim, life) or 0) >= QUEST.rank
	end
	function W.give(inst: any): boolean
		if inst.done or inst.closed or inst.sysQuest or not plain(inst) then
			return false
		end
		inst.sysQuest = true
		for _, player in X.standing(inst) do
			if W.mayQuest(player) then
				bookOf(X.lifeOf(player)).q = 0
			end
		end
		B.cue(inst, "quest", { say = "QUEST" })
		return true
	end
	function W.cleared(inst: any, _room: any)
		-- (one throw for each Gate and party, at its first room)
		if inst.sysAsked or not plain(inst) then
			return
		end
		inst.sysAsked = true
		local yes = W.forceQuest == true
		W.forceQuest = false
		if not yes and (inst.rank or 0) >= QUEST.gate then
			for _, player in X.standing(inst) do
				if W.mayQuest(player) then
					local book = bookOf(X.lifeOf(player))
					book.q = (tonumber(book.q) or 0) + 1
					local chance = if (tonumber(book.won) or 0) > 0 then QUEST.again else QUEST.chance
					yes = yes or book.q >= QUEST.sure or X.random() < chance
				end
			end
		end
		if yes then
			inst.sysDue = true
			task.delay(QUEST.after[1] + X.random() * (QUEST.after[2] - QUEST.after[1]), W.give, inst)
		end
	end
	function W.boss(inst: any)
		if inst.sysAsked and not inst.sysQuest and inst.sysDue then
			W.give(inst)
		elseif inst.sysQuest then
			B.cue(inst, "quest", { say = "QUEST_BOSS" })
		end
	end

	function W.found(inst: any): boolean
		local sure = W.force or inst.sysQuest == true
		if not plain(inst) or inst.rank < FIND.rank and not sure then
			return false
		end
		local who = {}
		for _, player in X.standing(inst) do
			if sure or W.may(player) then
				table.insert(who, player)
			end
		end
		if #who == 0 then
			return false
		end
		-- (the book of whoever has looked longest: one throw for the whole party)
		local yes = sure
		for _, player in who do
			local book = bookOf(X.lifeOf(player))
			book.n = (tonumber(book.n) or 0) + 1
			local chance = if (tonumber(book.won) or 0) > 0 then FIND.again elseif inst.plus then FIND.above else FIND.s
			if not yes and (book.n >= FIND.sure or X.random() < chance) then
				yes = true
			end
		end
		if not yes then
			return false
		end
		W.force = false
		for _, player in who do
			local book = bookOf(X.lifeOf(player))
			book.n, book.found = 0, (tonumber(book.found) or 0) + 1
		end
		if inst.portal then
			inst.portal:Destroy()
			inst.portal = nil
		end
		local now = os.clock()
		inst.beneath = { at = "quiet", untilT = now + T.quiet, yes = {} }
		inst.closeAt = now + T.quiet + T.scene + FIND.back + 60
		return true
	end

	-- where it comes out: the boss room's far wall, looking at whoever came in
	local function spot(inst: any): (CFrame, number, number)
		local l = inst.rooms[#inst.rooms].layout
		local c, near = l.center, l.near or (l.center + V3(0, 0, l.size.Y / 2))
		local dir = V3(c.X - near.X, 0, c.Z - near.Z)
		dir = if dir.Magnitude > 1 then dir.Unit else V3(0, 0, -1)
		-- (a room's own axes: the wall across from the way in)
		dir = if math.abs(dir.X) > math.abs(dir.Z) then V3(math.sign(dir.X), 0, 0) else V3(0, 0, math.sign(dir.Z))
		local half = if dir.X ~= 0 then l.size.X / 2 else l.size.Y / 2
		local at = V3(c.X, l.floorY, c.Z) + dir * (half - 3)
		local high = math.clamp((l.height or l.H or 50) * 0.94, 30, 64)
		return CFrame.lookAt(at, at - dir), high * 0.62, high
	end
	-- what the screen says to do while it is there
	function W.goal(inst: any): string
		local at = inst.beneath and inst.beneath.at
		return if at == "stands" then B.Words.GOAL[3] elseif at == "comes" then B.Words.GOAL[2] else B.Words.GOAL[1]
	end
	local function gone(inst: any, words: string?)
		local b = inst.beneath
		inst.beneath = nil
		if b.part then
			b.part:Destroy()
		end
		B.cue(inst, "still")
		inst.closeAt = os.clock() + X.EXIT_AFTER
		pcall(D.exitGate, inst)
		D.tell(inst)
		if words then
			line(inst, words, "info")
		end
	end

	-- ── down ──
	local function down(player: Player): string?
		local session, life = S.sessions[player], X.lifeOf(player)
		if not session or not life or not life.alive then
			return "Start a life first."
		end
		local next = S.HunterLive.gates and S.HunterLive.gates.next
		if D.of(player) then
			if next and D.of(player).done then
				next.out(player)
			else
				D.abandon(D.of(player))
			end
		end
		if life.battle then
			return "Finish your fight first."
		end
		local b, why = Battle.begin(sim, life, B.Gate.BOSS, { title = B.Gate.gates[B.Gate.ID].title, story = B.Gate.ID, stages = B.Gate.stages(), art = "gate" })
		if not b then
			return why or "It won't open."
		end
		-- (only whoever went down with them; and the fight's own list is opened, or nobody could follow: server/Battles)
		b.inviteOnly = true
		pcall(S.battleViewFor, player, life)
		local ok, went = pcall(S.HunterLive.enterDungeon, player, session)
		if not ok or not went then
			life.battle = nil
			return "It won't open." .. (if ok then "" else " " .. tostring(went))
		end
		pcall(function()
			S.pushTo(player, S.lifeResponse(session))
		end)
		return nil
	end
	local function follow(player: Player, host: Player)
		local session = S.sessions[player]
		local life = X.lifeOf(host)
		local next = S.HunterLive.gates and S.HunterLive.gates.next
		if not session or not life or not life.battle or not S.raidOffers or not S.handlers.battleJoin then
			return
		end
		if D.of(player) and next then
			next.out(player)
		end
		S.raidOffers[player] = { host = host.UserId, battle = life.battle, untilTime = os.clock() + 40 }
		local ok, res = pcall(S.handlers.battleJoin, player, session, { host = host.UserId, carried = true })
		local why = if not ok then "They have gone down without you." elseif type(res) == "table" and res.ok == false then res.error else nil
		if why and S.pushTo then
			S.pushTo(player, { toast = why })
		end
	end
	function W.enter(player: Player, mates: { Player }?): string?
		B.tell(player, "down")
		for _, other in mates or {} do
			B.tell(other, "down")
		end
		local err = down(player)
		if err then
			B.tell(player, "up")
			for _, other in mates or {} do
				B.tell(other, "up")
			end
			return err
		end
		for _, other in mates or {} do
			pcall(follow, other, player)
		end
		return nil
	end
	local function go(inst: any)
		local b = inst.beneath
		local lead, mates = nil, {}
		for _, player in b.order do
			if player.Parent and D.of(player) == inst then
				if not lead then
					lead = player
				else
					table.insert(mates, player)
				end
			end
		end
		if not lead then
			b.goAt, b.order, b.yes = nil, {}, {}
			return
		end
		b.going = true
		-- (whoever stays behind has their way out again)
		local err = W.enter(lead, mates)
		if err then
			warn("[Beneath] " .. err)
		end
		if inst.beneath and not inst.closed then
			gone(inst, if err then B.Words.BACK else nil)
		end
	end

	local function press(inst: any, player: Player)
		local b = inst.beneath
		if not b or b.at ~= "stands" or b.going or D.of(player) ~= inst or b.yes[player] then
			return
		end
		b.yes[player] = true
		b.order = b.order or {}
		table.insert(b.order, player)
		local left = 0
		for _, other in X.standing(inst) do
			left += if b.yes[other] then 0 else 1
		end
		if left == 0 then
			go(inst)
		elseif not b.goAt then
			b.goAt = os.clock() + T.join
			line(inst, string.format("%s is going down. %d seconds to go with them: press at the gate.", X.nameOf(player), T.join), "party")
		end
	end
	W.press = press

	function W.step(inst: any, now: number)
		local b = inst.beneath
		if not b or b.going then
			return
		end
		if b.at == "quiet" and now >= b.untilT then
			b.at, b.untilT = "comes", now + T.scene
			local cf, wide, high = spot(inst)
			b.cf = cf
			line(inst, B.Words.NO_EXIT, "danger")
			D.tell(inst)
			B.cue(inst, "gate", { at = { cf:GetComponents() }, wide = wide, high = high, secs = T.scene })
			for _, player in X.standing(inst) do
				local w = L.walking[player]
				if w then
					w.invulnUntil = math.max(w.invulnUntil or 0, now + T.scene)
				end
			end
		elseif b.at == "comes" and now >= b.untilT then
			b.at, b.untilT = "stands", now + FIND.back
			local p = Instance.new("Part")
			p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency = "BeneathWay", true, false, false, false, 1
			p.Size, p.CFrame = V3(8, 8, 4), b.cf * CFrame.new(0, 4, -9)
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name, prompt.ActionText, prompt.ObjectText = "GoDown", "Go down", "???"
			prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 1.2, 20, false
			prompt.Parent = p
			prompt.Triggered:Connect(function(player: Player)
				press(inst, player)
			end)
			p.Parent = inst.layout.model or workspace
			b.part = p
			D.tell(inst)
		elseif b.at == "stands" then
			if b.goAt and now >= b.goAt then
				go(inst)
			elseif now >= b.untilT and not b.goAt then
				gone(inst, B.Words.BACK)
			end
		end
	end
	return W
end

return Way
