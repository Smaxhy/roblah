--[[
	THE ESTATE (BitLeveling, server): the handlers behind three screens. The rules and numbers
	are in src/shared/Games/BitLeveling (Association, Crafting, Assets); this checks where the
	player is, runs the step on the life, logs it and shows the life and the screen again.
	In-game won only: nothing here touches the Robux store.

	THE ASSOCIATION (client/UI/AssociationUI)
		hqView  {}                         the screen
		hqDo    { op, ... }                op = "permit" { rank } | "renew" | "payFine" | "slips"
		                                   | "appraise" { grade, n } | "sell" { kind, grade, n }
		                                   | "buy" { kind, grade } | "handIn" { id }
	  Walking the city, the services need you at the Association's desk (server/HunterLive/
	  Association puts it at the HQ). On the life screen they are a visit to the branch office.

	CRAFTING (the Forge's CRAFT tab, client/UI/ForgeUI)
		crView {}   crCraft { id }   crRefine { kind, grade }   crUse { id }
	  A recipe says where it is made: at a forge (the city's, your home anvil, a workshop of
	  your own, a travelling smith's scroll) or at the Association's bench.

	MY PLACES (client/UI/PlacesUI): what you own (Assets) and what happens there (Property)
		asView {}   asBuy { id }   asSell { id }   asRelic { id }   asHeal {}
		plPlan { id, key }          the one decision a year for a place
		plAnswer { id, call, pick } a caller: standing in that place it starts the two bits of work,
		                            from anywhere else word is sent and half is paid
		(S.placeDone, the server's own: the work is done, the whole reward)
		plFix { id }                put trouble right: free by hand in that place, paid from anywhere
		plHire { id, kin? }         family to work there, or nobody of it
		plHome { id }  plSellHome {}  plRoom {}     a home, sold for half, and its three rooms
		plFinish {}  plLook { look }                 how it is done up; its colours (Hunter/HomeTouches)
		plDecor { id, spot, item }  what stands on a set spot
		plGo { id }                 in front of its door in the city
		plVisit { user }            into the place somebody of your party is in, or their home
	  (asGate and asGuards, which need the walked city, are in server/HunterLive/Association.)

	Hooks other server modules read:
		S.estateForge(player, life) -> boolean     a workshop of your own or a smith's scroll:
		                                           the Forge works here (server/HunterForge)
		S.estateFx(life)                           Assets.fx
]]

local Players = game:GetService("Players")
local HomeTouches: any = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("HomeTouches"))

local HunterEstate = {}

function HunterEstate.install(S: any)
	local Content = S.Content
	local Estate = Content and Content.estate
	if not Estate or not Content.hunterWorld then
		return
	end
	local sim = S.sim
	local Association, Crafting, Assets, Property = Estate.Association, Estate.Crafting, Estate.Assets, Estate.Property
	local HEAL = { 1, 1, 2, 4, 8, 20 } -- million won for a full heal, by rank

	local function lifeOf(session: any): any
		local life = session and session.profile and session.profile.Data.life
		return if life and life.alive then life else nil
	end
	S.estateFx = Assets.fx
	function S.estateForge(_player: any, life: any): boolean
		if type(life) ~= "table" then
			return false
		end
		local e = life.estate
		if type(e) == "table" and (tonumber(e.smithUntil) or 0) > os.time() then
			return true
		end
		return Assets.fx(life).forgeAnywhere > 0
	end
	local function isWalking(player: any): boolean
		return (S.isWalking and S.isWalking(player)) == true
	end
	local function rooms(): any
		return S.HunterLive and S.HunterLive.homes
	end
	-- (the other players of this one's party who are on this server)
	local function partyOf(player: any): { any }
		local crew = S.Crews and S.Crews.crewOf and S.Crews.crewOf(player.UserId)
		local out = {}
		for _, uid in (crew and crew.members) or {} do
			local p = uid ~= player.UserId and Players:GetPlayerByUserId(uid)
			if p and S.sessions[p] then
				table.insert(out, p)
			end
		end
		return out
	end
	-- (standing in that place of their own)
	local function standsIn(player: any, id: any): boolean
		local api = rooms()
		local at = api and api.at and api.at(player)
		return at ~= nil and at.mine and at.id == id
	end
	-- where this player can work: { forge, assoc }
	local function whereOf(player: any, life: any): any
		local at = { forge = false, assoc = false }
		if S.forgeAt then
			local ok, spot = pcall(S.forgeAt, player, life)
			at.forge = ok and spot ~= nil
		end
		if isWalking(player) then
			at.assoc = (S.assocDeskAt and S.assocDeskAt(player)) == true
		else
			at.assoc = true
		end
		-- (your own refinery or lab has what a bench has; your crystal firm has a counter)
		local api = rooms()
		if api and api.atUse then
			at.forge = at.forge or api.atUse(player, "craft")
			at.assoc = at.assoc or api.atUse(player, "exchange")
		end
		return at
	end
	local function ctxOf(player: any, life: any): any
		return { at = whereOf(player, life), fx = Assets.fx(life) }
	end
	-- the walked city's hands, for a scroll read out there
	local function liveOf(player: any, life: any): any?
		local HL = S.HunterLive
		if not HL or not isWalking(player) then
			return nil
		end
		local D = HL.dungeons
		local inst = D and D.of and D.of(player)
		local live: any = { inGate = inst ~= nil }
		function live.heal(share: number?)
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Health = if share then math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * share) else hum.MaxHealth
			end
		end
		function live.leave(): (boolean, string?)
			if not inst then
				return false, "You aren't in a Gate."
			end
			if inst.kind == "red" then
				return false, "A Red Gate has no way out until its boss falls. Not even a scroll opens one."
			end
			pcall(D.leave, player)
			if D.of(player) ~= nil then
				return false, "This Gate won't let you out yet."
			end
			return true, nil
		end
		function live.hidden(): boolean
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not (inst and root and HL.crystals and HL.crystals.drop) then
				return false
			end
			local at = root.Position
			local floorY = at.Y - 3
			local ok = pcall(HL.crystals.drop, at + Vector3.new(3, 0, 0), inst.rank, floorY, inst.id, false, true)
			for k = 1, 3 do
				pcall(HL.crystals.drop, at + Vector3.new(-2, 0, k * 2 - 4), inst.rank, floorY, inst.id, true, false)
			end
			return ok
		end
		function live.halls(): string
			local n = inst and type(inst.rooms) == "table" and #inst.rooms or 0
			if n > 0 then
				return string.format("The map opens in your head: %d halls, and the boss in the last. Every check in this Gate goes a little better.", n)
			end
			return Crafting.SCROLLS.sc_map.line
		end
		return live
	end

	local function views(player: any, life: any, want: string): any
		local ctx = ctxOf(player, life)
		if want == "assoc" then
			local v = Association.view(sim, life, ctx.fx)
			v.at = ctx.at.assoc
			v.away = if v.at then nil else "Walk to the Association's desk at the HQ to use its services (follow the HQ marker on the city map)."
			return v
		elseif want == "craft" then
			local v = Crafting.view(sim, life, ctx)
			v.walking = isWalking(player)
			return v
		end
		local v = Assets.view(sim, life)
		v.walking = isWalking(player)
		v.heal = math.floor(HEAL[Association.prankOf(sim, life)] * (1 - ctx.fx.heal) + 0.5)
		v.my = Property.view(sim, life)
		local api = rooms()
		local here = api and api.at and api.at(player)
		v.inside = here and here.mine and here.id or nil
		-- (what can stand on a set spot: names for the trophies and the weapons)
		local names = {}
		for _, kind in v.my.trophies do
			table.insert(names, { id = "t_" .. kind, name = if api and api.monsterName then api.monsterName(kind) else (string.gsub(kind, "_", " ")) })
		end
		v.my.trophies = names
		v.my.party = {}
		for _, p in partyOf(player) do
			local at = api and api.at and api.at(p)
			local l = lifeOf(S.sessions[p])
			if l and isWalking(p) then
				table.insert(v.my.party, { user = p.UserId, name = p.DisplayName, at = if at and at.mine then Property.name(l, at.id) else Property.home(l).name })
			end
		end
		v.my.weapons = {}
		local seen = {}
		for _, g in { life.gear and life.gear.weapon, table.unpack(life.stash or {}) } do
			local def = type(g) == "string" and string.sub(g, 1, 2) == "w_" and not seen[g] and #v.my.weapons < 40 and Content.gear and Content.gear[g]
			if def then
				seen[g] = true
				table.insert(v.my.weapons, { id = g, name = def.name })
			end
		end
		return v
	end
	-- one step: check the life, run it, log it, show the life and the screen again
	local function act(player: any, session: any, want: string, run: (any, any) -> (string?, string?), quiet: boolean?): any
		local life = lifeOf(session)
		if not life then
			return { ok = false, error = "You need a living life for that." }
		end
		if life.run then
			return { ok = false, error = "Not now: finish what's in front of you first.", [want] = views(player, life, want) }
		end
		local before = life.money or 0
		local okRun, text, why = pcall(run, life, ctxOf(player, life))
		if not okRun then
			warn("[HunterEstate] " .. tostring(text))
			return { ok = false, error = "That didn't work. Try again.", [want] = views(player, life, want) }
		end
		if not text then
			return { ok = false, error = why or "That can't be done.", [want] = views(player, life, want) }
		end
		if not quiet then
			local report = sim.newReport()
			local d = (life.money or 0) - before
			sim:push(life, report, { kind = "log", text = text, deltas = if d ~= 0 then { money = d } else nil })
			pcall(function()
				S.pushTo(player, S.lifeResponse(session, report))
			end)
		end
		return { ok = true, toast = text, [want] = views(player, life, want) }
	end
	local function open(want: string)
		return function(player: any, session: any)
			local life = lifeOf(session)
			if not life then
				return { ok = false, error = "You need a living life for that." }
			end
			return { ok = true, [want] = views(player, life, want) }
		end
	end

	local handlers = S.handlers
	-- ── the Association ──
	handlers.hqView = open("assoc")
	function handlers.hqDo(player: any, session: any, payload: any)
		local p = if type(payload) == "table" then payload else {}
		local op = p.op
		return act(player, session, "assoc", function(life, ctx)
			if not life.flags.licensed then
				return nil, "Press GET MY LICENSE first. It's free, and there's no exam."
			end
			if not ctx.at.assoc then
				return nil, "Walk to the Association's desk at the HQ first."
			end
			local branch = Association.branchOf(sim, life)
			if op == "permit" then
				local text, why = Association.permit(sim, life, p.rank, branch)
				if text and S.assocAssign then
					-- (walking the city: the assigned Gate really opens, near you)
					local okA, where = pcall(S.assocAssign, player, life, Association.state(life).permit.rank)
					if okA and type(where) == "string" then
						text ..= " It is open at " .. where .. "."
					end
				end
				return text, why
			elseif op == "renew" then
				return Association.renew(sim, life, branch)
			elseif op == "payFine" then
				return Association.payFine(life)
			elseif op == "slips" then
				return Association.slips(life)
			elseif op == "appraise" then
				return Association.appraise(life, p.grade, p.n)
			elseif op == "sell" then
				local why0 = Association.blocked(life)
				if why0 then
					return nil, why0
				end
				local n = math.clamp(math.floor(tonumber(p.n) or 1), 1, 999)
				local g = math.clamp(math.floor(tonumber(p.grade) or 1), 1, 6)
				local pay, why = Crafting.sell(life, tostring(p.kind), g, n, life.year, branch.exchange + ctx.fx.exchange)
				if not pay then
					return nil, why
				end
				return string.format("The exchange bought %d %s-grade %s crystal%s for %s.", n, Crafting.LETTERS[g], Crafting.KIND[p.kind].name, if n == 1 then "" else "s", Assets.cash(pay)), nil
			elseif op == "buy" then
				local g = math.clamp(math.floor(tonumber(p.grade) or 1), 1, 6)
				if g > Association.prankOf(sim, life) then
					return nil, "The exchange only sells you crystals up to your own rank."
				end
				local cost, why = Crafting.buy(life, tostring(p.kind), g, life.year)
				if not cost then
					return nil, why
				end
				return string.format("You bought 1 %s-grade %s crystal for %s.", Crafting.LETTERS[g], Crafting.KIND[p.kind].name, Assets.cash(cost)), nil
			elseif op == "handIn" then
				return Association.handIn(sim, life, p.id)
			end
			return nil, "The desk doesn't do that."
		end)
	end

	-- ── crafting ──
	handlers.crView = open("craft")
	-- (something to wear or to wield came of it: the pop-up shows it, with EQUIP on it. server/Opened)
	local function handed(player: any, session: any, title: string, run: () -> any): any
		local life = lifeOf(session)
		local had = life and S.opened and S.opened.have(life)
		local res = run()
		if had and type(res) == "table" and res.ok then
			for id, n in S.opened.have(life).items do
				if n > (had.items[id] or 0) then
					local def = Content.gear[id] or {}
					local rank = (def.weapon and def.weapon.grade) or (def.wearable and def.wearable.grade) or def.rank
					S.opened.tell(player, life, had, { title = title, what = "gift", rank = tonumber(rank) or 1 })
					break
				end
			end
		end
		return res
	end
	function handlers.crCraft(player: any, session: any, payload: any)
		local id = type(payload) == "table" and payload.id
		return handed(player, session, "YOU MADE IT", function()
			return act(player, session, "craft", function(life, ctx)
				return Crafting.craft(sim, life, id, ctx)
			end)
		end)
	end
	function handlers.crRefine(player: any, session: any, payload: any)
		local p = if type(payload) == "table" then payload else {}
		return act(player, session, "craft", function(life, ctx)
			if not (ctx.at.forge or ctx.at.assoc) then
				return nil, "Refine at a forge or at the Association's bench."
			end
			return Crafting.refine(life, tostring(p.kind), tonumber(p.grade) or 1, ctx.fx, tonumber(p.n))
		end)
	end
	function handlers.crUse(player: any, session: any, payload: any)
		local id = type(payload) == "table" and payload.id
		return act(player, session, "craft", function(life, ctx)
			if life.battle or life.duel then
				return nil, "Not in the middle of a fight on a card."
			end
			ctx.live = liveOf(player, life)
			return Crafting.useScroll(sim, life, id, ctx)
		end)
	end

	-- ── assets ──
	handlers.asView = open("assets")
	function handlers.asBuy(player: any, session: any, payload: any)
		local id = type(payload) == "table" and payload.id
		return act(player, session, "assets", function(life)
			return Assets.buy(life, id, sim)
		end)
	end
	function handlers.asSell(player: any, session: any, payload: any)
		local id = type(payload) == "table" and payload.id
		return act(player, session, "assets", function(life)
			return Assets.sell(life, id)
		end)
	end
	function handlers.asRelic(player: any, session: any, payload: any)
		local id = type(payload) == "table" and payload.id
		return act(player, session, "assets", function(life)
			return Assets.buyRelic(life, id, life.year)
		end)
	end
	function handlers.asLot(player: any, session: any)
		return handed(player, session, "THE LOT IS YOURS", function()
			return act(player, session, "assets", function(life)
				return Assets.buyGearLot(sim, life, life.year)
			end)
		end)
	end
	function handlers.asHeal(player: any, session: any)
		return act(player, session, "assets", function(life, ctx)
			if life.battle or life.duel then
				return nil, "Not in the middle of a fight."
			end
			if isWalking(player) and S.liveBusy then
				local why = S.liveBusy(player)
				if why and not string.find(why, "Gate", 1, true) then
					return nil, why
				end
			end
			local max = sim:maxHealthOf(life)
			if (life.stats[sim.vital] or 0) >= max then
				return nil, "You are at full Health."
			end
			local cost = math.floor(HEAL[Association.prankOf(sim, life)] * (1 - ctx.fx.heal) + 0.5)
			if (life.money or 0) < cost then
				return nil, "A heal costs " .. Assets.cash(cost) .. "."
			end
			life.money -= cost
			life.stats[sim.vital] = max
			local live = liveOf(player, life)
			if live then
				pcall(live.heal)
			end
			return if cost > 0 then "Healed to full for " .. Assets.cash(cost) .. "." else "Your clinic healed you to full. No charge.", nil
		end)
	end

	-- ── MY PLACES ──
	local function place(run: (any, any, any, any, any) -> (string?, string?))
		return function(player: any, session: any, payload: any)
			local p = if type(payload) == "table" then payload else {}
			return act(player, session, "assets", function(life, ctx)
				return run(life, p, player, session, ctx)
			end)
		end
	end
	handlers.plPlan = place(function(life, p)
		return Property.plan(life, p.id, p.key)
	end)
	handlers.plHire = place(function(life, p)
		return Property.hire(life, p.id, if p.kin ~= nil then { kin = p.kin } else nil)
	end)
	handlers.plRoom = place(function(life)
		return Property.addRoom(life)
	end)
	-- how it is done up, and its colours: everybody in it sees it at once
	local function shown(player: any, text: any, why: any): (any, any)
		local api = text and rooms()
		if api and api.refresh then
			task.defer(api.refresh, player)
		end
		return text, why
	end
	handlers.plFinish = place(function(life, _, player)
		return shown(player, Property.addFinish(life))
	end)
	handlers.plLook = place(function(life, p, player)
		return shown(player, Property.setLook(life, p.look, HomeTouches.BY_ID))
	end)
	-- (at home) an hour with somebody, and the party once a year
	handlers.plTalk = place(function(life, p, player)
		if not standsIn(player, "home") then
			return nil, "Go home first."
		end
		return Property.homeTalk(life, p.rel, S.sim.pack.lifeLoops, S.sim)
	end)
	-- the letters by the door: the bank, as much of it as there is money for
	handlers.plBank = place(function(life, _, player)
		local loops = S.sim.pack.lifeLoops
		if not loops or not standsIn(player, "home") then
			return nil, "Go home first."
		end
		return (loops.payBank(S.sim, life))
	end)
	handlers.plParty = place(function(life, _, player)
		local api = rooms()
		if not api or not standsIn(player, "home") then
			return nil, "Go home first: a party needs its host."
		end
		local text, why = Property.party(life)
		if text then
			api.party(player)
			for _, q in partyOf(player) do
				pcall(S.pushTo, q, { toast = player.DisplayName .. " is throwing a party at home. Visit from My places." })
			end
		end
		return text, why
	end)
	handlers.plDecor = place(function(life, p)
		return Property.setDecor(life, p.id, p.spot, p.item)
	end)
	handlers.plFix = place(function(life, p, player)
		return Property.fix(life, p.id, standsIn(player, p.id))
	end)
	function handlers.plAnswer(player: any, session: any, payload: any)
		local p = if type(payload) == "table" then payload else {}
		if standsIn(player, p.id) then
			-- (you are there: do it yourself; plDone pays when the work is done)
			return act(player, session, "assets", function(life)
				local o = Property.record(life, p.id)
				local k = o and o.calls and o.calls[math.floor(tonumber(p.call) or 0)]
				if not k or (p.pick ~= "a" and p.pick ~= "b") then
					return nil, "Nobody is waiting for that any more."
				end
				return rooms().start(player, { kind = "call", call = k, pick = p.pick })
			end, true)
		end
		return act(player, session, "assets", function(life)
			return Property.answer(life, p.id, p.call, p.pick, false)
		end)
	end
	-- the two bits of work are done (server/HunterLive/PlaceRooms calls this; a client can't)
	function S.placeDone(player: any, session: any, job: any)
		local res = act(player, session, "assets", function(life)
			if job.kind == "shift" then
				return Property.shift(life, job.id)
			end
			-- (by who it was, not by where in the line they stood: another may have gone meanwhile)
			local o = Property.record(life, job.id)
			local at = o and o.calls and table.find(o.calls, job.call)
			return Property.answer(life, job.id, at, job.pick, true)
		end)
		pcall(S.pushTo, player, { toast = res.toast or res.error })
		return res
	end
	-- a home of your own (Engine/Market keeps the price and the rules)
	local function homeAct(player: any, session: any, run: (any) -> (any, string?)): any
		local life = lifeOf(session)
		if not life then
			return { ok = false, error = "You need a living life for that." }
		end
		local report, why = run(life)
		if not report then
			return { ok = false, error = why or "That can't be done.", assets = views(player, life, "assets") }
		end
		pcall(function()
			S.pushTo(player, S.lifeResponse(session, report))
		end)
		return { ok = true, toast = Property.home(life).name .. ". Your things are already there.", assets = views(player, life, "assets") }
	end
	function handlers.plHome(player: any, session: any, payload: any)
		local id = type(payload) == "table" and payload.id
		return homeAct(player, session, function(life)
			local report, why = sim:buyHome(life, tostring(id))
			if report then
				-- (the moving van stands before the door for a while)
				Property.record(life, "home").works = os.time() + Property.WORKS_SECONDS
			end
			return report, why
		end)
	end
	function handlers.plSellHome(player: any, session: any)
		return homeAct(player, session, function(life)
			return sim:sellHome(life)
		end)
	end
	function handlers.plGo(player: any, session: any, payload: any)
		local id = type(payload) == "table" and payload.id
		local life = lifeOf(session)
		if not life or type(id) ~= "string" or not Property.record(life, id) then
			return { ok = false, error = "You don't own that." }
		end
		if not isWalking(player) then
			local f = handlers.hwWalk
			local res = f and f(player, session, { on = true })
			if not res or not res.ok then
				return { ok = false, error = (res and res.error) or "The city isn't open yet." }
			end
		end
		local api = rooms()
		if not api then
			return { ok = false, error = "The city is still being built." }
		end
		local ok, why = api.go(player, id)
		return { ok = ok, error = why, went = ok or nil }
	end
	function handlers.plVisit(player: any, session: any, payload: any)
		local user = type(payload) == "table" and tonumber(payload.user)
		local host = nil
		for _, p in partyOf(player) do
			if p.UserId == user then
				host = p
			end
		end
		local api = rooms()
		if not host or not api or not isWalking(host) then
			return { ok = false, error = "They aren't in the city, or not in your party." }
		end
		if not isWalking(player) then
			local f = handlers.hwWalk
			local res = f and f(player, session, { on = true })
			if not res or not res.ok then
				return { ok = false, error = (res and res.error) or "The city isn't open yet." }
			end
		end
		local at = api.at(host)
		local ok, why = api.enter(player, host, if at and at.mine then at.id else "home")
		return { ok = ok, error = why, went = ok or nil }
	end
	S.HunterEstate = HunterEstate
end

return HunterEstate
