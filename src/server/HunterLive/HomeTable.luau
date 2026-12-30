--[[
	SITTING DOWN AT HOME (BitLeveling, server). Whoever lives with you, or has come by, stands in your
	home in the walked city (PlaceRooms); SIT DOWN beside one of them opens their words and yours as a
	panel (UI/TalkBox, the same as anybody in the street). They bring up what you did last, and you eat
	together, say sorry, tell it, or just sit. What is said and what it moves is
	Games/BitLeveling/Family's business (api.sit, api.sat); this asks and answers.

	  only your own home, only your own people, and only while you're in it
	  a guest hears "Make yourself at home." (PlaceRooms), as before

		T = HomeTable.install(L) -> { open(player, relId) -> boolean, at = { [player] = { key, life, rel, say } } }
]]
local HomeTable = {}

function HomeTable.install(L: any): any
	local S, sim = L.S, L.sim
	local X: any = { at = setmetatable({}, { __mode = "k" }), n = 0 }
	local function lifeOf(p: any): (any, any)
		local session = S.sessions[p]
		return session and L.lifeOf(session) or nil, session
	end
	local function home(p: any): boolean
		local H = S.HunterLive and S.HunterLive.homes
		return H ~= nil and H.isHome(p) == true
	end
	-- the life's screens catch up with what changed
	local function push(p: any, session: any, report: any?)
		local ok, res = pcall(S.lifeResponse, session, report)
		if ok and type(res) == "table" then
			pcall(S.pushTo, p, res)
		end
	end
	function X.open(p: any, relId: any): boolean
		local life, session = lifeOf(p)
		local fam = sim.pack.family
		local r = life and fam and sim:relationById(life, relId)
		if not r or not home(p) then
			return false
		end
		local ok, say = pcall(fam.sit, sim, life, r)
		if not ok or type(say) ~= "table" then
			if not ok then
				warn("[HomeTable] " .. tostring(say))
			end
			return false
		end
		X.n += 1
		local key = "home:" .. tostring(relId) .. ":" .. X.n
		X.at[p] = { key = key, life = life, rel = relId, say = say }
		local choices = {}
		for i, c in say.choices do
			choices[i] = { i = i, label = c.label, hint = c.hint, go = i == 1 }
		end
		L.event:FireClient(p, { lifeTalk = { key = key, name = say.who, title = "At home", text = say.text, choices = choices, face = r.appearance and { appearance = r.appearance } or nil } })
		push(p, session, nil)
		return true
	end
	local function answer(p: any, session: any, d: any): any
		local one = X.at[p]
		local life = L.lifeOf(session)
		local c = one and one.key == d.key and type(d.n) == "number" and one.say.choices[d.n]
		if not c or life ~= one.life or not home(p) then
			return { ok = false, error = "They've gone to bed." }
		end
		X.at[p] = nil
		local r = sim:relationById(life, one.rel)
		local ok, text = pcall(sim.pack.family.sat, sim, life, r, c.id)
		if not ok or type(text) ~= "string" then
			if not ok then
				warn("[HomeTable] " .. tostring(text))
			end
			return { ok = false, error = "They've gone to bed." }
		end
		push(p, session, nil)
		return { ok = true, text = text }
	end
	-- (the panel's answers all come one way, server/HunterLive/LifePeople; ours are "home:")
	local was = S.handlers.lifeTalk
	S.handlers.lifeTalk = function(p: any, session: any, d: any): any
		if type(d) == "table" and type(d.key) == "string" and string.sub(d.key, 1, 5) == "home:" then
			return answer(p, session, d)
		end
		return if was then was(p, session, d) else { ok = false, error = "They've gone." }
	end
	return X
end

return HomeTable
