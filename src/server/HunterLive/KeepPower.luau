--[[
	A POWER TO KEEP (BitLeveling; the rules and the words: Hunter/GatePowers, KEPT FOR LIFE).

	At levels 15, 25, 35 and 45 a Hunter is shown three of the powers a Gate gives and keeps one, for
	the class they fight as. It's with them in every Gate from then on: half as strong as a first pick
	on its own, a whole step once another of its kind comes along. So a run starts with a direction.

	It's asked once they stand in the streets with nothing going on, never in a fight, a Gate or a
	scene. The three on offer are saved, so leaving and coming back shows the same three. A Hunter who
	was already past a level when this came gets every one they are owed, one after another.

		local K = KeepPower.install(S)      S: sessions, lifeOf, classOf, tell(player, msg), free(player), rng?
		K.kept(player)  -> { id }           what they keep, for the class they fight as now
		K.step(now)                         the clock: shows the three when there is a quiet moment
		K.asking(player) -> boolean         are three on the screen?
		K.pick(player, i) -> boolean, string?
		K.view(player) -> { life = true, have = {}, open = { { id, level, pair } }, n, most }?
		K.list(session) -> { have = { { id, name, words } }, owed, nextAt? }      for the stats page

	Saved in profile.Data.hlProg: keep[class] = { id }, keepOpen[class] = { id, id, id }.
	The client is told { power = view } (UI/PowerPick), and after a pick { keptPower = { id, ... } }.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KeepPower = {}
KeepPower.CALM = 6 -- seconds of nothing going on before they are asked
KeepPower.AGAIN = 2.5 -- the next one owed, after a pick

function KeepPower.install(S: any): any
	local Hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
	local P = require(Hunter:WaitForChild("GatePowers")) :: any
	local Progression = require(Hunter:WaitForChild("Progression")) :: any
	local K: any = { P = P, rng = S.rng or Random.new() }
	local calm: any = setmetatable({}, { __mode = "k" }) -- [player] = since when nothing goes on
	local shown: any = setmetatable({}, { __mode = "k" }) -- [player] = the class it was shown for

	local function record(session: any): (any, string?)
		local data = session and session.profile and session.profile.Data
		local st = data and data.hlProg
		if type(st) ~= "table" then
			return nil, nil
		end
		-- (a record from before this one)
		st.keep = if type(st.keep) == "table" then st.keep else {}
		st.keepOpen = if type(st.keepOpen) == "table" then st.keepOpen else {}
		local life = S.lifeOf(session)
		local class = life and life.alive ~= false and S.classOf(life) or nil
		return st, if class then Progression.classKey(class) else nil
	end
	local function owed(st: any, key: string): number
		return P.keeps((Progression.levelOf(tonumber(st.xp) or 0))) - #(st.keep[key] or {})
	end
	-- the three on offer: the ones saved, or three new ones
	local function three(st: any, key: string): { string }?
		local have = st.keep[key] or {}
		local list = st.keepOpen[key]
		local good = type(list) == "table" and #list >= 2
		for _, id in if good then list else {} do
			good = good and P.canKeep(id) and not table.find(have, id)
		end
		if not good then
			list = P.rollKeep({ class = key, kept = have, rng = K.rng })
			if #list < 2 then
				return nil
			end
			st.keepOpen[key] = list
		end
		return list
	end

	function K.kept(player: any): { string }
		local st, key = record(S.sessions[player])
		return if st and key and st.keep[key] then table.clone(st.keep[key]) else {}
	end
	-- (the mod menu: they are asked at the next look, not once it has been quiet for a while)
	function K.hurry(player: any)
		calm[player], shown[player] = os.clock() - KeepPower.CALM, nil
	end
	function K.asking(player: any): boolean
		return shown[player] ~= nil
	end
	function K.view(player: any): any
		local st, key = record(S.sessions[player])
		if not st or not key or owed(st, key) < 1 then
			return nil
		end
		local list = three(st, key)
		if not list then
			return nil
		end
		local have = st.keep[key] or {}
		local open = {}
		for i, id in list do
			local with = table.clone(have)
			table.insert(with, id)
			local pair = false
			for _, h in have do
				pair = pair or P.byId[h].kind == P.byId[id].kind
			end
			open[i] = { id = id, level = P.level({}, id, with), pair = pair or nil }
		end
		return { life = true, have = {}, open = open, n = #have + 1, most = #P.KEEP_AT }
	end
	function K.pick(player: any, i: number): (boolean, string?)
		local st, key = record(S.sessions[player])
		if not st or not key or shown[player] ~= key or owed(st, key) < 1 then
			return false, "There is nothing to pick right now."
		end
		local list = st.keepOpen[key]
		local id = type(list) == "table" and list[i] or nil
		if not id or not P.canKeep(id) then
			return false, "Pick one of the three."
		end
		local have = st.keep[key] or {}
		if table.find(have, id) then
			return false, "You keep that one already."
		end
		table.insert(have, id)
		st.keep[key] = have
		st.keepOpen[key] = nil
		shown[player] = nil
		calm[player] = os.clock() - KeepPower.CALM + KeepPower.AGAIN
		S.tell(player, { power = { have = {} }, keptPower = { id = id, level = P.level({}, id, have), n = #have, most = #P.KEEP_AT, nextAt = P.KEEP_AT[#have + 1] } })
		return true
	end
	function K.list(session: any): any
		local st, key = record(session)
		if not st or not key then
			return nil
		end
		local have = {}
		for _, id in st.keep[key] or {} do
			local p = P.byId[id]
			if p then
				table.insert(have, { id = id, name = p.name, words = P.words(p, P.level({}, id, st.keep[key])) })
			end
		end
		return { have = have, owed = math.max(0, owed(st, key)), nextAt = P.KEEP_AT[#have + math.max(0, owed(st, key)) + 1] }
	end

	local nextAt = 0
	function K.step(now: number)
		if now < nextAt then
			return
		end
		nextAt = now + 0.5
		for player, session in S.sessions do
			local st, key = record(session)
			local free = st ~= nil and key ~= nil and S.free(player) == true
			if not free or (shown[player] and shown[player] ~= key) then
				-- (they went into a Gate, a fight, another life: asked again when it's quiet)
				if shown[player] then
					shown[player] = nil
					if free or S.clear == nil or S.clear(player) then
						S.tell(player, { power = { have = {} } })
					end
				end
				calm[player] = nil
			elseif not shown[player] and owed(st, key :: string) > 0 then
				calm[player] = calm[player] or now
				if now - calm[player] >= KeepPower.CALM then
					local v = K.view(player)
					if v then
						shown[player] = key
						S.tell(player, { power = v })
					end
				end
			end
		end
	end
	return K
end

return KeepPower
