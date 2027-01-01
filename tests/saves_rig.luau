--[[
	THE REAL SERVER ON A REAL SAVE (a rig for tests/mod_saves_check): server/init with everything it
	installs and the city, the real ProfileStore, and under it a DataStore made here that keeps text
	(JSON), as Roblox's does: what it can't hold is written down, it is slow, it can be down, and in
	Studio it can say no.

		local Saves = require("./saves_rig")
		local R = Saves.boot({ cloud = table?, access = true })
		Saves.run(R, function() ... end)
			R.join(id) -> who { player, session, data, call(action, payload), admin(payload) }
			R.leave(who, turned?)          they go: everybody hears it (turned: the other way round)
			R.close()                      the server is shut down: what was bound to that
			R.cloud                        { ["Store/key"] = text }        R.saved(id) -> the save as it lies there
			R.bad                          what a DataStore would not have kept, in words
			R.down = true                  every DataStore call fails
]]
local serde = require("@lune/serde")
local Ui = require("../tools/ui/rig")

local Saves = {}

-- what a DataStore keeps: text, numbers, yes and no, lists without holes, tables with text for keys
local function check(v: any, path: string, bad: { string })
	local kind = type(v)
	if kind == "table" then
		local n, words, top = 0, 0, 0
		for k, x in v do
			if type(k) == "number" and k % 1 == 0 and k >= 1 then
				n += 1
				top = math.max(top, k)
			elseif type(k) == "string" then
				words += 1
			else
				table.insert(bad, path .. ": a key that is a " .. type(k) .. " (" .. tostring(k) .. ")")
			end
			check(x, path .. "." .. tostring(k), bad)
		end
		if n > 0 and words > 0 then
			table.insert(bad, path .. ": a list and names in one table")
		elseif top > n then
			table.insert(bad, path .. ": a list with holes (" .. n .. " of " .. top .. ")")
		end
	elseif kind == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			table.insert(bad, path .. ": " .. tostring(v))
		end
	elseif kind == "string" then
		if not utf8.len(v) then
			table.insert(bad, path .. ": text that isn't UTF-8")
		end
	elseif kind ~= "boolean" then
		table.insert(bad, path .. ": a " .. kind)
	end
end
Saves.check = check
-- (Roblox keeps of a table with both only what has numbers; one with holes ends at the first)
local function kept(v: any): any
	if type(v) ~= "table" then
		return if v ~= v or v == math.huge or v == -math.huge or type(v) == "function" or type(v) == "userdata" then nil else v
	end
	local out = {}
	if v[1] ~= nil then
		for i, x in ipairs(v) do
			out[i] = kept(x)
		end
	else
		for k, x in v do
			if type(k) == "string" then
				out[k] = kept(x)
			end
		end
	end
	return out
end
local function copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	return serde.decode("json", serde.encode("json", v))
end
Saves.copy = copy

function Saves.boot(o: any?): any
	o = o or {}
	local h = Ui.boot("pc1366", { pack = "BitLeveling", seed = o.seed })
	local R: any = { h = h, cloud = o.cloud or {}, bad = {}, closing = {}, down = false, writes = 0, kicks = {} }
	local Loader, wait = h.Loader, h.vtask.wait
	h.net.frame = o.frame or 0.1 -- (nobody looks: ten frames a second are enough)
	local function text(v: any, where: string): string
		local list = {}
		check(v, where, list)
		for _, b in list do
			R.bad[b] = true
		end
		return serde.encode("json", kept(v))
	end
	local info = { GetUserIds = function()
		return {}
	end, GetMetadata = function()
		return {}
	end }
	local function trip()
		wait(0.1)
		if R.down then
			error("502: the DataStores are down")
		elseif o.access == false then
			error(if o.published == false then "You must publish this place to the web to access DataStore." else "403: Cannot write to DataStore from studio if API access is not enabled.")
		end
	end
	local function store(name: string): any
		local ds = {}
		function ds:UpdateAsync(key, fn)
			trip()
			local k = name .. "/" .. key
			local new = fn(if R.cloud[k] then serde.decode("json", R.cloud[k]) else nil, info)
			if new == nil then
				return nil
			end
			R.cloud[k] = text(new, key)
			R.writes += 1
			wait(0.1)
			return serde.decode("json", R.cloud[k]), info
		end
		function ds:GetAsync(key)
			trip()
			local k = name .. "/" .. key
			return if R.cloud[k] then serde.decode("json", R.cloud[k]) else nil, info
		end
		function ds:SetAsync(key, v)
			trip()
			R.cloud[name .. "/" .. key] = text(if type(v) == "table" then v else { v = v }, key)
		end
		function ds:RemoveAsync(key)
			trip()
			R.cloud[name .. "/" .. key] = nil
		end
		function ds:GetSortedAsync()
			trip()
			return { GetCurrentPage = function()
				return {}
			end, IsFinished = true }
		end
		return ds
	end
	local given: { [string]: any } = {
		DataStoreService = { GetDataStore = function(_, name)
			return store(name)
		end, GetOrderedDataStore = function(_, name)
			return store(name)
		end, GetRequestBudgetForRequestType = function()
			return 100
		end },
		MessagingService = { SubscribeAsync = function()
			return { Disconnect = function() end }
		end, PublishAsync = function() end },
	}
	local make = Loader.globals.Instance.new
	Loader.globals.Instance = { new = function(class, parent)
		if class == "DataStoreOptions" then
			return { SetExperimentalFeatures = function() end }
		end
		return make(class, parent)
	end }
	local game_ = Loader.globals.game
	local get = game_.GetService
	rawset(game_, "GetService", function(self, name)
		return given[name] or get(self, name)
	end)
	rawset(game_, "BindToClose", function(_, fn)
		table.insert(R.closing, fn)
	end)
	rawset(game_, "PlaceId", if o.published == false then 0 else 77)
	rawset(game_, "GameId", if o.published == false then 0 else 78)
	rawset(game_, "JobId", o.job or "job-1")
	rawset(h.service("ReplicatedStorage"), "LifeSim", h.sharedRoot)
	Loader.overrides["src/server/ProfileStore.luau"] = nil

	function R.start()
		h.require(h.serverRoot).start()
		local S = h.S
		assert(S, "the city didn't install")
		R.S = S
		R.store = h.Config.dataStoreName
	end
	function R.saved(id: number): any
		local raw = R.cloud[R.store .. "/Player_" .. id]
		return raw and serde.decode("json", raw) or nil
	end
	function R.join(id: number, name: string?): any
		local call, player = h.addPlayer(name or ("P" .. id), id)
		for _ = 1, 900 do
			if R.S.sessions[player] then
				break
			end
			wait(0.1)
		end
		local session = R.S.sessions[player]
		if not session then
			return nil
		end
		session.openingFinished = true
		local who: any = { player = player, session = session, data = session.profile.Data, id = id }
		local function patient(fn: () -> any): any
			while true do
				local r = fn()
				if type(r) ~= "table" or r.error ~= "Slow down a little." then
					return r
				end
				wait(0.3)
			end
		end
		function who.call(action: string, payload: any?): any
			return patient(function()
				return call(action, payload)
			end)
		end
		function who.admin(payload: any): any
			local p = table.clone(payload)
			p.sure = true
			return who.call("admin", p)
		end
		who.hello = who.call("hello", { openingFinished = true })
		return who
	end
	-- (until the last save has landed, as the next server would wait for it)
	function R.leave(who: any, turned: boolean?)
		h.removePlayer(who.player, turned)
		for _ = 1, 600 do
			local rec = R.saved(who.id)
			if rec == nil or rec.MetaData.ActiveSession == nil then
				break
			end
			wait(0.1)
		end
		wait(0.5)
	end
	function R.close()
		local left = #R.closing
		for _, fn in R.closing do
			h.vtask.spawn(function()
				fn()
				left -= 1
			end)
		end
		for _ = 1, 300 do
			if left == 0 then
				break
			end
			wait(0.1)
		end
		return left == 0
	end
	return R
end

function Saves.run(R: any, fn: () -> (), most: number?): string?
	local broke = nil
	Ui.run(R.h, function()
		local ok, err = xpcall(function()
			R.start()
			fn()
		end, function(e)
			return debug.traceback(tostring(e), 2)
		end)
		if not ok then
			broke = err
		end
	end, nil, most or 36000)
	return broke
end

return Saves
