--[[
	PUT MY LIFE BACK (the mod menu, server). Before the first thing the menu changes on a player's
	save, their life is copied; "Put my life back" gives that copy back, as many times as asked.
	The copy lives as long as they are in the server.

	Only what a test can change is kept (KEEP). What was bought, the wallet and the receipts are
	never rolled back: a gift the menu gave is counted (gift) and taken away again by the same
	amount, and only the looks the menu unlocked are locked again.

	A life the menu changed carries life.tested = true: the boards don't count it
	(server/init recordDeath, HunterLive/HunterRanks). The copy from before has no such mark.

		local Snap = Snapshot.new()
			Snap.take(player, data)            the copy, once (true when it was made now)
			Snap.has(player)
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
	local held: { [any]: any } = {}
	local Snap: any = {}

	function Snap.has(player: any): boolean
		return held[player] ~= nil
	end
	function Snap.take(player: any, data: any): boolean
		if held[player] then
			return false
		end
		local copy = {}
		for _, k in Snapshot.KEEP do
			copy[k] = deep(data[k])
		end
		held[player] = { copy = copy, gifts = {}, looks = {} }
		return true
	end
	function Snap.gift(player: any, field: string, amount: number)
		local h = held[player]
		if h then
			h.gifts[field] = (h.gifts[field] or 0) + amount
		end
	end
	function Snap.unlocked(player: any, field: string, key: string)
		local h = held[player]
		if h then
			h.looks[field] = h.looks[field] or {}
			h.looks[field][key] = true
		end
	end
	function Snap.restore(player: any, data: any): boolean
		local h = held[player]
		if not h then
			return false
		end
		for _, k in Snapshot.KEEP do
			data[k] = deep(h.copy[k])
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
		held[player] = nil
	end
	return Snap
end

return Snapshot
