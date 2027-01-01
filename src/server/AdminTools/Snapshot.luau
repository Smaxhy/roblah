--[[
	PUT MY LIFE BACK (the mod menu, server). Before the first thing the menu changes on a life, that
	life is copied; "Put my life back" gives that copy back, as many times as asked. Nothing else
	ever does: what the menu gave stays given (they leave, pick another life, the server closes).
	The copy lives as long as they are in the server, and only there: none is ever in a save.
	Each life has a copy of its own. A life that wasn't changed has none, so putting one back can
	never write over the one that is being lived.

	Only what a test can change is kept (KEEP). What was bought, the wallet and the receipts are
	never rolled back: a gift the menu gave is counted (gift) and taken away again by the same
	amount, and only the looks the menu unlocked are locked again.

	A life the menu changed carries life.tested = true: the boards don't count it
	(server/init recordDeath, HunterLive/HunterRanks). The copy from before has no such mark.

		local Snap = Snapshot.new()
			Snap.take(player, data)            the copy of the life they live, once (true when it was made now)
			Snap.has(player, data?)            this life has a copy (without data: any of theirs has)
			Snap.gift(player, field, amount)   Snap.unlocked(player, field, key)
			Snap.restore(player, data) -> boolean
			Snap.forget(player)
]]

local Snapshot = {}

-- the parts of a save a test can change (and nothing that was paid for)
Snapshot.KEEP = {
	"life", "hlProg", "lanterns", "fates", "records", "bests", "bestAge", "livesPlayed", "codex",
	"stories", "recentStories", "recentEvents", "opening", "dailyGoals", "hlBar",
	-- (not the Authority: one that was really given is never rolled back. The menu's own heir: Authority.giveBack)
}
-- (what belongs to the account and not to this life: left alone once another life has begun since)
Snapshot.SHARED = { "lanterns", "fates", "records", "bests", "bestAge", "livesPlayed", "codex", "stories", "recentStories", "recentEvents", "opening" }

local function deep(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = deep(x)
	end
	return out
end
Snapshot.copy = deep

function Snapshot.new(): any
	local held: { [any]: { [string]: any } } = {} -- each player's lives, by their id
	local now: { [any]: any } = {} -- the one the menu changed last (what a gift is counted with)
	local Snap: any = {}

	local function whose(data: any): string
		return tostring(type(data.life) == "table" and data.life.id or "")
	end
	function Snap.has(player: any, data: any?): boolean
		local mine = held[player]
		return mine ~= nil and (data == nil or mine[whose(data)] ~= nil)
	end
	function Snap.take(player: any, data: any): boolean
		local mine = held[player] or {}
		held[player] = mine
		local id = whose(data)
		if mine[id] then
			now[player] = mine[id]
			return false
		end
		local copy = {}
		for _, k in Snapshot.KEEP do
			copy[k] = deep(data[k])
		end
		mine[id] = { copy = copy, gifts = {}, looks = {} }
		now[player] = mine[id]
		return true
	end
	function Snap.gift(player: any, field: string, amount: number)
		local h = now[player]
		if h then
			h.gifts[field] = (h.gifts[field] or 0) + amount
		end
	end
	function Snap.unlocked(player: any, field: string, key: string)
		local h = now[player]
		if h then
			h.looks[field] = h.looks[field] or {}
			h.looks[field][key] = true
		end
	end
	function Snap.restore(player: any, data: any): boolean
		local h = held[player] and held[player][whose(data)]
		if not h then
			return false
		end
		local since = (tonumber(data.livesPlayed) or 0) ~= (tonumber(h.copy.livesPlayed) or 0)
		for _, k in Snapshot.KEEP do
			if not (since and table.find(Snapshot.SHARED, k)) then
				data[k] = deep(h.copy[k])
			end
		end
		for field, n in h.gifts do
			data[field] = math.max(0, (tonumber(data[field]) or 0) - n)
		end
		for field, keys in h.looks do
			for key in keys do
				if type(data[field]) == "table" then
					data[field][key] = nil
				end
			end
		end
		h.gifts, h.looks = {}, {}
		return true
	end
	function Snap.forget(player: any)
		held[player], now[player] = nil, nil
	end
	return Snap
end

return Snapshot
