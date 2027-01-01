--[[
	A PLAYER'S SAVE, BETWEEN SERVERS (server). One place opens a save, lets it go before a player is
	moved to another server, and opens it again when the move fails, so that a life is never lost
	and never lives twice. server/init opens every save here; server/FriendServers moves players.

		open(player) -> profile?            (what install returns) the session started, or a kick
		S.letGo(player, stamp?) -> ok, why  saved, then the lock dropped and seen open
		S.openSession(player, session)      the same save opened again, for somebody still here
		S.moving[player] = { session, profile, open }    from the moment the save is let go
		S.saveSoon(player)          what they have now is in the store within seconds (the mod menu asks for it
		                            after every gift: nothing waits for the five minutes between two saves)
]]

local Players = game:GetService("Players")

local SaveMoves = {}
SaveMoves.KEY = "Player_"
SaveMoves.SAVE_WAIT = 20 -- seconds a save has to land before a move is called off
SaveMoves.DROP_WAIT = 25 -- and the last one, with the lock
SaveMoves.OPEN_WAIT = 60 -- opening it again after a move that failed (then: please rejoin)
SaveMoves.SOON = 1 -- a save that was asked for (S.saveSoon): what comes in this second goes with it
SaveMoves.GAP = 7 -- and the next one not before (a DataStore takes the same save once in six seconds)
SaveMoves.AGAIN = 60 -- one that didn't land is tried again after 10, 20, 40, and then this often

function SaveMoves.install(S: any, o: any): (Player) -> any
	local store, sessions, moving = o.store, S.sessions, S.moving

	local function openProfile(player: Player, limit: number?): any
		local by = os.clock() + (limit or math.huge)
		local profile = store:StartSessionAsync(SaveMoves.KEY .. player.UserId, {
			Cancel = function()
				return player.Parent ~= Players or os.clock() > by
			end,
		})
		if profile == nil then
			player:Kick("Couldn't load your save. Please rejoin.")
			return nil
		end
		profile:AddUserId(player.UserId)
		profile:Reconcile()
		if o.opened then
			o.opened(player, profile.Data)
		end
		profile.OnSessionEnd:Connect(function()
			local m = moving[player]
			if m and m.profile == profile then
				return -- (we let it go ourselves: S.letGo)
			end
			sessions[player] = nil
			player:Kick("Your save was opened on another server. Please rejoin.")
		end)
		return profile
	end

	-- start() begins a save; done() is asked each time one lands (and every two seconds), until it
	-- says yes or `limit` seconds are over. (An autosave already on its way can land first, so for
	-- the last save done() looks at the lock itself.)
	local function lands(profile: any, limit: number, start: () -> (), done: () -> boolean): boolean
		if type(profile.OnAfterSave) ~= "table" then
			start() -- (a test's stand-in, which has nothing to wait for)
			return done()
		end
		local landed = 0
		local c = profile.OnAfterSave:Connect(function()
			landed += 1
		end)
		start()
		local seen, lookAt, by = 0, os.clock() + 2, os.clock() + limit
		local ok = false
		while not ok and os.clock() < by do
			if landed > seen or (seen > 0 and os.clock() > lookAt) then
				seen, lookAt = landed, os.clock() + 2
				ok = done()
			else
				task.wait()
			end
		end
		c:Disconnect()
		return ok
	end

	-- LETTING A PLAYER'S SAVE GO, so the server they're going to can open it at once. In order:
	-- a save is seen to land while the life is still ours (if the stores are down nobody is moved,
	-- and nothing has changed); then the session ends, which writes everything one last time and
	-- drops the lock; then the lock is read back, and seen open.
	--   true          let go: moving[player].open is true
	--   false, "save" nothing changed, they play on
	--   false, "lock" let go, but the last save hasn't landed yet. moving[player] stays, and .open
	--                 turns true when it has: nothing may open the save before that
	function S.letGo(player: Player, stamp: ((data: any) -> ())?): (boolean, string?)
		local session = sessions[player]
		if not session or moving[player] then
			return false, "save"
		end
		local profile = session.profile
		if stamp then
			stamp(profile.Data)
		end
		local wasBusy, wasTurn = session.busy, session.turn
		session.busy, session.busyAt = true, os.clock()
		local ok = lands(profile, SaveMoves.SAVE_WAIT, function()
			profile:Save()
		end, function()
			return true
		end)
		if not ok or sessions[player] ~= session or player.Parent ~= Players or not profile:IsActive() then
			if session.turn == wasTurn then
				session.busy = wasBusy
			end
			return false, "save"
		end
		local m = { session = session, profile = profile, open = false }
		moving[player] = m
		sessions[player] = nil
		local function check()
			local okView, view = pcall(function()
				return if store.GetAsync then store:GetAsync(SaveMoves.KEY .. player.UserId) else {}
			end)
			if okView and view and view.Session == nil then
				m.open = true
			end
			return m.open
		end
		if lands(profile, SaveMoves.DROP_WAIT, function()
			profile:EndSession()
		end, check) then
			return true, nil
		end
		-- (the save goes on being tried by ProfileStore: watched until it lands)
		task.spawn(function()
			local by = os.clock() + 600
			while not m.open and moving[player] == m and os.clock() < by do
				task.wait(3)
				check()
			end
		end)
		return false, "lock"
	end

	-- A SAVE SOON. Many calls are one save; what changes while it is on its way goes with the next; one that
	-- doesn't land is tried again until it does, or they are gone (and then the last save has it)
	function S.saveSoon(player: Player)
		local session = sessions[player]
		if not session then
			return
		end
		session.unsaved = (session.unsaved or 0) + 1
		if session.saving then
			return
		end
		session.saving = true
		task.spawn(function()
			local pause, missed = SaveMoves.SOON, 0
			while true do
				task.wait(pause)
				local profile = session.profile
				if sessions[player] ~= session or not profile:IsActive() then
					break
				end
				local n = session.unsaved
				local landed = lands(profile, 10, function()
					profile:Save()
				end, function()
					return true
				end)
				if landed and session.unsaved == n then
					break
				end
				missed = if landed then 0 else missed + 1
				pause = if landed then SaveMoves.GAP else math.min(SaveMoves.AGAIN, 10 * 2 ^ (missed - 1))
			end
			session.saving = nil
		end)
	end

	-- the same save opened again, for somebody who is still here. The session table is the same one
	-- (what's on screen, where they stood); what's in it is what the store has.
	function S.openSession(player: Player, session: any): boolean
		local profile = openProfile(player, SaveMoves.OPEN_WAIT)
		if not profile then
			return false
		end
		if player.Parent ~= Players then
			profile:EndSession()
			return false
		end
		session.profile, session.busy = profile, false
		sessions[player] = session
		return true
	end

	return openProfile
end

return SaveMoves
