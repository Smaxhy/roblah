--[[
	ASKING THE SERVER, SAFELY: every question gets an answer in the end.

	A RemoteFunction can stay silent: the save is slow, a handler waits on Roblox, the server is
	just starting. A screen that waits on it then never opens, and the app thinks it's busy for
	good. Here every call has a time limit, and comes back with { ok = false, error, late = true }
	when it's over. The server also turns a call away, undone, while it works on the last one
	("Still working on your last move.") or when they come too fast; those are asked again here, the
	moment the one before it is back, and never more in a second than the server takes.

		local ask = Net.wrap(remote)          -- used like the remote: ask:InvokeServer(action, payload)
		Net.READS[action]                     -- only looks something up, or saves a small setting:
		Net.isRead(action, payload)           -- it needn't wait its turn behind a press
		Net.LIMIT, Net.LIMITS[action]         -- seconds
		Net.caller(remote)                    -- (action, payload) -> the answer, or nil: for the city's own code
		Net.trouble                           -- { at, words, action }: the last thing that didn't come (Kit.guard
		                                      -- tells an empty window by it)
]]
local Net = {}

Net.LIMIT = 15
Net.trouble = nil :: any
-- (the server itself waits up to 20 s for a save to open)
Net.LIMITS = { hello = 24, openingDone = 24, newLife = 24, crewTogetherStart = 24, hwWalk = 30, dungeonEnter = 30,
	-- (another server: the save is seen to land before anybody is moved)
	fsPlay = 100, fsAnswer = 100, fsJoin = 100, fsPublic = 100, hwWorldTravel = 100, hwJoinFriend = 100, frBack = 100 }
Net.AGAIN = 6 -- seconds a turned-away call is asked again for
Net.PER_SECOND = 7 -- (the server takes 8 a second of one player, those it turns away counted too: server/init)
Net.READS = {
	hello = true, openingDone = true, r6Get = true, r6Hair = true, setFlag = true, setSetting = true, crewState = true,
	guide = true, codex = true, leaderboard = true, store = true, duelTargets = true, fsState = true,
	-- (what a window shows. They were moves: opening the Journal held up +1 YEAR and every other window
	-- until its answer came, and a second look was taken for the same press twice)
	jnOpen = true, lgOpen = true, surnames = true, surnameAlbum = true, friends = true, talentState = true,
	partyView = true, partyProfile = true, partyList = true, spotState = true, tradeState = true,
	gdView = true, gdPage = true, gwState = true, fgOpen = true, crView = true, asView = true, hqView = true,
	mkOpen = true, mkSearch = true,
	hwBag = true, hwProg = true, hwBuild = true, hwLadder = true, hwRanks = true, hwFates = true, hwBoard = true,
	hwLive = true, hwEvents = true, hwFriends = true,
	frBackTo = true,
}
-- (one name for a page and for what is done on it: without this word of what is sent, or with "view" in it, it only
-- looks. They were moves: TRY AGAIN on a page that didn't come was turned away while the first look was still out)
Net.LOOKS = {
	hwWork = "op", hwHunt = "op", hwGuildHome = "op", hwStreetWar = "mode", hwSiege = "mode",
	hwApothecary = "buy", hwStories = "answer", hwSkillBar = "slot", hwPlaces = "tide",
}
-- (and these with list = true)
Net.LISTS = { hwTravel = true, hwWorldTravel = true }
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
	local sent: any = if type(payload) == "table" then payload else {}
	local word = Net.LOOKS[action]
	if word then
		return sent[word] == nil or sent[word] == "view"
	elseif Net.LISTS[action] then
		return sent.list == true
	end
	return Net.READS[action] == true
end

-- one call with a time limit -> answered, result (an error's words when it broke)
local function once(remote: any, limit: number, action: string, payload: any?): (boolean, any)
	local done, ok, res, waiting = false, false, nil, false
	local me = coroutine.running()
	task.spawn(function()
		local fine, a = pcall(function()
			return remote:InvokeServer(action, payload)
		end)
		if done then
			return -- (too late: whoever asked has gone on)
		end
		done, ok, res = true, fine, a
		if waiting then
			task.spawn(me)
		end
	end)
	-- (it goes on the moment the answer is there, not a frame later)
	if not done then
		waiting = true
		local late = false
		local timer = task.delay(limit, function()
			if not done then
				done, late = true, true
				task.spawn(me)
			end
		end)
		coroutine.yield()
		if late then
			return false, nil
		end
		pcall(task.cancel, timer)
	end
	if not ok then
		return true, { ok = false, error = Net.SLOW, broke = tostring(res) }
	end
	return true, res
end

-- THE LINE. The server works on one question of a player at a time. Two windows that asked at once
-- turned each other away, four times a second each, till the server said "Slow down a little." to both.
-- So: no more go out in a second than it takes, and one that is turned away goes again when the one
-- before it is back.
local out, back = 0, 0 -- how many are on their way; how many have come back
local went: { number } = {} -- when the last ones went
local function turn(by: number)
	while true do
		local now = os.clock()
		while went[1] and now - went[1] > 1.05 do
			table.remove(went, 1)
		end
		if #went < Net.PER_SECOND or now > by then
			table.insert(went, now)
			return
		end
		task.wait(0.05)
	end
end

function Net.ask(remote: any, action: string, payload: any?): any
	local limit = Net.LIMITS[action] or Net.LIMIT
	local began = os.clock()
	local again = began + Net.AGAIN
	while true do
		turn(began + limit)
		out += 1
		local answered, res = once(remote, limit, action, payload)
		out -= 1
		back += 1
		if not answered then
			Net.trouble = { at = os.clock(), action = action, words = Net.SLOW }
			return { ok = false, error = Net.SLOW, late = true }
		end
		-- (as long as another of our own is with the server it is only a matter of waiting for it)
		if type(res) == "table" and not res.ok and Net.TURNED_AWAY[res.error] and os.clock() < (if out > 0 then began + limit else again) then
			local seen, by = back, os.clock() + (if out > 0 then 1 else 0.25)
			repeat
				task.wait()
			until back ~= seen or os.clock() >= by
			continue
		end
		if type(res) ~= "table" then
			Net.trouble = { at = os.clock(), action = action }
		elseif res.ok == false then
			Net.trouble = { at = os.clock(), action = action, words = if type(res.error) == "string" then res.error else nil }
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

-- The city's code asked the remote itself, and the server takes one question at a time: one that
-- came while another was out was turned away, and the window it was for stayed empty.
function Net.caller(remote: any): (string, any?) -> any
	return function(action: string, payload: any?): any
		local ok, res = pcall(Net.ask, remote, action, payload)
		if not ok or type(res) ~= "table" then
			return nil
		end
		return res
	end
end

return Net
