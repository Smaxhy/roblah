--[[
	HOW EACH BOSS COMES IN, and how long the fight waits for it. The server holds the boss and its
	pack still for exactly this long (HunterLive/Dungeon), the client films it (client/BossStagings):
	both read this one table, so a scene can never outlast the peace it was given.

		BossEntrances.pick(id, kind, theme, seed?) -> staging
		BossEntrances.seconds(staging, seen, mid) -> how long the boss is held
]]
local E = {}

-- a staging: its length, and which bodies can play it (nil: any)
E.list = {
	throne = { len = 5.2 },
	snow = { len = 5.0 },
	ceiling = { len = 5.25 },
}
E.SEEN = 1.5 -- (met before: its name and its voice; you keep the camera)
E.MID = 3.6 -- (a mid-boss's is cut to this)
E.TAIL = 0.45 -- (the hold lasts a little past the scene, so the first blow is never blind)

-- one boss, one way in
E.own = {
	hollow_king = "throne",
	frost_jarl = "snow",
	hc_white_sow = "snow",
	bat_matriarch = "ceiling",
	brood_mother = "ceiling",
}
-- a kind's ways in, the first that suits its room
E.kinds = {}
E.themes = { throne = "throne", snowfield = "snow", ice = "snow" }

function E.pick(id: string?, kind: string?, theme: string?, seed: number?): string
	local own = id and E.own[id]
	if own then
		return own
	end
	local ways = kind and E.kinds[kind]
	if ways then
		local n = 0
		for i = 1, #tostring(id or kind) do
			n += string.byte(tostring(id or kind), i)
		end
		return ways[(n + (seed or 0)) % #ways + 1]
	end
	return (theme and E.themes[theme]) or "throne"
end
function E.seconds(staging: string?, seen: boolean?, mid: boolean?): number
	if seen then
		return E.SEEN
	end
	local s = staging and E.list[staging]
	local len = if s then s.len else 3
	return (if mid then math.min(len, E.MID) else len) + E.TAIL
end

return E
