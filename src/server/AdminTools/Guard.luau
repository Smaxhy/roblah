--[[
	THE MOD MENU'S DOOR (server). Everything a mod menu press sends passes here first, whoever
	sent it: who may (server/Admin.isAdmin) is asked before this, how often and what may be in it
	is decided here. No Roblox services: tests/mod_menu_check runs it as it is.

		Guard.limiter(rate, burst, clock?) -> { take(id) -> boolean, forget(id) }
		Guard.clean(payload) -> table | nil     only plain fields: short text, whole-enough numbers,
		                                        yes and no. A table, a function, an Instance, inf and
		                                        nan never get to an action
		Guard.ask(op, payload, other) -> string | nil   what to ask before it runs (nil: just do it)
]]

local Guard = {}

Guard.RATE = 8 -- a second
Guard.BURST = 40
Guard.MAX_FIELDS = 24
Guard.MAX_TEXT = 400
-- (these carry a whole saved list or a report's notes in one line)
Guard.LONG = { favs = 4000, marks = 6000 }
Guard.MAX_NUMBER = 1e12

function Guard.limiter(rate: number?, burst: number?, clock: (() -> number)?): any
	local r, b, now = rate or Guard.RATE, burst or Guard.BURST, clock or os.clock
	local held: { [any]: { n: number, at: number } } = {}
	return {
		take = function(id: any): boolean
			local t = now()
			local h = held[id]
			if not h then
				h = { n = b, at = t }
				held[id] = h
			end
			h.n = math.min(b, h.n + math.max(0, t - h.at) * r)
			h.at = t
			if h.n < 1 then
				return false
			end
			h.n -= 1
			return true
		end,
		forget = function(id: any)
			held[id] = nil
		end,
	}
end

function Guard.clean(payload: any): any
	if type(payload) ~= "table" then
		return nil
	end
	local out = {}
	local n = 0
	for k, v in payload do
		if type(k) ~= "string" or #k > 24 or not string.match(k, "^%a%w*$") then
			continue
		end
		local kind = type(v)
		if kind == "number" then
			if v ~= v or v == math.huge or v == -math.huge then
				continue
			end
			v = math.clamp(v, -Guard.MAX_NUMBER, Guard.MAX_NUMBER)
		elseif kind == "string" then
			if not (utf8.len(v)) then
				continue
			end
			local most = Guard.LONG[k] or Guard.MAX_TEXT
			if #v > most then
				return nil
			end
		elseif kind ~= "boolean" then
			continue
		end
		n += 1
		if n > Guard.MAX_FIELDS then
			return nil
		end
		out[k] = v
	end
	if type(out.op) ~= "string" or not string.match(out.op, "^%a%w*$") then
		return nil
	end
	return out
end

-- what can't be taken back, for anyone
local ALWAYS = {
	kill = "This ends the life for good.",
	codeRemove = "The code stops working for everyone.",
	announce = "Everyone in the server will read it.",
	marksClear = "This clears your marks and notes.",
	presetDrop = "This deletes the saved preset.",
}
-- on somebody else: these only touch the body in the city, so they need no question
local OTHER_FREE = { heal = true, teleport = true, gateSpawn = true, abilityFx = true, chestDrop = true, bring = true, goTo = true, spot = true, harbour = true }

function Guard.ask(op: string, payload: any, other: string?): string?
	if payload.sure == true then
		return nil
	end
	if ALWAYS[op] then
		return ALWAYS[op]
	end
	if other and not OTHER_FREE[op] then
		return "This changes " .. other .. "'s saved life."
	end
	return nil
end

return Guard
