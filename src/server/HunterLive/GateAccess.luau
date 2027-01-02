--[[
	GATE ACCESS (BitLeveling, server): the guilds, the Hunter app, getting into a Gate and the
	Gate-rights auction, for the menus and for the live city. The rules are
	Games/BitLeveling/Guilds.luau's (pure, shared with the headless tests); this module serves
	them to players.

	THE MENUS (GateAccess.install(S), with or without the live city). Request handlers:
		gdView                    -> { ok, guilds = Guilds.view + live = { lots, now } }
		gdApply { id }            apply to a guild: its test or interview card comes up
		gdLeave                   leave your guild
		gdAct { id }              act on a Hunter-app alert: with access, the Gate's raid card
		                          (GO IN walks into its dungeon, or plays the raid where there's
		                          no live city); a live Gate's alert takes you to it
		gdRead                    every alert read
		gdSet { key, on }         which alerts you get (Guilds.SETTINGS)
		gdBid { lot, amount }     a bid: the life's own auction, or the live board's ("live..." lots)
		gdWait                    the life's auction clock moves a day
		gdInvite { userId, alert } a crewmate with access asks a crewmate in (route "crew")
	Each answers like a life action (S.lifeResponse) with `guilds` (the view) on it.

	THE LIVE CITY (GateAccess.live(L), from server/HunterLive/init.luau, L its tools):
	  - every Gate that opens is claimed: one of the city's six guilds (Map.GUILDS) or the
	    roster (Guilds.claimLive), and the big or odd ones go to the live auction;
	  - a banner stands beside it in its owner's colours with its crest letter and "LICENSED TO
	    SKYFORGE" / "ASSOCIATION ROSTER" / "LICENCE AT AUCTION" (and the incident carries Owner,
	    OwnerName and OwnerColor in its snapshot: init.luau's snapshot);
	  - its NPC raid team walks in under the owner's name tag;
	  - when the Association measures it, every Hunter walking the city gets an alert with their
	    access (a toast and the Hunter app: { gateAlert = alert }), at most one every 40 s;
	  - the banner's prompt ENTER THE GATE (and gaGo { id, bring }) checks access: with it, the
	    "cine" gateOpen at the Gate (for gaGo), then the Gate's raid card is put up and its GO IN
	    taken at once (handlers.choose: server/Battles puts your character in the dungeon, whose
	    entry plays gateEnter); without it, a toast says how to get in;
	  - THE LIVE AUCTION: lots for the city's big Gates, on a clock (Guilds.AUCTION.live), NPC
	    guilds bidding as it runs, players bidding with their life's money (held in full in
	    life.gd.escrow, refunded when outbid; a deposit left on a lot this server no longer has is
	    refunded the next time the life is seen). The winner holds the licence (their crew is
	    asked in), and the NPC raid waits for them; an NPC winner's team raids it and the news
	    says so. Everyone on the server sees the same board: gdView's `live`, and the prompt at
	    the Association HQ (Map.marks.hq_entrance) opens it: { gateAuction = true }.
	To clients: { gateAlert = alert }, { gateAuction = true }, toasts, and life responses.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local GateAccess = {}

local LETTERS = { "E", "D", "C", "B", "A", "S" }
local LIVE_ALERT_GAP = 40 -- seconds between live alerts to one Hunter
local LICENCE_HOLD = 240 -- seconds a live licence holds the Gate before the Association's team goes in

function GateAccess.install(S: any): any
	-- money in words (Engine/Money): "12 million won", "1.25 billion won"
	local function cash(n: any): string
		local M = S and S.Engine and S.Engine.Money
		if M then
			return M.say(tonumber(n) or 0)
		end
		return tostring(n) .. " million won"
	end
	local Content = S.Content
	local hw = Content and Content.hunterWorld
	local G = hw and hw.guilds
	if not G or not S.handlers then
		return nil
	end
	local sim = S.sim
	local handlers = S.handlers
	local GA: any = { G = G, liveLots = {}, livePlace = nil }

	local function lifeOf(session: any): any
		local life = session and session.profile and session.profile.Data.life
		return if life and life.alive then life else nil
	end
	GA.lifeOf = lifeOf

	-- a deposit on a live lot this server no longer runs comes back (the player left mid-auction,
	-- or the server it was on is gone)
	local function settleEscrow(life: any)
		local gd = life.gd
		if not gd or not gd.escrow then
			return
		end
		for key, e in gd.escrow do
			local lot = GA.liveLots[key]
			local mine = lot and lot.state == "open" and e.job == game.JobId
			if not mine then
				life.money += e.amount or 0
				gd.escrow[key] = nil
			end
		end
	end
	GA.settleEscrow = settleEscrow

	local function liveView(): any
		local list = {}
		for _, lot in GA.liveLots do
			if lot.state == "open" or (lot.closedAt and os.time() - lot.closedAt < 60) then
				table.insert(list, lot)
			end
		end
		table.sort(list, function(a, b)
			return (a.ends or 0) < (b.ends or 0)
		end)
		return list
	end

	local function wars(): any
		local W = S.HunterLive and S.HunterLive.guildWars
		return W and W.challenge
	end
	-- what a guild of this life's own asks for, and how far you are (Events/Saga_Guild: sg_guild_found)
	local OWN_AGE, OWN_FEE = 20, 50
	local function ownGuild(life: any): any
		local f = life.flags
		local job = life.career and life.career.id
		local theirs = job == "guild_hunter" or job == "elite_guild" or (life.gd ~= nil and life.gd.guild ~= nil)
		local money = math.max(0, math.floor(life.money or 0))
		return {
			on = f.sgg_on == true or f.sgg_own == true, fell = f.fate_guild_fell == true, fee = OWN_FEE,
			busy = life.pending ~= nil,
			needs = {
				{ id = "licence", ok = f.licensed == true, text = "A Hunter license", why = "You need a Hunter license first." },
				{ id = "age", ok = life.age >= OWN_AGE, text = "Age " .. OWN_AGE, have = life.age, of = OWN_AGE, why = string.format("You can found a guild at %d. %d more %s.", OWN_AGE, OWN_AGE - life.age, if OWN_AGE - life.age == 1 then "year" else "years") },
				{ id = "free", ok = not theirs and not f.world_rewritten, text = "Not in another guild", why = if f.world_rewritten then "There are no Gates in this world now, and no guilds." else "Leave your guild first. Then the form is yours." },
				{ id = "fee", ok = money >= OWN_FEE, soft = true, text = string.format("%d million won, or an investor pays", OWN_FEE), have = math.min(money, OWN_FEE), of = OWN_FEE },
			},
		}
	end
	local function view(player: Player?, life: any): any
		if wars() then
			wars().tidy(life)
		end
		local v = G.view(sim, life)
		local live = {}
		for _, lot in liveView() do
			local lv = G.lotView(lot, if player then ("u" .. player.UserId) else nil)
			lv.live = true
			local e = life.gd and life.gd.escrow and life.gd.escrow[lot.key]
			lv.held = if e and lot.state == "open" then e.amount or 0 else 0
			lv.secondsLeft = if lot.state == "open" then math.max(0, (lot.ends or os.time()) - os.time()) else 0
			table.insert(live, lv)
		end
		v.live = { lots = live, running = GA.livePlace ~= nil }
		v.own = ownGuild(life)
		return v
	end
	GA.view = view

	local function respond(player: Player, session: any, report: any?): any
		local life = lifeOf(session)
		local res = if S.lifeResponse then S.lifeResponse(session, report) else { ok = true }
		if life then
			res.guilds = view(player, life)
		end
		return res
	end
	GA.respond = respond

	local function needLife(session: any): (any?, any?)
		local life = lifeOf(session)
		if not life then
			return nil, { ok = false, error = "Start a life first." }
		end
		settleEscrow(life)
		return life, nil
	end

	function handlers.gdView(player, session)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		return { ok = true, guilds = view(player, life) }
	end

	-- FOUNDING ONE from the guild page (UI/GuildFound): the Association's form, the same card DO > Found a guild puts on
	-- the table, and no action of the year spent on asking for it. It costs on the card, and the card asks again
	function handlers.gdFound(player, session)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		local own = ownGuild(life)
		if own.on then
			return { ok = false, error = "You have a guild already." }
		end
		for _, n in own.needs do
			if not n.ok and not n.soft then
				return { ok = false, error = n.why }
			end
		end
		local report, err = sim:forceEvent(life, "sg_guild_found")
		if not report then
			return { ok = false, error = err }
		end
		return respond(player, session, report)
	end

	function handlers.gdApply(player, session, payload)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		local id = type(payload) == "table" and payload.id
		if type(id) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local report, err = G.apply(sim, life, id)
		if not report then
			return { ok = false, error = err }
		end
		if GA.showTest then
			GA.showTest(player, session, true)
		end
		return respond(player, session, report)
	end

	-- a guild's page: its record, its place, its friends (UI/GuildPage)
	function handlers.gdPage(_player, session, payload)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		local page = type(payload) == "table" and type(payload.id) == "string" and G.page(sim, life, payload.id)
		return if page then { ok = true, page = page } else { ok = false, error = "Bad request." }
	end

	-- MY GUILD: ask for the next place in it
	function handlers.gdRise(player, session)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		local report, err = G.askRise(sim, life)
		if not report then
			return { ok = false, error = err }
		end
		return respond(player, session, report)
	end

	function handlers.gdLeave(player, session)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		local report, err = G.quit(sim, life)
		if not report then
			return { ok = false, error = err }
		end
		return respond(player, session, report)
	end

	function handlers.gdRead(player, session)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		G.markRead(life)
		return respond(player, session, nil) -- (with the life: the ALERTS count goes to 0)
	end

	function handlers.gdSet(player, session, payload)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		if type(payload) ~= "table" or type(payload.key) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		if not G.setAlert(life, payload.key, payload.on == true) then
			return { ok = false, error = "No such setting." }
		end
		return { ok = true, guilds = view(player, life) }
	end

	function handlers.gdAct(player, session, payload)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		local id = type(payload) == "table" and tonumber(payload.id) or nil
		if not id then
			return { ok = false, error = "Bad request." }
		end
		local a = G.alertById(life, id)
		-- a rival's challenge: yes or no (server/HunterLive/GuildChallenge)
		if a and a.kind == "challenge" then
			local W = wars()
			local r = if W then W.answer(player, a, payload.no ~= true) else { ok = false, error = "They stopped waiting." }
			if not r.ok then
				return { ok = false, error = r.error, guilds = view(player, life) }
			end
			local res = respond(player, session, nil)
			res.toast = r.toast
			return res
		end
		-- a live Gate's alert: go to it (the live city's part)
		if a and a.live and GA.goLive then
			return GA.goLive(player, session, a, payload.bring == true)
		end
		local report, err = G.act(sim, life, id)
		if not report then
			return { ok = false, error = err, guilds = view(player, life) }
		end
		return respond(player, session, report)
	end

	function handlers.gdBid(player, session, payload)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		if type(payload) ~= "table" or type(payload.lot) ~= "string" then
			return { ok = false, error = "Bad request." }
		end
		local amount = math.floor(tonumber(payload.amount) or 0)
        if amount~=amount or amount<=0 or amount==math.huge then return {ok=false,error="Enter a positive bid."} end
		if string.sub(payload.lot, 1, 4) == "live" then
			if not GA.liveBid then
				return { ok = false, error = "The live auction isn't running." }
			end
			return GA.liveBid(player, session, life, payload.lot, amount)
		end
		local report, err = G.bid(sim, life, payload.lot, amount)
		if not report then
			return { ok = false, error = err, guilds = view(player, life) }
		end
		return respond(player, session, report)
	end

	function handlers.gdWait(player, session)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		local report, err = G.wait(sim, life)
		if not report then
			return { ok = false, error = err }
		end
		return respond(player, session, report)
	end

	-- a Hunter with access asks their crew in on it: one crewmate ({ userId }) or all of them here
	function handlers.gdInvite(player, session, payload)
		local life, bad = needLife(session)
		if not life then
			return bad
		end
		local uid = type(payload) == "table" and tonumber(payload.userId) or nil
		local aid = type(payload) == "table" and tonumber(payload.alert) or nil
		local a = aid and G.alertById(life, aid)
		if not a or not a.inc then
			return { ok = false, error = "Bad request." }
		end
		local acc = G.access(sim, life, a.inc)
		if not acc.ok or (acc.route ~= "licence" and acc.route ~= "guild" and acc.route ~= "contract") then
			return { ok = false, error = S.say("You can only ask your crew into a Gate you hold the license to, or your guild's.") }
		end
		local crew = S.Crews and S.Crews.crewOf and S.Crews.crewOf(player.UserId)
		if not crew then
			return { ok = false, error = S.say("You're not in a crew.") }
		end
		local targets = {}
		for _, m in crew.members do
			if m ~= player.UserId and (uid == nil or uid == m) then
				table.insert(targets, m)
			end
		end
		if uid and #targets == 0 then
			return { ok = false, error = S.say("You can only ask your own crew.") }
		end
		local asked = {}
		for _, m in targets do
			local other = Players:GetPlayerByUserId(m)
			local otherSession = other and S.sessions[other]
			local otherLife = otherSession and lifeOf(otherSession)
			if other and otherLife then
				local inc = table.clone(a.inc)
				-- (a live Gate keeps its key: everyone's is the same Gate; any other is this crew's)
				if not a.live then
					inc.key = "crew:" .. tostring(player.UserId) .. ":" .. tostring(a.inc.key or a.inc.n)
					inc.n = -math.abs((tonumber(a.inc.n) or 0) + player.UserId % 100000)
				end
				local ogd = G.state(otherLife)
				ogd.invites[G.keyOf(inc)] = { from = player.DisplayName, year = otherLife.year }
				inc.owner, inc.ownerName, inc.ownerShort, inc.auction = nil, player.DisplayName .. "'s license", nil, nil
				local oacc = G.access(sim, otherLife, inc)
				local alert = G.addAlert(otherLife, {
					kind = "invite",
					title = string.format(S.say("CREW INVITE · %s-rank"), LETTERS[math.clamp(inc.readRank or 1, 1, 6)]),
					text = string.format("%s asked you in on the Gate at %s, %s.", player.DisplayName, tostring(inc.placeName), tostring(inc.city)),
					tone = "good", action = if not oacc.ok then "none" elseif a.live then "go" else "raid", access = oacc, inc = inc,
					rank = inc.readRank, gateKind = inc.kind, live = a.live,
				})
				pcall(S.pushTo, other, { toast = alert.title .. ": " .. alert.text, gateAlert = { id = alert.id, title = alert.title, text = alert.text, tone = alert.tone, action = alert.action, live = a.live }, guilds = view(other, otherLife) })
				table.insert(asked, other.DisplayName)
			end
		end
		if #asked == 0 then
			return { ok = false, error = S.say("Nobody from your crew is here, or living a life right now.") }
		end
		return { ok = true, toast = "Asked " .. table.concat(asked, ", ") .. " in." }
	end

	return GA
end

-- ── the live city ───────────────────────────────────────────────────────────
function GateAccess.live(GA: any, L: any)
	if not GA then
		return
	end
	local G = GA.G
	local S = L.S
	local sim = L.sim
	local HW = L.HW
	local Map = L.Map
	local Rng = S.Engine.Rng
	local rng = { rng = Rng.seed(os.time() + 77) }
	-- money in words (Engine/Money), for the live Gate auction's messages
	local function cash(n: any): string
		local M = S and S.Engine and S.Engine.Money
		if M then
			return M.say(tonumber(n) or 0)
		end
		return tostring(n) .. " million won"
	end
	-- the guilds that work this city: every one with people in Seoul. The six with towers are the
	-- ones that bid when a licence goes to auction
	local People, Record = G.people, G.record
	local cityIds, towerIds = {}, {}
	for _, g in Map.GUILDS or {} do
		if G.byId[g.id] then
			table.insert(towerIds, g.id)
		end
	end
	for _, g in G.list do
		if People.turf(g) ~= nil then
			table.insert(cityIds, g.id)
		end
	end
	local GuildLogo: any = nil
	pcall(function()
		GuildLogo = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("GuildLogo"))
	end)
	local Npcs = L.Npcs
	GA.livePlace = true
	local lastAlert: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	local banners: { [number]: Model } = {}
	local seen: { [number]: boolean } = {}
	local alerted: { [number]: boolean } = {}
	local folder = Instance.new("Folder")
	folder.Name = "GuildBanners"
	folder.Parent = L.world

	local function colorOf(id: string?): Color3
		local g = id and G.byId[id]
		if g then
			return Color3.fromRGB(g.color[1], g.color[2], g.color[3])
		end
		return Color3.fromRGB(150, 196, 255)
	end
	local function color2Of(id: string?): Color3
		local g = id and G.byId[id]
		if g then
			return Color3.fromRGB(g.color2[1], g.color2[2], g.color2[3])
		end
		return Color3.fromRGB(20, 30, 52)
	end

	local function walkingPlayer(p: Player): boolean
		local ch = p.Character
		return ch ~= nil and ch:GetAttribute("HunterLive") == true and ch:GetAttribute("Dungeon") == nil
	end

	-- the life-side copy of a live Gate (what access and the cards read)
	local auctionPrefix="live:"..game:GetService("HttpService"):GenerateGUID(false)..":"
    local function liveKey(inc)
        return auctionPrefix..tostring(inc.id)
    end
    GA.liveKey = liveKey -- (the Big Hunt puts its signed-up Hunters on a hunt Gate's list by this key)
    local function lifeInc(life: any, inc: any): any
		local d = sim:districtDef(life)
		local c = G.compact(inc)
		c.key = liveKey(inc)
		c.n = -inc.id
		c.live = true
		c.placeName = inc.label or inc.placeName
		-- (the live city is one city, Seoul, held by its own six guilds: a Gate in it is that city's
		-- whoever's life walks it, so no Seoul guild's licence reads as one in Tokyo)
		local liveCfg = (S.Config and S.Config.hunterLive) or {}
		local liveCity, liveCountry = liveCfg.cityName or "Seoul", liveCfg.country or "korea"
		local home = (d.city == liveCity or d.name == liveCity) and d.country == liveCountry
		c.city = liveCity
		c.country = if home then (d.country or liveCountry) else liveCountry
		c.district = if home then life.district else (if sim.pack.districts and sim.pack.districts.seoul_gangnam then "seoul_gangnam" else life.district)
		-- (what the street can see: a break that's out, not the engine's plan)
		c.broke = inc.breakOut == true
		c.pos = { inc.pos.X, inc.pos.Y, inc.pos.Z }
		c.owner = inc.owner
		c.ownerName = inc.ownerName
		c.ownerShort = inc.ownerShort
		c.auction = inc.auction
		if inc.owner == "player" and inc.holderLife == life.id then
			c.holder = life.id
		end
		return c
	end

	local function ownerText(inc: any): string
		if inc.owner == "player" then
			return "HELD BY " .. string.upper(tostring(inc.ownerName or "A HUNTER"))
		elseif inc.ownerShort then
			return "HELD BY " .. string.upper(inc.ownerShort)
		elseif inc.auction then
			return "LICENSE AT AUCTION"
		end
		return "ASSOCIATION ROSTER"
	end
	-- (what you're about to walk into, on the one button that takes you in)
	local function doorText(inc: any): string
		return string.format("%s-RANK  ·  %s danger  ·  %s", ({ "E", "D", "C", "B", "A", "S" })[math.clamp(inc.readRank or 1, 1, 6)], G.RISK_NAMES[G.riskOf(inc)], ownerText(inc))
	end

	-- ── the banner beside a Gate: a pole, a flag in the owner's colours, the crest letter ──
	local function paintBanner(inc: any)
		local model = banners[inc.id]
		if not model then
			return
		end
		local id = if inc.owner ~= "player" then inc.owner else nil
		local c1, c2 = colorOf(id), color2Of(id)
		local flag = model:FindFirstChild("Flag") :: BasePart?
		if flag then
			flag.Color = c2
			-- (a guild's own crest on both sides; the Association's letter when nobody holds it)
			local g = id and G.byId[id]
			local logo = g and GuildLogo and People.logo(g)
			for _, sg in flag:GetChildren() do
				if sg.Name == "GuildLogoSign" then
					sg:Destroy()
				elseif sg:IsA("SurfaceGui") then
					sg.Enabled = not logo
					local letter = sg:FindFirstChild("Letter") :: TextLabel?
					if letter then
						letter.Text = if g then g.crest.mark elseif inc.owner == "player" then "★" else "A"
						letter.TextColor3 = c1
					end
				end
			end
			if logo then
				for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
					pcall(GuildLogo.on, flag, face, logo, 160)
				end
			end
		end
		local trim = model:FindFirstChild("Trim") :: BasePart?
		if trim then
			trim.Color = c1
		end
		local bb = model:FindFirstChild("Label", true) :: TextLabel?
		if bb then
			bb.Text = ownerText(inc)
			bb.TextColor3 = c1
		end
		model:SetAttribute("Owner", inc.owner)
		model:SetAttribute("OwnerName", inc.ownerName)
		for _, name in { "EnterGate", "EnterGateDoor" } do
			local prompt = model:FindFirstChild(name, true) :: ProximityPrompt?
			if prompt then
				prompt.ObjectText = doorText(inc)
			end
		end
	end

	local enterLive: (Player, any, boolean?) -> () = nil :: any
	local function makeBanner(inc: any)
		local model = Instance.new("Model")
		model.Name = "GuildBanner_" .. tostring(inc.id)
		local base = inc.pos + Vector3.new(16, 0, 10)
		local pole = Instance.new("Part")
		pole.Name = "Pole"
		pole.Anchored = true
		pole.CanCollide = false
		pole.Material = Enum.Material.Metal
		pole.Color = Color3.fromRGB(60, 64, 72)
		pole.Size = Vector3.new(0.6, 16, 0.6)
		pole.CFrame = CFrame.new(base + Vector3.new(0, 8, 0))
		pole.Parent = model
		local flag = Instance.new("Part")
		flag.Name = "Flag"
		flag.Anchored = true
		flag.CanCollide = false
		flag.Material = Enum.Material.Fabric
		flag.Size = Vector3.new(0.2, 6, 4.5)
		flag.CFrame = CFrame.new(base + Vector3.new(0, 12.5, 2.5))
		flag.Parent = model
		local trim = Instance.new("Part")
		trim.Name = "Trim"
		trim.Anchored = true
		trim.CanCollide = false
		trim.Material = Enum.Material.Neon
		trim.Size = Vector3.new(0.25, 0.4, 4.5)
		trim.CFrame = CFrame.new(base + Vector3.new(0, 15.3, 2.5))
		trim.Parent = model
		for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
			local sg = Instance.new("SurfaceGui")
			sg.Name = "Crest"
			sg.Face = face
			sg.CanvasSize = Vector2.new(160, 210)
			sg.LightInfluence = 0
			sg.Parent = flag
			local letter = Instance.new("TextLabel")
			letter.Name = "Letter"
			letter.BackgroundTransparency = 1
			letter.Size = UDim2.fromScale(1, 1)
			letter.Font = Enum.Font.GothamBlack
			letter.TextScaled = true
			letter.Text = "A"
			letter.Parent = sg
		end
		local anchor = Instance.new("Attachment")
		anchor.Name = "Top"
		anchor.Position = Vector3.new(0, 9.5, 0)
		anchor.Parent = pole
		local bb = Instance.new("BillboardGui")
		bb.Name = "OwnerTag"
		bb.Adornee = pole
		bb.Size = UDim2.fromOffset(220, 30)
		bb.StudsOffset = Vector3.new(0, 10.5, 0)
		bb.MaxDistance = 220
		bb.AlwaysOnTop = false
		bb.Parent = pole
		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.BackgroundTransparency = 0.35
		label.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.Text = ""
		label.Parent = bb
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = label
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "EnterGate"
		prompt.ActionText = "Enter the Gate"
		prompt.ObjectText = doorText(inc)
		prompt.HoldDuration = 0.6
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.Parent = pole
		pcall(function()
			prompt.Triggered:Connect(function(player)
				enterLive(player, inc, true)
			end)
		end)
		-- the Gate itself is a way in too (players walk up to the swirl, not to the flag beside it):
		-- an unseen door at its heart with the same prompt
		do
			local door = Instance.new("Part")
			door.Name = "GateDoor"
			door.Anchored = true
			door.CanCollide = false
			door.CanQuery = false
			door.CanTouch = false
			door.Transparency = 1
			door.Size = Vector3.new(2, 2, 2)
			door.CFrame = CFrame.new(inc.pos + Vector3.new(0, 4, 0))
			door.Parent = model
			local p2 = prompt:Clone()
			p2.Name = "EnterGateDoor"
			p2.MaxActivationDistance = 18
			p2.Parent = door
			pcall(function()
				p2.Triggered:Connect(function(player)
					enterLive(player, inc, true)
				end)
			end)
		end
		model.PrimaryPart = pole
		model:SetAttribute("Incident", inc.id)
		model.Parent = folder
		banners[inc.id] = model
		paintBanner(inc)
	end

	-- ── THE GUILD THAT HOLDS A GATE is there for it: two of its people at the door from the
	-- reading on, its own team when the raid is due (names, faces and uniforms: GuildPeople). They
	-- stay outside: while a Hunter is in there the team waits, and nobody follows you in.
	-- (how they are made, dressed and named: server/HunterLive/GuildFolk)
	local Folk = require(script.Parent:WaitForChild("GuildFolk")) :: any
	function GA.sign(r: any, m: any, def: any)
		Folk.sign(r, Folk.who(def, m))
	end
	-- (the raid team of a held Gate, for the city's clock: server/HunterLive's tick)
	function GA.team(inc: any, n: number): { any }?
		local def = inc.owner and G.byId[inc.owner]
		return if def then Folk.team(def, inc.readRank or 1, n) else nil
	end
	-- ITS GATE BROKE: the two at the door fight from the first second, and whoever of the guild is free
	-- comes to help before anybody else is sent. Returns them and what the city's news says.
	local function wake(inc: any)
		if not inc.broken or inc._gaWoke then
			return
		end
		inc._gaWoke = true
		for _, r in inc.responders or {} do
			if r.guard then
				pcall(Folk.wake, r, inc.rank or inc.readRank or 1, { Npcs = Npcs, ALLY_HP = Npcs.hunters and Npcs.hunters.ALLY_HP })
			end
		end
	end
	function GA.relief(inc: any, n: number): ({ any }, string?)
		local def = inc.owner and G.byId[inc.owner]
		if not def then
			return {}, nil
		end
		wake(inc)
		local team = {}
		for _, who in Folk.team(def, inc.rank or inc.readRank or 1, 99) do
			if #team < n and not Folk.busy(who.key) then
				table.insert(team, who)
			end
		end
		local ok, text = pcall(function()
			return (require(script.Parent:WaitForChild("Broadcasts")) :: any).line("relief_guild", { place = inc.label, rank = inc.rank, guild = def.short })
		end)
		return team, if ok and #team > 0 then text else nil
	end
	-- a Gate this guild holds right now (whoever stands by its hall's door tells you: Residences): the
	-- hardest one that life could go into, or else the hardest and `true`: not for them yet. And the
	-- way to it on a player's screen (client/HunterLive's Directions)
	function GA.held(id: string, life: any?): (any?, boolean?)
		local best, shut = nil, nil
		for _, inc in L.incidents do
			if inc.owner == id and inc.pos and not (inc.unseen or inc.broken or inc.closing or inc.resolved or inc.inside) then
				local rank, okA, acc = inc.readRank or 1, true, nil
				if life then
					okA, acc = pcall(G.access, sim, life, lifeInc(life, inc))
				end
				if okA and acc and not acc.ok then
					shut = if shut == nil or rank > (shut.readRank or 1) then inc else shut
				else
					best = if best == nil or rank > (best.readRank or 1) then inc else best
				end
			end
		end
		return best or shut, if best then nil else shut ~= nil
	end
	-- your test for a guild, NOW: a life's cards wait at home while you walk the city, so the walk ends
	-- and the card comes up (asked in the hall, you stand at its door when you walk again)
	function GA.showTest(player: Player, session: any, told: boolean?): boolean
		local life = GA.lifeOf(session)
		if not L.walking[player] or not life or not life.alive or life.pending or not (life.gd and life.gd.app) then
			return false
		end
		if S.leaveResidence then
			S.leaveResidence(player)
		end
		local ok, res = pcall(S.handlers.hwWalk, player, session, { on = false })
		if not ok or not res or not res.ok then
			pcall(S.pushTo, player, { toast = "Your test is waiting for you at home." })
			return false
		end
		local report = sim.newReport and sim.newReport() or { entries = {} }
		sim:advance(life, report, true)
		if S.lifeResponse and not told then
			S.pushTo(player, S.lifeResponse(session, report))
		end
		return life.pending ~= nil
	end
	function GA.point(player: Player, inc: any)
		local at = inc.ground or inc.pos
		pcall(function()
			L.event:FireClient(player, { way = { name = "Gate " .. tostring(inc.id), at = { at.X, at.Y, at.Z } } })
		end)
	end
	local function post(inc: any)
		local def = inc.owner and G.byId[inc.owner]
		if inc._gaPosted == inc.owner or not def or not Npcs or not Npcs.responder or inc.raidSent or inc.broken or inc.closing then
			return
		end
		inc._gaPosted = inc.owner
		inc.responders = inc.responders or {}
		-- (the last two of a six-strong team: its best go in, these two keep the door)
		local list = Folk.team(def, inc.readRank or 1, 6)
		local base = inc.ground or inc.pos
		for i = 1, 2 do
			local who = list[#list - i + 1]
			if who then
				local at = base + Vector3.new(13 + i * 1.5, 0.7, (if i == 1 then 5 else 15))
				pcall(function()
					local spot = Map.standSpot(base, 17, if i == 1 then 0.28 else 0.86)
					if typeof(spot) == "Vector3" then
						at = spot + Vector3.new(0, 0.7, 0)
					end
				end)
				local ok, r = pcall(Npcs.responder, "hunter", at, at + (at - base), who.look, who.class)
				if ok and r then
					r.guard = true
					Folk.sign(r, who)
					table.insert(inc.responders, r)
					pcall(Npcs.plant, r, at + (at - base), base.Y)
				end
			end
		end
	end
	-- (a Hunter is inside a held Gate: its own team keeps out of it)
	local function hold(inc: any)
		if not (inc.owner and G.byId[inc.owner]) or inc.inside or inc.closing or not inc.t0 then
			return
		end
		for _, inst in (S.HunterLive and S.HunterLive.dungeons and S.HunterLive.dungeons.instances) or {} do
			if inst.gateKey ~= nil and inst.gateKey == inc.key and not inst.done then
				local t = os.clock() - inc.t0
				if inc.enterAt then
					inc.enterAt = math.max(inc.enterAt, t + 20)
				elseif inc.at and inc.at.raid then
					inc.at.raid = math.max(inc.at.raid, t + 45)
				end
				return
			end
		end
	end
	-- how it ended goes in the guild's record, in the life of everyone walking the city (a Hunter
	-- who cleared it for them has it in theirs already: Guilds.after). Its page says it; no alert.
	local function record(inc: any)
		local def = inc.owner and G.byId[inc.owner]
		if inc._gaKept or not def then
			return
		end
		local what = if inc.broken then "lost" elseif inc.resolved then (Record.outcome(inc) or "cleared") else nil
		if not what then
			return
		end
		inc._gaKept = true
		for player in L.walking do
			local life = GA.lifeOf(S.sessions[player])
			if life and life.gd and player ~= inc.clearedBy then
				Record.note(life, def, what, { readRank = inc.readRank, placeName = inc.label })
			end
		end
	end

	-- the raid team walks in under its guild's name (a guild's own people have theirs: sign)
	local function tagRaiders(inc: any)
		if inc._gaTagged or not inc.raiders then
			return
		end
		inc._gaTagged = true
		local name = inc.ownerShort or (if inc.owner == "player" then nil else "Association")
		if not name then
			return
		end
		for _, r in inc.raiders do
			local model = r.model
			if model and not r.folk then
				model:SetAttribute("GuildLine", name)
				model:SetAttribute("Guild", inc.owner)
				pcall(function()
					game:GetService("CollectionService"):AddTag(model, Folk.TAG)
				end)
			end
		end
	end

	-- (news to look up; whoever bid, or is in the crew, has an alert of their own)
	local function news(text: string, tone: string?)
		if L.lifeNews then
			pcall(L.lifeNews, nil, "LIVE: " .. text, tone or "plain")
		end
	end

	-- ── the live auction ──
	local function lotFor(inc: any): any?
		return GA.liveLots[liveKey(inc)]
	end
	local function openLot(inc: any)
		local cfgA = G.AUCTION.live
		local c = G.compact(inc)
		c.n = inc.id
		c.key = liveKey(inc)
		c.placeName = inc.label
		c.city = "the city"
		local lot = G.newLot(rng, c, { id = "live" .. tostring(inc.id), ids = towerIds, ends = os.time() + cfgA.seconds })
		lot.key = c.key
		lot.incId = inc.id
		lot.nextNpc = os.clock() + cfgA.every[1] + math.random() * (cfgA.every[2] - cfgA.every[1])
		GA.liveLots[lot.key] = lot
		inc.auction = true
		-- the raid waits for the auction
		local t = os.clock() - inc.t0
		if inc.at and inc.at.raid then
			inc.at.raid = math.max(inc.at.raid, t + cfgA.seconds + 8)
		end
		news(string.format("The Association is auctioning the license for the %s-rank Gate at %s: bid at the HQ.", LETTERS[lot.rank], tostring(inc.label)), "plain")
	end

	GA.openLot = openLot -- (admins and the screen rig: put a live Gate's licence up now)

	local function sessionOfUser(uid: number): (Player?, any?)
		local p = Players:GetPlayerByUserId(uid)
		return p, p and S.sessions[p]
	end

	-- someone's deposit on a lot comes back (if their life is here; else it waits in escrow)
	local function refundLive(lot: any, holder: string?)
		if not holder or string.sub(holder, 1, 1) ~= "u" then
			return
		end
		local uid = tonumber(string.sub(holder, 2))
		local p, session = sessionOfUser(uid or 0)
		local life = session and GA.lifeOf(session)
		local gd = life and life.gd
		local e = gd and gd.escrow and gd.escrow[lot.key]
		if e then
			life.money += e.amount or 0
			gd.escrow[lot.key] = nil
			if p then
				pcall(S.pushTo, p, { toast = string.format("Outbid on the Gate at %s: your %s deposit came back.", tostring(lot.place), cash(e.amount or 0)), guilds = GA.view(p, life) })
			end
		end
	end

	local function incById(id: number): any
		for _, i in L.incidents do
			if i.id == id then
				return i
			end
		end
		return nil
	end

	local function closeLive(lot: any)
		local wasHolder = lot.holder
		G.closeLot(rng, lot)
		lot.closedAt = os.time()
		if wasHolder ~= lot.winner then
			refundLive(lot, wasHolder)
		end
		local inc = incById(lot.incId)
		local rw = LETTERS[lot.rank] .. "-rank"
		local winner = lot.winner
		if winner and string.sub(winner, 1, 1) == "u" then
			local uid = tonumber(string.sub(winner, 2)) or 0
			local p, session = sessionOfUser(uid)
			local life = session and GA.lifeOf(session)
			local deposit=life and life.gd and life.gd.escrow and life.gd.escrow[lot.key]
            if p and life and inc and deposit and deposit.job==game.JobId and deposit.amount>=lot.price then
				-- the deposit is the price
				local gd = G.state(life)
				local e = gd.escrow and gd.escrow[lot.key]
				lot.paid = (e and e.amount) or lot.price
				if gd.escrow then
					gd.escrow[lot.key] = nil
				end
				gd.licences[lot.key] = { key = lot.key, rank = lot.rank, place = lot.place, year = life.year, from = "auction", paid = lot.paid, live = true }
				inc.owner = "player"
				inc.ownerName = p.DisplayName
				inc.ownerShort = nil
				inc.holderLife = life.id
				inc.holderUser = uid
				inc.auction = nil
				-- (a bought Gate sometimes turns out Red: server/HunterLive/Hunts)
				if S.HunterLive and S.HunterLive.hunts then
					pcall(S.HunterLive.hunts.rare.bought, inc, p, life)
				end
				-- the Association's team waits for the licence holder a while
				if inc.at and inc.at.raid then
					inc.at.raid = math.max(inc.at.raid, (os.clock() - inc.t0) + LICENCE_HOLD)
				end
				paintBanner(inc)
				local li = lifeInc(life, inc)
				local acc = G.access(sim, life, li)
				local a = G.addAlert(life, {
					kind = "licence", live = true, title = string.format("LICENSE WON · %s", rw),
					text = string.format(S.say("You hold the license for the Gate at %s (%s). Go to it and walk in; your crew can come too."), tostring(lot.place), cash(lot.paid)),
					tone = "good", action = if acc.ok then "go" else "none", access = acc, inc = li, rank = lot.rank, gateKind = inc.kind, owner = "you",
				})
				pcall(S.pushTo, p, { toast = a.title .. ": " .. a.text, gateAlert = { id = a.id, title = a.title, text = a.text, tone = a.tone, action = a.action, live = true }, guilds = GA.view(p, life) })
				-- the crew is asked in
				local crew = S.Crews and S.Crews.crewOf and S.Crews.crewOf(uid)
				for _, other in (crew and crew.members) or {} do
					local op, osession = sessionOfUser(other)
					local olife = osession and GA.lifeOf(osession)
					if op and olife and other ~= uid then
						local ogd = G.state(olife)
						local oi = lifeInc(olife, inc)
						ogd.invites[oi.key] = { from = p.DisplayName, year = olife.year }
						local oacc = G.access(sim, olife, oi)
						local oa = G.addAlert(olife, { kind = "invite", live = true, title = S.say("CREW INVITE · ") .. rw, text = string.format(S.say("%s won the license for the Gate at %s and asked the crew in."), p.DisplayName, tostring(lot.place)), tone = "good", action = if oacc.ok then "go" else "none", access = oacc, inc = oi, rank = lot.rank, gateKind = inc.kind })
						pcall(S.pushTo, op, { toast = oa.title .. ": " .. oa.text, gateAlert = { id = oa.id, title = oa.title, text = oa.text, tone = oa.tone, action = oa.action, live = true } })
					end
				end
				news(string.format("%s won the license for the %s Gate at %s for %s.", p.DisplayName, rw, tostring(lot.place), cash(lot.paid)), "good")
				return
			end
			-- (the winner left: their deposit waits in escrow and comes back, and the guilds that
			-- were bidding settle it among themselves)
			lot.state, lot.holder, lot.holderName, lot.price = "open", nil, nil, 0
			G.closeLot(rng, lot)
		end
		local g = lot.winner and G.byId[lot.winner]
		if inc then
			inc.auction = nil
			if g then
				G.setOwner(inc, g)
			else
				G.setOwner(inc, nil)
			end
			paintBanner(inc)
		end
		if g then
			news(string.format("%s won the license for the %s Gate at %s for %s. Its strike team is on the way.", g.name, rw, tostring(lot.place), cash(lot.price)), "plain")
		else
			news(string.format("Nobody met the reserve for the Gate at %s: it goes on the Association's roster.", tostring(lot.place)), "plain")
		end
	end

	function GA.liveBid(player: Player, session: any, life: any, lotId: string, amount: number): any
		local lot = nil
		for _, l in GA.liveLots do
			if l.id == lotId then
				lot = l
			end
		end
		if not lot or lot.state ~= "open" then
			return { ok = false, error = "That auction is closed." }
		end
		if G.prankOf(sim, life) <= 0 or not life.flags.licensed or life.age < 18 then
			return { ok = false, error = "Only licensed adult Hunters can bid for a Gate's license." }
		end
		local who = "u" .. tostring(player.UserId)
		local gd = G.state(life)
		gd.escrow = gd.escrow or {}
		local held = (gd.escrow[lot.key] and gd.escrow[lot.key].amount) or 0
		if amount < G.minBid(lot) then
			return { ok = false, error = string.format("The bid has to be at least %s.", cash(G.minBid(lot))) }
		end
		if amount - held > life.money then
			return { ok = false, error = string.format("You'd need %s on hand: the whole bid is held as a deposit.", cash(amount)) }
		end
		local prev = lot.holder
		local ok, why = G.place(lot, who, player.DisplayName, amount)
		if not ok then
			return { ok = false, error = why }
		end
		life.money -= amount - held
		gd.escrow[lot.key] = { amount = amount, job = game.JobId, place = lot.place }
		if prev and prev ~= who then
			refundLive(lot, prev)
		end
		-- anti-sniping: a bid in the last moments buys everyone a little more time
		local cfgA = G.AUCTION.live
		if (lot.ends or 0) - os.time() < cfgA.snipe then
			lot.ends = os.time() + cfgA.snipe
		end
		lot.nextNpc = os.clock() + 2 + math.random() * 3
		for p in L.walking do
			if p ~= player and p.Parent then
				pcall(S.pushTo, p, { toast = string.format("%s bid %s for the Gate at %s.", player.DisplayName, cash(amount), tostring(lot.place)) })
			end
		end
		local res = GA.respond(player, session, nil)
		res.toast = string.format("You hold the top bid: %s (held as a deposit).", cash(amount))
		return res
	end

	-- ── going to a live Gate, and walking in ──
	local pending = setmetatable({}, {__mode="k"})
    S.raidOffers = setmetatable({}, {__mode="k"})
    local requestEntry
    local ready={}
    local serial=0
    local function fail(msg) return {ok=false,error=msg} end
    -- (two going in together play on the harder of their difficulties: its name, Dungeon's G.harden)
    local function harder(a,b)
        local list=S.sim.pack.difficulties
        local best,at=nil,0
        for i,id in (list and list.order) or {} do
            local d=list[id]
            if i>at and (d==S.sim:difficultyDef(a) or d==S.sim:difficultyDef(b)) then best,at=d.name,i end
        end
        return best
    end
    GA.harder=harder

    S.handlers.raidReady=function(p,s,data)
        local t=type(data)=="table" and ready[data.host]
        if not t or t.serial~=data.serial or not t.people[p] or t.expires<os.clock() then return fail("Invitation expired.") end
        local host=t.host
        local hs=S.sessions[host]
        local life=GA.lifeOf(s)
        if not hs or L.walking[host]~=t.walk or t.walk.dungeon or not host.Character or (host.Character:GetPivot().Position-t.gate.pos).Magnitude>58 then return fail("Host left the gate.") end
        if not s.openingFinished or not life or not life.alive or life.age<12 or not life.flags.licensed or life.pending or life.battle or life.battleWith or life.run or life.duel then return fail("Finish your activity and bring a license.") end
        if t.mode=="guild" and (not S.cityGuild(host) or S.cityGuild(host)~=S.cityGuild(p)) then return fail("Guild changed.") end
        ready[data.host]=nil
        requestEntry(host,t.gate,t.mode,t.target,p,t.serial)
        local offer=S.raidOffers[p]
        if not offer or offer.host~=host.UserId or offer.serial~=t.serial then return fail("The host could not enter this Gate.") end
        return S.handlers.battleJoin(p,s,{host=host.UserId,carried=true})
    end
	-- (is there anyone here who could come? Nobody: there is nothing to ask, so a press goes in)
	local function company(player): boolean
		for other, os in S.sessions do
			local ol = other ~= player and other.Parent and GA.lifeOf(os)
			if ol and ol.alive and ol.flags.licensed then
				return true
			end
		end
		return false
	end
	local function prankIn(life: any): number
		local ok, r = pcall(HW.playerRank, sim, life)
		return if ok and type(r) == "number" then r else 1
	end
	-- (and is there something to say first? A guild holds it and takes a fee, or somebody of your
	-- own guild could come along)
	local function askFirst(player: Player, inc: any): boolean
		local life = GA.lifeOf(S.sessions[player])
		if not life then
			return false
		end
		if G.access(sim, life, lifeInc(life, inc)).route == "paid" then
			return true
		end
		-- (the first Gate of a life takes one press: who comes along is asked from the second on)
		local Opening = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Opening")) :: any
		return Opening.gatesCleared(life) > 0 and People.bringable(life, prankIn(life)).max > 0
	end
	enterLive = function(player, inc, pressed)
		requestEntry(player, inc, if pressed and not company(player) and not askFirst(player, inc) then "solo" else nil)
	end
	-- THE GATE'S CARD (client/HunterLive's "Enter the Gate"): the Gate, who holds it, the fee and
	-- what you keep, and who of your guild comes along
	GA.UNDER = 0.7
	local Shared = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Scaling, Stats = require(Shared:WaitForChild("Scaling")) :: any, require(Shared:WaitForChild("Attributes")) :: any
	local function gateCard(life: any, inc: any): (any, any)
		local acc = G.access(sim, life, lifeInc(life, inc))
		local def = inc.owner and G.byId[inc.owner]
		local rank = math.clamp(inc.readRank or 1, 1, 6)
		local pay = G.PAY[rank]
		local card = {
			rank = rank, danger = G.RISK_NAMES[G.riskOf(inc)], place = inc.label,
			holder = if def then { id = def.id, name = def.name, short = def.short, color = def.color, logo = People.logo(def), mine = life.gd ~= nil and life.gd.guild == def.id } else nil,
			fee = if acc.route == "paid" then cash(acc.fee) else nil,
			keep = if acc.route == "paid" then cash(math.max(0, math.floor((pay[1] + pay[2]) / 2 * 1.1) - (acc.fee or 0))) else nil,
		}
		-- (somebody well under what its rank usually has is told so, by the stat their class lives on)
		pcall(function()
			local sh = S.HunterLive.power.sheet(life)
			local stat = Stats.CLASS_MAIN[sh.class]
			local have, usual = math.floor(sh.stats[stat] or 0), math.floor(Scaling.usual(sh.class, rank, stat))
			if have < usual * GA.UNDER then
				card.under = { stat = Stats.NAMES[stat], have = have, usual = usual }
			end
		end)
		-- (who lives there, who of theirs is near it, and whether somebody else would go: CityOrder)
		pcall(function()
			card.stake = S.HunterLive.order and S.HunterLive.order.stake(life, inc) or nil
		end)
		local b = People.bringable(life, prankIn(life))
		local bring = nil
		if b.max > 0 then
			bring = { max = b.max, guild = b.guild, list = {}, now = {} }
			for i, m in b.list do
				if i <= 5 then
					table.insert(bring.list, { key = m.key, name = m.name, rank = m.rank, class = m.class, role = m.role })
				end
			end
			for _, m in People.brought(life, prankIn(life)) do
				table.insert(bring.now, m.key)
				local shown = false
				for _, x in bring.list do
					shown = shown or x.key == m.key
				end
				if not shown then
					table.insert(bring.list, { key = m.key, name = m.name, rank = m.rank, class = m.class, role = m.role })
				end
			end
		end
		return card, bring
	end
	GA.gateCard = gateCard
    GA.showParty=function(player,inc)
        local ch=player.Character
        if not ch or not ch.PrimaryPart or (ch.PrimaryPart.Position-inc.pos).Magnitude>58 then
            return {ok=false,error="Move within 58 studs of the portal."}
        end
        if inc.closing or inc.broken or inc.sealed then return {ok=false,error="That gate is no longer open."} end
        enterLive(player,inc,true)
        return {ok=true}
    end
	-- LEAVE IT, on the Gate's card: left to others, and what comes of it is in your life (CityOrder.leave)
	S.handlers.gateLeave = function(player, _session, _data)
		local ticket, order = pending[player], S.HunterLive.order
		if not ticket or ticket.walk ~= L.walking[player] or not order then
			return { ok = false, error = "Walk up to the Gate first." }
		end
		pending[player] = nil
		if L.walking[player] then
			L.walking[player].promptAfter = os.clock() + 4
		end
		local ok, line = order.leave(player, ticket.gate)
		return { ok = ok, line = line, error = if ok then nil else "This one isn't yours to leave." }
	end
    S.handlers.raidChoice=function(player,session,data)
        local ticket=pending[player]
        -- (alone in the server, the press itself took them in)
        if not ticket and type(data)=="table" and data.mode=="solo" and L.walking[player] and L.walking[player].dungeon then return {ok=true} end
        if not ticket or ticket.walk~=L.walking[player] or ticket.expires<os.clock() or type(data)~="table" then return {ok=false,error="Approach the gate again."} end
        pending[player]=nil
        -- (who of your guild comes along: kept for next time; only names on your own list count)
        do
            local life=GA.lifeOf(session)
            if life and type(data.bring)=="table" then People.setBring(life,prankIn(life),data.bring) end
        end
        if data.mode=="friend" then
            local friend=type(data.target)=="number" and game.Players:GetPlayerByUserId(data.target)
            local ok,isFriend=pcall(function() return friend and player:IsFriendsWithAsync(friend.UserId) end)
            local crew=S.Crews and S.Crews.crewOf(player.UserId)
            if not (ok and isFriend) and not (friend and crew and table.find(crew.members,friend.UserId)) then return fail("Choose a friend or crewmate in this server.") end
        elseif data.mode=="guild" then
            if not S.cityGuild or not S.cityGuild(player) then return {ok=false,error="Join a guild first."} end
        elseif data.mode~="solo" then return {ok=false,error="Unknown party option."} end
        ready[player.UserId]=nil
        if data.mode=="solo" then
            requestEntry(player,ticket.gate,"solo")
            local entered=L.walking[player] and L.walking[player].dungeon
            return {ok=not not entered,error=if entered then nil else "Could not enter this Gate."}
        end
        if L.walking[player]~=ticket.walk or ticket.walk.dungeon then return fail("Return to the gate.") end
        serial+=1
        local t={host=player,walk=ticket.walk,gate=ticket.gate,mode=data.mode,target=data.target,serial=serial,expires=os.clock()+35,people={}}
        ready[player.UserId]=t
        for other,os in S.sessions do
            local ol=GA.lifeOf(os)
            if other~=player and other.Parent and ol and ol.alive and ol.age>=12 and ol.flags.licensed and not ol.battle and not ol.battleWith and
            ((data.mode=="friend" and other.UserId==data.target) or (data.mode=="guild" and S.cityGuild(player) and S.cityGuild(player)==S.cityGuild(other))) then
                t.people[other]=true
                L.event:FireClient(other,{readyInvite=player.DisplayName,host=player.UserId,serial=serial,level=harder(GA.lifeOf(session),ol)})
            end
        end
        if not next(t.people) then ready[player.UserId]=nil return fail("No eligible teammates online.") end
        task.delay(35,function()
            if ready[player.UserId]==t then
                ready[player.UserId]=nil
                if player.Parent then S.pushTo(player,{toast="Invitation expired. Approach the Gate to try again."}) end
            end
        end)
        return {ok=true,waiting=true}
    end
    requestEntry=function(player,inc,mode,target,accepted,inviteSerial)
        local walk=L.walking[player]
        if not walk or walk.dungeon then return end
        local session=S.sessions[player]
        local life=session and GA.lifeOf(session)
        if not life or not life.alive or not life.flags.licensed or life.age<12 then return end
        if not mode then
            if (walk.promptAfter or 0)>os.clock() then return end
            walk.promptAfter=os.clock()+1
            pending[player]={gate=inc,walk=walk,expires=os.clock()+35}
            local crew=S.Crews and S.Crews.crewOf(player.UserId)
            local okC,card,bring=pcall(gateCard,life,inc)
            L.event:FireClient(player,{raidChoice=true,crew=crew and crew.members or {},gate=if okC then card else nil,bring=if okC then bring else nil,alone=not company(player)})
            -- (your friends on this server get one line, with JOIN on it)
            if S.HunterLive.friends then pcall(S.HunterLive.friends.atGate,player,inc) end
            return
        end
        local ch=player.Character
        local h=ch and ch:FindFirstChildOfClass("Humanoid")
        if not h or h.Health<=0 or inc.broken or inc.sealed or not ch.PrimaryPart or (ch.PrimaryPart.Position-inc.pos).Magnitude>58 then
            S.pushTo(player,{toast="Move closer to an open portal."})
            return
        end
        local t=os.clock()
        if t<(walk.respondAfter or 0) then return end
        walk.respondAfter=t+2
		local function refuse(text: string, title: string?)
			pcall(S.pushTo, player, { toast = text, toastLevel = "warning", toastTitle = title or "CAN'T GO IN" })
		end
		local session = S.sessions[player]
		local life = session and GA.lifeOf(session)
		if not life then
			refuse("Start a life first.")
			return
		end
		GA.settleEscrow(life)
		if not table.find(L.incidents, inc) or inc.closing then
			refuse("That Gate is closing.")
			return
		end
		local li = lifeInc(life, inc)
		local acc = G.access(sim, life, li)
		if not acc.ok then
            if acc.route=="auction" then L.event:FireClient(player,{gateAuction=true}) end
			pcall(S.pushTo, player, { toast = acc.label .. ": " .. acc.how })
			return
		end
		if life.pending or life.battle or life.battleWith or life.duel or life.run then
			pcall(S.pushTo, player, { toast = "Finish what's in front of you first." })
			return
		end
		local id, why = G.raidCard(sim, life, li, acc)
		if not id then
			refuse(why or "The cordon won't let you through.")
			return
		end
		local report = sim.newReport and sim.newReport() or { entries = {} }
		local slot = table.find(life.queue,id)
        if slot then table.remove(life.queue,slot) table.insert(life.queue,1,id) end
        sim:advance(life, report, true)
        -- GO IN at once: you walked up to it (server/Battles takes you into the dungeon)
		local goIndex = nil
		local ev = sim.eventsById[id]
		for i, c in (ev and ev.choices) or {} do
			if c.go then
				goIndex = i
				break
			end
		end
		local res = nil
		if life.pending == id and goIndex and S.handlers.choose then
			session.gatePartyMode=mode
			session.gateSpot = GA.next and GA.next.mouth(inc, ch.PrimaryPart.Position) or nil -- (you come out where you went in)
            local ok, out = pcall(S.handlers.choose, player, session, { index = goIndex })
            session.gatePartyMode=nil
			res = if ok then out else nil
		end
		res = res or (if S.lifeResponse then S.lifeResponse(session, report) else { ok = true })
		if S.HunterLive.order and L.walking[player] and L.walking[player].dungeon then
			S.HunterLive.order.went(player, inc) -- (left it to others a minute ago, and went in after all)
		end
		if type(res) == "table" then
			res.applyAll = true
			if not res.dungeon and not life.battleWith then
                if S.handlers.hwWalk then S.handlers.hwWalk(player,session,{on=false}) end
                res.toast = res.error or "Review the Gate on your life screen."
            else
                res.toast = if acc.route=="paid" then string.format("%s's Gate: it takes %s if you clear it.",tostring(li.ownerShort or li.ownerName),cash(acc.fee)) else "Raid started"
                if life.battle and life.battle.physical and mode~="solo" then
                    local guild=S.cityGuild and S.cityGuild(player)
                    local sent=0
                    for other,osession in S.sessions do
                        local olife=GA.lifeOf(osession)
                        if other~=player and other.Parent and olife and olife.alive and olife.flags.licensed and olife.age>=12 and not olife.battle and not olife.battleWith and
                            ((mode=="friend" and other.UserId==target) or (mode=="guild" and guild and S.cityGuild(other)==guild)) then
                            S.raidOffers[other]={host=player.UserId,battle=life.battle,untilTime=os.clock()+40,serial=if other==accepted then inviteSerial else nil}
                            if other~=accepted then L.event:FireClient(other,{raidInvite=player.DisplayName,host=player.UserId}) end
                            sent+=1
                        end
                    end
                    res.toast=string.format("Raid started • %d invited",sent)
                end
            end
			pcall(S.pushTo, player, res)
		end
		-- (the dungeon couldn't be built: the raid is fought on the life screen, so you're brought
		-- back to it, told why)
		if life.battle and not (res and res.dungeon) and L.walking[player] and S.handlers.hwWalk then
			pcall(S.handlers.hwWalk, player, session, { on = false })
			refuse("The inside of this Gate couldn't be built here: you fight its raid on your life screen.", "THE GATE")
		end
		if not (L.walking[player] and L.walking[player].dungeon) then
			session.gateSpot = nil
		end
	end

	function GA.goLive(player: Player, session: any, a: any, bring: boolean): any
		local life = GA.lifeOf(session)
		local key=tostring(a.inc and a.inc.key or "")
        local id=if key:sub(1,#auctionPrefix)==auctionPrefix then tonumber(key:sub(#auctionPrefix+1)) else nil
		local inc = id and incById(id)
		if not inc or inc.closing then
			return { ok = false, error = "That Gate has closed." }
		end
		local li = lifeInc(life, inc)
		local acc = G.access(sim, life, li)
		a.read = true
		if not acc.ok then
			return { ok = false, error = acc.how }
		end
		-- the Gate tearing open, filmed for you
		pcall(function()
			L.event:FireClient(player, { fx = "cine", kind = "gateOpen", at = { inc.pos.X, inc.pos.Y, inc.pos.Z }, rank = inc.readRank, red = inc.red == true or nil, title = "GATE ALERT", sub = tostring(inc.label) })
		end)
		-- brought to it: walking, a few steps from the banner
		if bring then
			local ch = player.Character
			if not (ch and ch:GetAttribute("HunterLive")) and S.handlers.hwWalk then
				pcall(S.handlers.hwWalk, player, session, { on = true })
				ch = player.Character
			end
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				if S.leaveResidence then S.leaveResidence(player) end
				local homes = S.HunterLive and S.HunterLive.homes
				if homes then homes.forget(player) end
                local at = inc.pos + Vector3.new(22, 3, 18)
				pcall(function()
					player:RequestStreamAroundAsync(at)
				end)
				ch:PivotTo(CFrame.lookAt(at, Vector3.new(inc.pos.X, at.Y, inc.pos.Z)))
			end
		end
		local res = GA.respond(player, session, nil)
		res.toast = if bring then "You're at the Gate. Walk up to the banner to go in." else string.format("The Gate at %s: walk up to its banner to go in.", tostring(inc.label))
		return res
	end

	-- ── a Gate opened, was measured, got its raid: the city's step ──
	local function alertWalkers(inc: any)
		local now = os.clock()
		for player in L.walking do
			local session = S.sessions[player]
			local life = session and GA.lifeOf(session)
			if life and life.age >= 12 and player.Parent and walkingPlayer(player) and now - (lastAlert[player] or -1e9) >= LIVE_ALERT_GAP then
				local gd = G.state(life)
				local li = lifeInc(life, inc)
				local acc = G.access(sim, life, li)
				local kind = if acc.route == "guild" then "guild" elseif acc.route == "roster" then "roster" elseif acc.route == "auction" then "auction" elseif acc.route == "owned" or acc.route == "paid" then "owned" elseif acc.route == "licence" then "licence" else "near"
				if G.wants(gd, kind) then
					lastAlert[player] = if inc.posted then lastAlert[player] else now
					local rw = LETTERS[math.clamp(inc.readRank or 1, 1, 6)] .. "-rank"
					local text = string.format("%s Gate at %s: %s. %s", rw, tostring(inc.label), if inc.ownerShort then ("held by " .. inc.ownerShort) elseif inc.auction then "license at auction" else "on the Association roster", acc.how)
					local a = G.addAlert(life, {
						kind = kind, live = true, title = string.format("GATE ALERT · %s · LIVE", rw), text = text,
						tone = if acc.ok then "good" elseif kind == "near" then "danger" else "plain",
						action = if acc.ok then "go" elseif kind == "auction" then "bid" else "none",
						access = acc, inc = li, rank = inc.readRank, gateKind = inc.kind, owner = inc.ownerName,
					})
					-- (kept in the Hunter app either way; on the screen only when it is theirs to walk
					-- into, near, and the city hasn't just spoken: CityVoice)
					local voice = S.HunterLive and S.HunterLive.voice
					local own = kind == "owned" or kind == "licence" or kind == "roster" or kind == "guild"
					local loud = not inc.posted and (voice == nil or acc.ok and voice.may(player) and voice.fits(player, { rank = inc.readRank, at = inc.pos, big = own }))
					if loud and voice then
						voice.took(player)
					end
					pcall(S.pushTo, player, { gateAlert = { id = a.id, title = a.title, text = a.text, tone = a.tone, action = a.action, live = true, ok = acc.ok, route = acc.route, quiet = not loud or nil } })
				end
			end
		end
	end

	-- A shortcut can drop a player here before the next one-second city update.
	-- Give the Gate its owner and both prompts together, exactly once.
	local function prepare(inc: any, starter: boolean?)
		if seen[inc.id] then
			return
		end
		inc.key = liveKey(inc)
		local odds = if inc.posted then 0 else G.AUCTION_P[math.clamp(inc.readRank or 1, 1, 6)]
		if starter then
			-- A new tutorial Gate belongs to the public roster. Never take an existing guild's Gate.
			inc.theme = G.themeOf(inc)
			G.setOwner(inc, nil)
		elseif odds > 0 and not inc.broke and not inc.unseen and inc.at and inc.at.raid and math.random() < odds then
			G.setOwner(inc, nil)
			inc.auction = true
		else
			local okT, d = pcall(Map.districtAt, inc.pos)
			G.claimLive(rng, inc, cityIds, if okT and d then d.id else nil)
		end
		makeBanner(inc)
		seen[inc.id] = true
	end

	-- (two or three of each guild near its own door, while somebody is about)
	local street = (require(script.Parent:WaitForChild("GuildStreet")) :: any).new({ S = S, Npcs = Npcs, Map = Map, walking = L.walking })
	GA.street = street
	local function step()
		pcall(street.step, os.clock())
		-- (the guild of the world each player is in: its people's names are blue for them, client/GuildTags)
		for player in L.walking do
			local life = GA.lifeOf(S.sessions[player])
			local own = life and life.gd and life.gd.guild or nil
			if player:GetAttribute("HouseGuild") ~= own then
				player:SetAttribute("HouseGuild", own)
			end
		end
		for _, inc in L.incidents do
			prepare(inc)
			if inc.assoc and not alerted[inc.id] then
				alerted[inc.id] = true
				if inc.auction and not lotFor(inc) then
					openLot(inc)
					paintBanner(inc)
				end
				alertWalkers(inc)
			end
			if inc.raidSent then
				tagRaiders(inc)
			end
			if inc.assoc then
				post(inc)
			end
			hold(inc)
			wake(inc)
			record(inc)
		end
		-- banners of Gates that are gone
		for id, model in banners do
			local live = false
			for _, inc in L.incidents do
				if inc.id == id then
					live = true
				end
			end
			if not live then
				model:Destroy()
				banners[id] = nil
				seen[id] = nil
				alerted[id] = nil
			end
		end
		-- the live auction's clock
		local now = os.clock()
		for key, lot in GA.liveLots do
			if lot.state == "open" then
				if os.time() >= (lot.ends or 0) or not incById(lot.incId) then
					closeLive(lot)
				elseif now >= (lot.nextNpc or 0) then
					local cfgA = G.AUCTION.live
					lot.nextNpc = now + cfgA.every[1] + math.random() * (cfgA.every[2] - cfgA.every[1])
					local before = lot.holder
					G.npcRound(rng, lot, 0.5)
					if before ~= lot.holder then
						refundLive(lot, before)
					end
				end
			elseif lot.closedAt and os.time() - lot.closedAt > 120 then
				GA.liveLots[key] = nil
			end
		end
	end

	-- the models of who waits behind the nearest Gate are asked for while you still walk to it
	-- (client/KitDresser reads GateKinds; going in names them exactly: Dungeon's place)
	GA.AHEAD = 450 -- studs
	local function ahead()
		local D = S.HunterLive and S.HunterLive.dungeons
		if not (D and D.kindsFor) then
			return
		end
		for player, w in L.walking do
			local root = not w.dungeon and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local near, far = nil, GA.AHEAD
			for _, inc in if root then L.incidents else {} do
				local away = if inc.pos and not inc.unseen then (Vector3.new(inc.pos.X, root.Position.Y, inc.pos.Z) - root.Position).Magnitude else math.huge
				if away < far then
					near, far = inc, away
				end
			end
			if near then
				near.kindsAhead = near.kindsAhead or table.concat(D.kindsFor(near.dungeon, near.rank or near.readRank or 1, if near.red then "red" else "raid"), ",")
				if near.kindsAhead ~= "" and player:GetAttribute("GateKinds") ~= near.kindsAhead then
					player:SetAttribute("GateKinds", near.kindsAhead)
				end
			end
		end
	end

	GA.ahead = ahead
	GA.step = step -- (once a second; the tests' city keeps one heartbeat, its own)

	-- the Association HQ's auction board: a prompt at its door opens the live board
	task.spawn(function()
		local at = Map.marks and (Map.marks.hq_entrance or Map.marks.plaza)
		if not at then
			return
		end
		local post = Instance.new("Part")
		post.Name = "AuctionBoard"
		post.Anchored = true
		post.CanCollide = false
		post.Size = Vector3.new(6, 4, 0.5)
		post.Color = Color3.fromRGB(18, 22, 36)
		post.Material = Enum.Material.SmoothPlastic
		-- (stood clear of the other signs by the door: server/HunterLive/WorkKit keeps the spots)
		local spot = Map.boardSpots and Map.boardSpots.auction or at + Vector3.new(10, 3, 0)
		pcall(function()
			local Kit = require(script.Parent:WaitForChild("WorkKit")) :: any
			spot = Kit.free(spot, post.Size.X)
			Kit.claim(spot, post.Size.X, post)
		end)
		post.CFrame = CFrame.new(spot)
		post.Parent = folder
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.CanvasSize = Vector2.new(300, 200)
		sg.LightInfluence = 0
		sg.Parent = post
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextColor3 = Color3.fromRGB(255, 206, 110)
		t.Text = "GATE-RIGHTS\nAUCTION"
		t.Parent = sg
		local back = sg:Clone()
		back.Face = Enum.NormalId.Back
		back.Parent = post
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "AuctionPrompt"
		prompt.ActionText = "Gate-Rights Auction"
		prompt.ObjectText = "The Association"
		prompt.HoldDuration = 0.2
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = post
		pcall(function()
			prompt.Triggered:Connect(function(player)
				pcall(S.pushTo, player, { gateAuction = true })
			end)
		end)
	end)

	-- (straight on to the next Gate, from a cleared one or by taxi: server/HunterLive/NextGate)
	do
		local ok, res = pcall(function()
			return require(script.Parent:WaitForChild("NextGate")).install({
				S = S, sim = sim, Map = Map, incidents = L.incidents, walking = L.walking, lifeOf = GA.lifeOf, prepare = prepare,
				access = function(life: any, inc: any): any
					return G.access(sim, life, lifeInc(life, inc))
				end,
				danger = function(inc: any): string
					return G.RISK_NAMES[G.riskOf(inc)]
				end,
				enter = function(player: any, inc: any, mode: string?)
					requestEntry(player, inc, mode)
				end,
			})
		end)
		if ok then
			GA.next = res
		else
			warn("[GateAccess] the next Gate: " .. tostring(res))
		end
	end

    local acc,scan=0,0
    local function stepThrough()
        for player,walk in L.walking do
            local root=player.Character and player.Character.PrimaryPart
            if not root or walk.dungeon then continue end
            local gate
            for _,inc in L.incidents do
                if inc.pos and not inc.broken and not inc.closing and not inc.sealed then
                    local d=root.Position-inc.pos
                    if math.abs(d.Y)<=12 and d.X*d.X+d.Z*d.Z<=49 then gate=inc break end
                end
            end
            if gate and walk.gateContact~=gate.id then
                walk.gateContact=gate.id
                task.spawn(enterLive,player,gate)
            elseif not gate then walk.gateContact=nil end
        end
    end
	RunService.Heartbeat:Connect(function(dt)
        scan+=dt
        if scan>=.1 then scan=0 stepThrough() end
		acc += dt
		if acc < 1 then
			return
		end
		acc = 0
		local ok, err = pcall(step)
		pcall(ahead)
		if not ok then
			warn("[GateAccess] " .. tostring(err))
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastAlert[p] = nil
	end)
end

return GateAccess
