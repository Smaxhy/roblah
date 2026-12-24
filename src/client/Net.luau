--[[
	ASKING THE SERVER, SAFELY: every question gets an answer in the end.

	A RemoteFunction can stay silent: the save is slow, a handler waits on Roblox, the server is
	just starting. A screen that waits on it then never opens, and the app thinks it's busy for
	good. Here every call has a time limit, and comes back with { ok = false, error, late = true }
	when it's over. The server also turns a call away, undone, while it works on the last one
	("Still working on your last move.") or when they come too fast; those are asked again here.

		local ask = Net.wrap(remote)          -- used like the remote: ask:InvokeServer(action, payload)
		Net.READS[action]                     -- only looks something up, or saves a small setting:
		Net.isRead(action, payload)           -- it needn't wait its turn behind a press
		Net.LIMIT, Net.LIMITS[action]         -- seconds
]]
local Net = {}

Net.LIMIT = 15
-- (the server itself waits up to 20 s for a save to open)
Net.LIMITS = { hello = 24, openingDone = 24, newLife = 24, crewTogetherStart = 24, hwWalk = 30, dungeonEnter = 30,
	-- (another server: the save is seen to land before anybody is moved)
	fsPlay = 100, fsAnswer = 100, fsJoin = 100, fsPublic = 100, hwWorldTravel = 100, hwJoinFriend = 100 }
Net.AGAIN = 6 -- seconds a turned-away call is asked again for
Net.READS = {
	hello = true, openingDone = true, r6Get = true, r6Hair = true, setFlag = true, setSetting = true, crewState = true,
	guide = true, codex = true, leaderboard = true, store = true, duelTargets = true, fsState = true,
}
-- (what the server says when it did nothing: server/init's request plumbing)
Net.TURNED_AWAY = {
	["Still working on your last move."] = true,
	["Slow down a little."] = true,
	["Your save is still loading. Try again in a moment."] = true,
}
Net.SLOW = "The server is slow right now. Try again."

function Net.isRead(action: string, payload: any?): boolean
	if action == "characterSlots" then
		return type(payload) ~= "table" or payload.slot == nil
	end
	return Net.READS[action] == true
end

-- one call with a time limit -> answered, result (an error's words when it broke)
local function once(remote: any, limit: number, action: string, payload: any?): (boolean, any)
	local done, ok, res = false, false, nil
	task.spawn(function()
		local fine, a = pcall(function()
			return remote:InvokeServer(action, payload)
		end)
		done, ok, res = true, fine, a
	end)
	local by = os.clock() + limit
	while not done and os.clock() < by do
		task.wait()
	end
	if not done then
		return false, nil
	end
	if not ok then
		return true, { ok = false, error = Net.SLOW, broke = tostring(res) }
	end
	return true, res
end

function Net.ask(remote: any, action: string, payload: any?): any
	local limit = Net.LIMITS[action] or Net.LIMIT
	local again = os.clock() + Net.AGAIN
	while true do
		local answered, res = once(remote, limit, action, payload)
		if not answered then
			return { ok = false, error = Net.SLOW, late = true }
		end
		if type(res) == "table" and not res.ok and Net.TURNED_AWAY[res.error] and os.clock() < again then
			task.wait(0.25)
			continue
		end
		return res
	end
end

function Net.wrap(remote: any): any
	return {
		remote = remote,
		InvokeServer = function(_self: any, action: string, payload: any?)
			return Net.ask(remote, action, payload)
		end,
	}
end

return Net
