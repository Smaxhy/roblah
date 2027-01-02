--[[
	THE CLASS UPGRADES in the live game (server side of Hunter/Ladder and Hunter/Subclasses).

	A Hunter's class upgrade is kept on the account's long-game record (profile.Data.hlProg.up,
	{ [class] = 1..3 }, beside the constellation it belongs to). What counts is capped by the
	life's rank (Ladder.allowed: S-rank or re-awakened 3, A 2, B 1, below that none, with the
	reason said), so a weaker life on the same account uses less of it.

	What it does here:
	  - the trait set says "@sub_<subclass>" and "@up1".."@up3" (Abilities.usable: the subclass's
	    moves, the upgrades' moves, the Monarch's)
	  - every move cast goes through Ladder.transform: the upgrade's name ("Ascended ...",
	    "Sovereign ...", "<Monarch>'s ..."), much more damage and reach; a move at mastery X is
	    UNBOUND, bigger again (beyond its awakened form)
	  - the body: Health, the mana pool, weapon blows and pace (Ladder.body)
	  - movement: flight over the city (Hunter Level 250, or the SS+ upgrade; never in a Gate),
	    a summoner's mount (a move with `mount`), and dodges, dashes and blinks that go further
	    (character attributes CanFly, FlySpeed, DashMul, Mounted, read by client/Movement)
	  - the trial: once the constellation is charted (every star that counts for the subclass
	    and the tier), the subclass chosen and the Hunter Level reached, the life is marked
	    ready (flag up_ready_<tier>) and the UPGRADE prompt shows; hwUpTrial brings up the trial's
	    card (Games/BitLeveling/Events/Trials), whose sealed Gate is walked for real; clearing
	    it (gateEnd, or the card's own win flag up_won_<tier>) upgrades the class

	  - the UPGRADED FORM (an upgraded Hunter's awakened mode, Hunter/Forms): Z, for a while every
	    blow and move hits harder (U.formOf; the character's UpForm attribute while it lasts)

	Handlers: hwLadder -> { ok, ladder = view }, hwUpTrial -> { ok, toast } (the card comes with
	the life), hwForm -> { ok, toast, time }. The client is told { ladder = view } whenever its
	ready state turns.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Upgrades = {}

function Upgrades.install(L: any): any
	local S, sim = L.S, L.sim
	local lifeOf, rankOf, classOf = L.lifeOf, L.rankOf, L.classOf
	local Prog = L.Prog
	local event = L.event
	local hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Ladder = require(hunter:WaitForChild("Ladder")) :: any
	local Rides = require(hunter:WaitForChild("Rides")) :: any
	local Sub = require(hunter:WaitForChild("Subclasses")) :: any
	local Progression = L.Progression or require(hunter:WaitForChild("Progression")) :: any
	local U: any = {}
	local Trial = require(script.Parent:WaitForChild("ClassTrial")) :: any
	local Reign = require(hunter:WaitForChild("Reign")) :: any
	local CrownCity = require(hunter.Parent:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("CrownCity")) :: any
	local after: any = nil -- (after the crown: server/HunterLive/AfterCrown, at the end)

	local function recordOf(session: any): any
		if Prog and Prog.stateOf then
			return Prog.stateOf(session)
		end
		local data = session and session.profile and session.profile.Data
		return data and data.hlProg
	end
	local function playerOf(session: any): any
		for p, s in S.sessions do
			if s == session then
				return p
			end
		end
		return nil
	end
	local function classKeyOf(session: any): string?
		local life = lifeOf(session)
		if not life or rankOf(session) <= 0 then
			return nil
		end
		local key = Progression.classKey(classOf(life))
		return if key and key ~= "none" and Progression.trees[key] then key else nil
	end
	local function flagsOf(life: any): any
		return (life and type(life.flags) == "table" and life.flags) or {}
	end
	-- the upgrade the rank lets count (Progress.bonusesOf asks it too)
	function U.cap(session: any): number
		local life = lifeOf(session)
		local n = Ladder.allowed(rankOf(session), flagsOf(life))
		return n
	end
	function U.tierOf(session: any): number
		local st = recordOf(session)
		local key = classKeyOf(session)
		if not st or not key then
			return 0
		end
		return Ladder.effective(Ladder.stored(st, key), rankOf(session), flagsOf(lifeOf(session)))
	end
	function U.subOf(session: any): string?
		local st = recordOf(session)
		local key = classKeyOf(session)
		if not st or not key then
			return nil
		end
		return Ladder.subclassOf(st, key, Progression, Sub)
	end
	U.crowns=require(script.Parent.CrownPaths)(L,U,Sub,L.Abilities)
    local function monarchWord(session: any): string?
		local s = Sub.byId[U.crowns.path(session) or U.subOf(session) or ""]
		return s and s.monarch and (s.monarch.short .. "'s") or nil
	end
	-- (the bar while the form is on: another ultimate on G. Hunter/Forms)
	local barOf = U.crowns.bar
	U.crowns.ownBar = barOf -- (the one a pick is written to: never the form's own copy)
	function U.crowns.bar(session: any, life: any): any
		local own = barOf(session, life)
		local on = U.forms and U.forms.of(session)
		if on and next(on.moves) then
			own = table.clone(own or session.profile.Data.hlBar or {})
			for slot, id in on.moves do
				own[slot] = id
			end
		end
		return own
	end
	local function levelOf(session: any): number
		local st = recordOf(session)
		return if st then (Progression.levelOf(st.xp or 0)) else 1
	end

	-- the trait set: the subclass and the upgrades held
	function U.traits(set: any, session: any, _life: any)
		local sub = U.subOf(session)
		if sub then
			set["@sub_" .. sub] = true
		end
		local t = U.tierOf(session)
		local path=U.crowns.path(session)
        if path then set["@selectedCrown"]=true set["@crown_"..path]=true end
        for k = 1, t do
			set["@up" .. k] = true
		end
		-- (and what only the form has, while it is on)
		local on = U.forms and U.forms.of(session)
		if on then
			for _, id in on.moves do
				set["@" .. id] = true
			end
		end
		return set
	end
	-- the form they're in (server/HunterLive/Forms): what every blow is worth, on MOMENT
	local function forms(): any
		return U.forms
	end
	function U.formOf(session: any): number?
		local F = forms()
		local on = F and F.of(session)
		return on and F.power(on) or nil
	end
	-- S-rank: they have a form (a smaller one until their first class upgrade)
	function U.awake(session: any): boolean
		return classKeyOf(session) ~= nil and rankOf(session) >= 6
	end
	U.classKeyOf = classKeyOf
	function U.look(sub: string): any
		return Sub.byId[sub]
	end
	function U.refresh(player: Player, session: any)
		if L.refresh then
			L.refresh(player, session)
		end
	end
	-- a move as this Hunter casts it (after the stars and mastery: Progress.moveFor)
	function U.move(session: any, ab: any): any
		local t = U.tierOf(session)
		local st = recordOf(session)
		local mastery = if st and st.mastery then Progression.masteryRank(st.mastery[ab.id]) else 0
		if t <= 0 and mastery < Ladder.UNBOUND.rank then
			return ab
		end
		local v = Ladder.transform(ab, t, mastery, monarchWord(session))
		if ab.inForm then
			v.name = ab.name -- (Hunter/Forms: it is nobody's upgraded move, it has its own name)
		end
		return v
	end
	-- the name a slot shows (the bar's attributes, the HUD)
	function U.nameOf(session: any, ab: any): string
		if ab.inForm then
			return ab.name
		end
		local t = U.tierOf(session)
		local st = recordOf(session)
		local mastery = if st and st.mastery then Progression.masteryRank(st.mastery[ab.id]) else 0
		return Ladder.nameAt(ab.name, t, mastery >= Ladder.UNBOUND.rank, monarchWord(session))
	end
	function U.body(session: any): any
		return Ladder.body(U.tierOf(session))
	end
	-- the class upgrade as a share of damage (Hunter/Scaling's RISE group)
	function U.rise(session: any): number
		return U.body(session).attack - 1
	end

	-- ── movement (client/Movement reads the attributes) ──
	local mounted: { [Player]: number } = {}
	local lastSaid: { [Player]: string } = {}
	function U.inGate(player: Player): boolean
		local ch = player.Character
		return ch ~= nil and (ch:GetAttribute("InGate") == true or (L.inGate ~= nil and L.inGate(player) == true))
	end
	-- ── A CLASS'S OWN BEAST (Hunter/Rides.CLASS): called with the key a Mage flies with ──
	-- (which one each session rides, and the body it carries: a new body starts on foot)
	local rides: any = setmetatable({}, { __mode = "k" })
	U.onBeast = nil :: any -- (player, session): their pace and their jump, set again by whoever owns them (HunterLive)
	function U.beastOf(session: any): (any, string?)
		local key = classKeyOf(session)
		local life = lifeOf(session)
		return Rides.beastOf(key, levelOf(session), U.tierOf(session), life and life.flags)
	end
	-- what this session is riding now, or nil
	function U.beast(session: any): any
		local r = rides[session]
		return if r and session.player and r.ch == session.player.Character then r.beast else nil
	end
	-- no room for one here (a Gate, a home, a shop, the arena)
	function U.noBeast(player: Player): string?
		local ch = player.Character
		if U.inGate(player) then
			return "No room for it in a Gate."
		elseif ch and ch:GetAttribute("Arena") then
			return "Not in the arena."
		elseif ch and (ch:GetAttribute("AtHome") or player:GetAttribute("PlaceInside") ~= nil) then
			return "Not indoors. Call it out in the street."
		end
		return nil
	end
	local function getOn(player: Player, session: any, beast: any?)
		local ch = player.Character
		rides[session] = if beast and ch then { ch = ch, beast = beast } else nil
		if ch then
			ch:SetAttribute("Mounted", if beast then beast.id else nil)
		end
		if U.onBeast then
			U.onBeast(player, session)
		end
	end
	function U.getOff(player: Player, session: any): boolean
		if not U.beast(session) then
			rides[session] = nil
			return false
		end
		getOn(player, session, nil)
		return true
	end
	U.classKey, U.FLY_CLASS, U.levelOf = classKeyOf, Ladder.FLY_CLASS, levelOf
	function U.callBeast(player: Player, session: any): any
		if U.getOff(player, session) then
			return { ok = true, riding = false }
		end
		local b, why = U.beastOf(session)
		if not b then
			local _, flyWhy = Ladder.canFly(levelOf(session), U.tierOf(session), classKeyOf(session))
			-- (shop: the window with all of them opens on it, client/UI/StableUI)
			return { ok = false, shop = why ~= nil, error = why or (if classKeyOf(session) then flyWhy else "Awaken first: your class brings its own beast.") }
		end
		local no = U.noBeast(player)
		if no then
			return { ok = false, error = no }
		end
		getOn(player, session, b)
		local first = lifeOf(session)
		local told = first and first.flags and first.flags.metBeast == b.id
		if first and first.flags then
			first.flags.metBeast = b.id
		end
		-- (its name and what it can do the first time only: it is called all day)
		return { ok = true, riding = true, name = b.name, toast = if told then nil else string.format("Your %s came. It's fast, and it leaps%s.", b.name, if b.great then ": roofs are in reach" else "") }
	end
	function U.move_attrs(player: Player, session: any)
		local ch = player.Character
		if not ch or not ch:GetAttribute("HunterLive") then
			return
		end
		local t = U.tierOf(session)
		local fly = Ladder.canFly(levelOf(session), t, classKeyOf(session))
		local form = U.forms and U.forms.of(session)
		if form and form.lit then
			fly = true -- (six wings: whoever wears them flies. server/HunterLive/Arch)
		end
		local gate = U.inGate(player)
		ch:SetAttribute("CanFly", fly and not gate)
		do
			local own = U.beastOf(session)
			local key = classKeyOf(session)
			ch:SetAttribute("OwnBeast", if own then own.id elseif key and Rides.CLASS[key] then "none" else nil) -- (what V calls: client/Movement; "none": it opens the stable)
			local now = U.beast(session)
			if now and (not own or U.noBeast(player) ~= nil) then
				U.getOff(player, session)
			elseif now and own and (now.id ~= own.id or math.abs(now.speed - own.speed) > 0.01 or ch:GetAttribute("Mounted") == nil) then
				getOn(player, session, own) -- (grown, or the great one came while riding)
			end
		end
		ch:SetAttribute("FlySpeed", Ladder.FLY_SPEED[t + 1])
		ch:SetAttribute("DashMul", Ladder.DASH[t + 1])
		ch:SetAttribute("UpTier", t)
		local sub = U.subOf(session)
		ch:SetAttribute("Subclass", sub)
        sub=U.crowns.path(session) or sub
        ch:SetAttribute("CrownPath",if t==3 then sub else nil)
		local life = lifeOf(session)
		player:SetAttribute("KeepsCount", if life and life.flags and life.flags.te_sit then true else nil) -- (client/CountSight)
		if U.measure then
			U.measure.call.tell(player, life) -- (Measure/KingCall)
		end
		ch:SetAttribute("ClassTitle", if sub then Ladder.classTitle(Sub, classOf(life), sub, t) else nil)
		if gate and ch:GetAttribute("Mounted") then
			ch:SetAttribute("Mounted", nil)
		end
	end
	-- a summoner's mount: ridden for the move's duration (faster: Ladder.MOUNT_SPEED; not in a Gate)
	function U.mount(player: Player, session: any, ab: any): number?
		if not ab.mount or U.inGate(player) then
			return nil
		end
		local ch = player.Character
		if not ch then
			return nil
		end
		local t = U.tierOf(session)
		local untilT = os.clock() + (ab.duration or 60)
		mounted[player] = untilT
		ch:SetAttribute("Mounted", tostring(ab.mount))
		task.delay((ab.duration or 60) + 0.05, function()
			if mounted[player] == untilT then
				mounted[player] = nil
				local ch2 = player.Character
				if ch2 then
					local own = U.beast(session)
					ch2:SetAttribute("Mounted", own and own.id)
				end
			end
		end)
		return Ladder.MOUNT_SPEED[t + 1]
	end

	-- ── the ladder as the client sees it ──
	function U.view(session: any): any
		local st = recordOf(session)
		local life = lifeOf(session)
		local key = classKeyOf(session)
		local hard = life and sim:difficultyDef(life)
		local cap, why = Ladder.canTake(rankOf(session), flagsOf(life), hard and hard.upgrades)
		local out: any = { tier = 0, cap = cap, capWhy = why, class = key, max = Ladder.MAX }
		-- (a Monarch needs Hard or Extreme: said on the page whatever the rank is)
		out.crownOpen = life ~= nil and not (hard and hard.upgrades and hard.upgrades < Ladder.MAX)
		out.difficulty = hard and hard.name or nil
		if not st or not key then
			out.why = "Awaken and get a class first."
			return out
		end
		local p = Ladder.progress(st, key, Progression, Sub)
		out.stored = Ladder.stored(st, key)
		out.tier = U.tierOf(session)
		out.sub = p.sub
		out.missing, out.total = p.missing, p.total
		out.next = if out.stored < Ladder.MAX then out.stored + 1 else nil
		out.nextMark = out.next and Ladder.TIERS[out.next].mark or nil
		out.needLevel = out.next and Ladder.LEVEL[out.next] or nil
		out.level = levelOf(session)
		out.title = Ladder.classTitle(Sub, classOf(life), p.sub, out.tier)
		out.licensed = flagsOf(life).licensed == true
		local s = Sub.byId[p.sub or ""]
		if s then
			out.subName = s.name
			out.monarch = { title = s.monarch.title, blurb = s.monarch.blurb }
			out.titles = { s.t1, s.t2, s.monarch.title }
		end
		local subs = {}
		for _, x in Sub.byClass[key] or {} do
			table.insert(subs, { id = x.id, name = x.name, node = x.node, blurb = x.blurb, element = x.element })
		end
		out.subs = subs
        U.crowns.view(out,session)
		local fly, flyWhy = Ladder.canFly(out.level, out.tier, key)
		out.canFly, out.flyWhy = fly, flyWhy
		if Rides.CLASS[key] then
			local b, bWhy = Rides.beastOf(key, out.level, out.tier)
			out.beast = { name = b and b.name, great = b and b.great, why = bWhy, first = Rides.CLASS[key][1].name, greatName = Rides.CLASS[key][2].name, level = Rides.GREAT }
		end
		-- (the prompt) ready, and the rank allows the next step
		if out.next and out.next > cap then
			out.ready = false
			out.why = why or string.format("Your rank allows %d class upgrade%s.", cap, if cap == 1 then "" else "s")
		else
			out.ready = p.ready
			out.why = p.why
		end
		-- (three tries a year, said before you go in)
		out.tries = if life then Trial.left(flagsOf(life), life.age) else 0
		out.triesMax = Trial.TRIES
		if out.ready and out.tries <= 0 then
			out.ready = false
			out.why = "You've used this year's three tries. The sealed Gate opens again next year."
		end
		-- (what the step gives, in words: Hunter/Reign)
		out.gives = Reign.step(p.sub, out.next or Ladder.MAX)
		local fresh = out.next and U.newMove(p.sub, out.next)
		if out.gives and fresh then
			out.gives = string.format("New move on %s: <b>%s</b>. %s", fresh.slot, fresh.name, out.gives)
		end
		local rule = Reign.byId[p.sub or ""]
		out.after = if after and out.tier >= 3 then after.view(playerOf(session)) else nil
		out.measure = if U.measure then U.measure.view(session) else nil
		local PW = S.HunterLive and S.HunterLive.power
		local forms = PW and PW.reigns and PW.reigns.forms
		out.arch = if forms and forms.arch then forms.arch.view(session) else nil
		local street = if out.tier >= 3 then CrownCity.byId[U.crownId(session) or ""] else nil
		out.street = street and ("In the city: " .. CrownCity.PERKS[street.perk].line .. " Once a year, in your life: " .. street.act.name .. ".") or nil
		out.reign = rule and { name = rule.name, now = if out.tier > 0 then rule.steps[out.tier] else nil, cost = rule.cost } or nil
		return out
	end
	-- (which of the eighteen: "winter", "sky"...)
	function U.crownId(session: any): string?
		local s = Sub.byId[U.crowns.path(session) or U.subOf(session) or ""]
		return s and s.monarch and s.monarch.id
	end
	local function tell(player: Player, session: any, extra: any?)
		local msg: any = { ladder = U.view(session) }
		for k, v in extra or {} do
			msg[k] = v
		end
		pcall(function()
			event:FireClient(player, msg)
		end)
	end

	-- the life's flags for the trial's card and the DO tab's row (up_ready_<tier>), the win
	-- flags of a trial fought on the card (up_won_<tier>), and the character's attributes
	function U.sync(player: Player, session: any)
		local life = lifeOf(session)
		local st = recordOf(session)
		local key = classKeyOf(session)
		if not life or not st or not key then
			return
		end
		local f = life.flags
		if type(f) ~= "table" then
			return
		end
		st.up = type(st.up) == "table" and st.up or {}
		local changedAny = false
		for k = 1, Ladder.MAX do
			if f["up_won_" .. k] then
				f["up_won_" .. k] = nil
				if (st.up[key] or 0) < k then
					st.up[key] = k
					changedAny = true
				end
			end
			if f["up_tried_" .. k] then
				-- (a try used: counted by the year)
				f["up_tried_" .. k] = nil
				f.up_tries = (if f.up_try_age == life.age then tonumber(f.up_tries) or 0 else 0) + 1
				f.up_try_age = life.age
			end
		end
		if f.up_try_age ~= nil and f.up_try_age ~= life.age then
			f.up_try_age, f.up_tries = nil, nil
		end
		local v = U.view(session)
		for k = 1, Ladder.MAX do
			f["up_ready_" .. k] = (v.ready and v.next == k) or nil
		end
		if changedAny and Prog and Prog.after then
			Prog.after(player, session)
		end
		if after then
			after.sync(life, U.tierOf(session), U.crownId(session))
			-- (what they are called since, on the title screen's card: Sim:appearance)
			life.upName = if v.tier > 0 then v.title else nil
		end
		U.move_attrs(player, session)
		-- (the UPGRADE prompt: the client hears when the ladder's ready state turns)
		local said = (if v.ready then "ready" else "no") .. ":" .. tostring(v.next) .. ":" .. tostring(v.tier)
		if lastSaid[player] ~= said then
			lastSaid[player] = said
			tell(player, session)
		end
	end

	-- the move a step puts in your hand (Hunter/Abilities_Monarchs: early)
	function U.newMove(sub: string?, tier: number): any
		for _, ab in (L.Abilities or require(hunter:WaitForChild("Abilities")) :: any).list do
			if ab.subclass == sub and ab.early == tier then
				return ab
			end
		end
		return nil
	end

	-- a class upgraded: the record, the body, the moves, said and shown
	local function upgrade(player: Player, session: any, tier: number, crowning: any?)
		local st = recordOf(session)
		local key = classKeyOf(session)
		if not st or not key then
			return
		end
		st.up = type(st.up) == "table" and st.up or {}
		if (st.up[key] or 0) >= tier then
			return
		end
		st.up[key] = math.clamp(tier, 1, Ladder.MAX)
		local life = lifeOf(session)
		if life and type(life.flags) == "table" then
			life.flags["up_ready_" .. tier] = nil
			life.flags["upgraded_" .. tier] = true
		end
		-- (a Monarch walks out with their own kit in hand)
		local mine = U.subOf(session)
		if tier >= Ladder.MAX and mine and life and type(life.flags) == "table" and Reign.byId[mine] and U.cap(session) >= Ladder.MAX then
			life.flags.crownPath = mine
			if L.refresh then
				pcall(L.refresh, player, session)
			end
		end
		-- (the step's new move goes straight onto its key: the free fight is where you try it)
		local fresh = if tier < Ladder.MAX and mine then U.newMove(mine, tier) else nil
		if fresh and session.profile and type(session.profile.Data) == "table" then
			local bar = if type(session.profile.Data.hlBar) == "table" then session.profile.Data.hlBar else {}
			bar[fresh.slot] = fresh.id
			session.profile.Data.hlBar = bar
			if L.refresh then
				pcall(L.refresh, player, session)
			end
		end
		if Prog and Prog.after then
			Prog.after(player, session)
		end
		U.sync(player, session)
		local v = U.view(session)
		local mark = Ladder.TIERS[tier].mark
		local title = v.title or mark
		tell(player, session, { toast = string.format("CLASS UPGRADE: %s. You are now %s. %s", mark, title, Reign.step(mine, tier) or "Every move you know has grown."), upgraded = { tier = tier, mark = mark, title = title } })
		if crowning then
			-- (the scene: client/Cinematics "crowning". Sent once; nothing waits for it)
			local ch = player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			local s = Sub.byId[mine or ""]
			if root then
				local at, look = root.Position, root.CFrame.LookVector
				local core = s and s.color and s.color.core or { 255, 214, 120 }
				event:FireClient(player, { fx = "cine", kind = "crowning", tier = tier, class = key, subclass = mine, title = title, sub = crowning.line, element = s and s.element or nil, color = { core[1], core[2], core[3] }, at = { at.X, at.Y, at.Z }, face = { at.X + look.X, at.Y, at.Z + look.Z }, seconds = crowning.seconds })
			end
		elseif L.fx then
			local ch = player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local s = Sub.byId[v.sub or ""]
				pcall(L.fx, "classUp", { player = player.UserId, at = { root.Position.X, root.Position.Y, root.Position.Z }, tier = tier, element = s and s.element or nil, sub = v.sub })
			end
		end
		-- (the city hears of a Monarch)
		if tier >= Ladder.MAX and S.City and S.City.news then
			pcall(S.City.news, string.format("The Association confirms a new Monarch: %s, %s.", player.DisplayName, title), "news", true)
		end
	end
	U.upgrade = upgrade

	-- a sealed Gate ended (Dungeon's onFinish)
	function U.gateEnd(inst: any, outcome: string)
		if after then
			after.gateEnd(inst, outcome)
		end
		if U.measure then
			U.measure.gateEnd(inst, outcome)
		end
		if U.beneath then
			U.beneath.gateEnd(inst, outcome)
		end
		local story = type(inst.story) == "string" and inst.story or nil
		local tier = story and tonumber(string.match(story, "^trial_(%d)$"))
		if not tier then
			return
		end
		for player, st0 in inst.players or {} do
			local session = S.sessions[player]
			if session and outcome == "won" and st0 ~= "fled" then
				-- (only the Hunter whose trial it is, or anyone in the party ready for the same step)
				local v = U.view(session)
				if v.next == tier and tier <= v.cap then
					local def = inst.storyDef
					upgrade(player, session, tier, if def then { line = def.crown, seconds = Trial.CROWN[tier] } else nil)
				end
			end
		end
	end

	-- (said on the trial's card itself: how many tries are left, and what a fall costs)
	sim.cardNote = function(life: any, card: any): string
		if type(card) ~= "table" or type(card.id) ~= "string" or not string.match(card.id, "^bl_trial_%d$") then
			return ""
		end
		return string.format("\n\nTries left this year: %d of %d. Fall, or walk out, and one is gone. The halls you take stay taken.", Trial.left(flagsOf(life), life.age), Trial.TRIES)
	end

	-- ── what the client asks ──
	local handlers = S.handlers
	do
		local ok, a = pcall(function()
			return require(script.Parent:WaitForChild("AfterCrown")).install({ S = S, sim = sim, event = event, lifeOf = lifeOf, tierOf = U.tierOf })
		end)
		if ok then
			after = a
			U.after = a
		else
			warn("[Upgrades] after the crown: " .. tostring(a))
		end
		-- (the Monarchs against the Measure: its way in and what it leaves, Games/BitLeveling/MeasureArc)
		local okM, m = pcall(function()
			return require(script.Parent:WaitForChild("Measure"):WaitForChild("Prize")).install({ S = S, sim = sim, event = event, lifeOf = lifeOf, rankOf = rankOf, classOf = classOf })
		end)
		if okM then
			U.measure = m
		else
			warn("[Upgrades] the Measure: " .. tostring(m))
		end
		-- (and THE SYSTEM, under all of it: what it leaves, and the one roll in ten thousand)
		local okB, b = pcall(function()
			return require(script.Parent:WaitForChild("Beneath"):WaitForChild("Prize")).install({ S = S, sim = sim, event = event, lifeOf = lifeOf, classOf = classOf, stars = okM and m.stars or nil })
		end)
		if okB then
			U.beneath = b
		else
			warn("[Upgrades] the dungeon beneath: " .. tostring(b))
		end
	end
	function handlers.hwLadder(player, session)
		U.sync(player, session)
		return { ok = true, ladder = U.view(session) }
	end
	function handlers.hwUpTrial(player, session)
		U.sync(player, session)
		local v = U.view(session)
		if not v.ready or not v.next then
			return { ok = false, error = v.why or "You're not ready for a trial yet.", ladder = v }
		end
		local life = lifeOf(session)
		if not life then
			return { ok = false, error = "No life to send." }
		end
		local report, err = sim:forceEvent(life, "bl_trial_" .. v.next)
		if not report then
			return { ok = false, error = err or "The Trial Hall is closed right now.", ladder = v }
		end
		if S.pushTo and S.lifeResponse then
			pcall(function()
				S.pushTo(player, S.lifeResponse(session, report))
			end)
		end
		return { ok = true, ladder = v, toast = string.format("The %s trial's card is waiting in your life.", v.nextMark or "next") }
	end

	-- Z (client/Movement): server/HunterLive/Forms
	function handlers.hwForm(player, session)
		local F = forms()
		if not F then
			return { ok = false, error = "Use it in the city or a Gate." }
		end
		return F.press(player, session)
	end
	-- a Gravecaller's dead (server/HunterLive/Risen): raise what fell here, and who comes along
	function handlers.hwRaise(player)
		local Rn = U.risen and U.risen()
		if not Rn then
			return { ok = false }
		end
		local n = Rn.raise(player)
		return { ok = n > 0, n = n }
	end
	function handlers.hwRisen(player, _session, payload)
		local Rn = U.risen and U.risen()
		if not Rn or type(payload) ~= "table" then
			return { ok = false, error = "Use it in the city or a Gate." }
		end
		if payload.op == nil then
			local v = Rn.view(player)
			return { ok = v ~= nil, graves = v, error = if v then nil else "Only a Gravecaller can do that." }
		end
		if payload.op == "toggle" then
			return Rn.toggle(player)
		end
		return Rn.choose(player, payload.op, payload.id, payload.out)
	end

	-- the constellation's own handlers (server/HunterLive/Progress), with the ladder after each:
	-- a subclass is chosen only after the Hunter licence; a change can make the trial ready
	for _, name in { "hwProg", "hwProgChart", "hwProgAscend", "hwProgRelease" } do
		local old = handlers[name]
		if type(old) == "function" then
			handlers[name] = function(player: Player, session: any, payload: any)
				if name == "hwProgChart" and type(payload) == "table" and type(payload.star) == "string" then
					local node = Progression.nodes[payload.star]
					local life = lifeOf(session)
					if node and node.subclass and not flagsOf(life).licensed then
						return { ok = false, error = "A subclass is chosen after your Hunter license." }
					end
				end
				local res = old(player, session, payload)
				pcall(U.sync, player, session)
				if type(res) == "table" and res.ok then
					res.ladder = U.view(session)
				end
				return res
			end
		end
	end

	game:GetService("Players").PlayerRemoving:Connect(function(player)
		mounted[player] = nil
		lastSaid[player] = nil
	end)
	-- (every two seconds: a Gate walked into grounds the flyer, walking out lets them fly again,
	-- and a new character gets its attributes)
	pcall(function()
		local acc = 0
		game:GetService("RunService").Heartbeat:Connect(function(dt: number)
			acc += dt or 0
			if acc < 2 then
				return
			end
			acc = 0
			for player, session in S.sessions or {} do
				pcall(U.move_attrs, player, session)
			end
		end)
	end)
	U.wear = require(script.Parent:WaitForChild("CrownWear"))(L, U) -- (a Monarch's outfit, on and off)
	return U
end

return Upgrades
