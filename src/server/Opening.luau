--[[
	THE OPENING, SERVER SIDE (BitLeveling): what only the account's record knows.

	NEXT GOAL (Games/BitLeveling/Opening.luau, pack.opening.nextGoal): the life's own view says
	what the life knows. The skill tree and the class UPGRADE live on the account's Hunter record
	(profile.Data.hlProg: Hunter/Progression, Hunter/Ladder), so every life response's NEXT GOAL is
	worked out again here with them: free skill points, stars left before the UPGRADE.

	DAILY GOALS (Games/BitLeveling/DailyGoals, saved as profile.Data.dailyGoals): three small
	goals a day, reset with the real day. Counted here: an answered card, a DO (and a DO from the
	training list), time with someone, a claimed Journal quest (the handlers, wrapped), a year
	lived and a Gate cleared (read off the life between two responses). Each pays the moment it's
	done (+1 Mana; all three: +2 Mana and a family name roll), and every response carries today's
	goals (res.dailyGoals) and what was just paid (res.dailyDone) for the client's banner.

	Installed from server/init.luau (install("opening", ...)), after the Hunter's own systems.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Opening = {}

function Opening.install(S: any)
	local Content = S.Content
	local api = Content.opening
	if not api then
		return
	end
	local sim = S.sim

	-- the Hunter record's modules (another job's; read only, never waited on for long)
	local Progression, Ladder, Sub = nil, nil, nil
	pcall(function()
		local shared = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim", 10))
		local hunter = shared and shared:FindFirstChild("Hunter")
		if hunter then
			Progression = require(hunter:WaitForChild("Progression", 5) :: any)
			Ladder = require(hunter:WaitForChild("Ladder", 5) :: any)
			Sub = require(hunter:WaitForChild("Subclasses", 5) :: any)
		end
	end)

	-- { level, free, missing, total, why } for a licensed life with a class, else nil
	local function extraOf(session: any, life: any): any
		if not (Progression and Ladder and Sub) or not life or not life.flags.licensed then
			return nil
		end
		local st = session.profile.Data.hlProg
		local class = life.gw and life.gw.class
		if type(st) ~= "table" or type(class) ~= "string" then
			return nil
		end
		local key = Progression.classKey(class)
		if key == "none" then
			return nil
		end
		local level = Progression.levelOf(st.xp or 0)
		local p = Ladder.progress(st, key, Progression, Sub)
		-- (the move the next Gate opens: HunterLive/DungeonLesson)
		local prog = S.HunterLive and S.HunterLive.progress
		local slot = prog and prog.slotDue and prog.slotDue(session)
		return { slot = if slot then prog.slotName(slot) else nil, level = level, free = math.max(0, Progression.available(st, key)), missing = p.missing, total = p.total, why = p.why }
	end
	Opening.extraOf = extraOf

	-- ── DAILY GOALS (Games/BitLeveling/DailyGoals): three a day, counted here, paid at once ──
	local Daily = Content.dailyGoals
	local function today(): number
		return Daily.dayOf(os.time())
	end
	local function infoOf(data: any): any
		local life = data.life
		return { licensed = life ~= nil and life.alive and life.flags.licensed == true }
	end
	-- counts an event; what it paid goes on the response (res.dailyDone), with today's view
	local function count(session: any, res: any, event: string, n: number?)
		local data = session.profile.Data
		local day = today()
		Daily.ensure(data, day, infoOf(data))
		local paid = if event ~= "" and (n or 1) > 0 then Daily.bump(data, day, event, n) else {}
		if type(res) == "table" then
			if #paid > 0 then
				res.dailyDone = res.dailyDone or {}
				for _, p in paid do
					if p.bonus and p.got and S.opened then
						res.opened = S.opened.gift("ALL THREE GOALS DONE", p.got) -- (the day's gift: a pop-up, like a chest's)
					else
						table.insert(res.dailyDone, p)
					end
				end
				res.meta = S.metaView(data)
			end
			res.dailyGoals = Daily.view(data, day, os.time())
		end
	end
	Opening.count = count

	-- after an answer, a DO, time with someone, a claimed quest: that day's count moves on
	local handlers = S.handlers
	local function wrap(name: string, eventOf: (any) -> string?)
		local orig = handlers[name]
		if type(orig) ~= "function" then
			return
		end
		handlers[name] = function(player: any, session: any, payload: any)
			local res = orig(player, session, payload)
			if type(res) == "table" and res.ok ~= false then
				local ok, err = pcall(function()
					local event = eventOf(payload)
					if event then
						count(session, res, event, 1)
					end
					-- (a DO from the training list counts for both)
					if name == "activity" and type(payload) == "table" then
						local act = sim.activitiesById[payload.id]
						if act and act.category == "training" then
							count(session, res, "train", 1)
						end
					end
				end)
				if not ok then
					warn("[Opening] daily goals: " .. tostring(err))
				end
			end
			return res
		end
	end
	wrap("choose", function()
		return "card"
	end)
	wrap("activity", function()
		return "do"
	end)
	wrap("interact", function()
		return "people"
	end)
	wrap("jnClaim", function()
		return "quest"
	end)

	-- every life response: the NEXT GOAL with the account's record in it, the years lived and
	-- Gates cleared since the last one (today's goals), and today's goals for the client
	table.insert(S.responseHooks, function(session: any, res: any)
		local data = session.profile.Data
		local life = data.life
		if not res then
			return
		end
		if res.life and life and life.alive then
			local ok, extra = pcall(extraOf, session, life)
			-- (a Leveler's wall, or the task of theirs that is furthest along: HunterLive/Leveler)
			local own = S.HunterLive and S.HunterLive.leveler
			if ok and type(extra) == "table" and own and own.goal then
				local okL, g = pcall(own.goal, session)
				extra.lev = if okL then g else nil
			end
			res.life.nextGoal = api.nextGoal(sim, life, if ok then extra else nil)
		end
		local snap = session.openingSnap
		local now = if life then { id = life.id, age = life.age or 0, cleared = api.gatesCleared(life) } else nil
		if snap and now and snap.id == now.id then
			if now.age > snap.age then
				count(session, res, "year", 1)
			end
			if now.cleared > snap.cleared then
				count(session, res, "gate", now.cleared - snap.cleared)
			end
		end
		session.openingSnap = now
		if res.dailyGoals == nil then
			count(session, res, "", 0)
		end
	end)
end

return Opening
