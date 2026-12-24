--[[
	WHAT THE CITY SAYS TO YOU, AND HOW OFTEN (BitLeveling, server)

	Something is always going on in the city, and all of it is in the news (the Hunter app, the plaza
	screen). On a Hunter's own screen it is different: one notice for one happening, and only if

	  it fits     the event is about their rank (one over them, or up to two under)
	  it's near   within `reach` of them, unless it is the whole city's (big)
	  it's time   nothing the city sent has interrupted them for GAP seconds, and they aren't in a
	              fight or inside a Gate

	Otherwise it is only news. What happens inside a fight they are in is that fight's own (inside).
	Every system that starts something by itself (Events, WorldBoss, Hunts, Arcs, StreetWar, Gates,
	GateAccess, RogueHunt, Together, WorldEvents) asks here; answers to a player's own press don't.

		V = CityVoice.install({ S, walking, rankOf, inGate = fn(player) -> bool, hurtAt = fn(player) -> clock })
			V.tell({ key, title, text, tone, rank?, at?, reach?, big?, players?, ends? }) -> { [player] = true }
			V.inside(players, text, tone?, title?, key?)      about the fight they are in
			V.may(player, now?) -> bool      V.took(player)   (for a notice another system sends itself)
			V.fits(player, o) -> bool        V.count[userId] = notices sent
	The message is { notice = { key, level = "important" | "fight", title, text, tone, ends } }
	(client/Notices); the same key replaces, it never stacks.
]]

local Voice = {}

Voice.GAP = 270 -- seconds between two interruptions the city makes, to one Hunter
Voice.REACH = 650
Voice.CALM = 9 -- seconds since a blow (given or taken) before a fight is over

function Voice.install(L: any): any
	local S, walking = L.S, L.walking
	local V: any = { count = {}, last = setmetatable({}, { __mode = "k" }) }

	local function send(p: any, n: any)
		-- (the news says "WORLD BOSS: ..."; under a title of the same name once is enough)
		if n.title and n.text then
			local head = n.title .. ": "
			if string.lower(string.sub(n.text, 1, #head)) == string.lower(head) then
				n.text = string.sub(n.text, #head + 1)
			end
		end
		pcall(S.pushTo, p, { notice = n })
	end
	function V.fighting(p: any, now: number?): boolean
		local w = walking[p]
		if not w then
			return false
		end
		local t = now or os.clock()
		return t - (w.lastAttack or -1e9) < Voice.CALM or t - (if L.hurtAt then L.hurtAt(p) else -1e9) < Voice.CALM
	end
	function V.may(p: any, now: number?): boolean
		local t = now or os.clock()
		return walking[p] ~= nil and p.Parent ~= nil and t - (V.last[p] or -1e9) >= Voice.GAP and not V.fighting(p, t) and not (L.inGate and L.inGate(p))
	end
	function V.took(p: any)
		V.last[p] = os.clock()
		V.count[p.UserId] = (V.count[p.UserId] or 0) + 1
	end
	function V.fits(p: any, o: any): boolean
		if o.rank and not o.anyRank then
			local session = S.sessions[p]
			local own = math.max(1, session and L.rankOf(session) or 0)
			if o.rank > own + 1 or o.rank < own - 2 then
				return false
			end
		end
		if o.at and not o.big then
			local ch = p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if not root or Vector3.new(root.Position.X - o.at.X, 0, root.Position.Z - o.at.Z).Magnitude > (o.reach or Voice.REACH) then
				return false
			end
		end
		return true
	end
	function V.tell(o: any): { [any]: boolean }
		local told = {}
		local now = os.clock()
		for _, p in o.players or (function()
			local all = {}
			for q in walking do
				table.insert(all, q)
			end
			return all
		end)() do
			if V.may(p, now) and V.fits(p, o) then
				V.took(p)
				told[p] = true
				send(p, { key = o.key or "city", level = "important", title = o.title, text = o.text, tone = o.tone or "info", ends = o.ends })
			end
		end
		return told
	end
	function V.inside(players: { any }, text: string, tone: string?, title: string?, key: string?)
		for _, p in players do
			send(p, { key = key or "fight", level = "fight", title = title, text = text, tone = tone or "info" })
		end
	end
	return V
end

return Voice
