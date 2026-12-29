--[[
	THE OUTBOX (server): a write to a worldwide store that failed is kept and sent again.

	A result tried only once is lost when Roblox's stores are down for a minute, and the player's
	own record already says it was sent. The writers (Leaderboards, HunterRanks, IslandBest,
	Worldwide) hand their write over: it runs at once, and if it breaks it waits, longer each time.

		Outbox.send(key, fn)    fn() writes; an error means "not sent". One key is one write: a
		                        newer fn takes the place of the one waiting
		Outbox.waiting() -> n   Outbox.flush()   one last try of everything (the server is closing)

	fn must be safe to run twice (a SetAsync of the whole value, an UpdateAsync that keeps the
	better one): a request can fail after it wrote.
]]

local Outbox = {}

Outbox.FIRST = 2 -- seconds before the first try again; doubled each time
Outbox.MOST = 120
Outbox.GIVE_UP = 7200
Outbox.KEEP = 200 -- writes waiting at most

local waiting: { [string]: any } = {}
local count = 0

local function drop(key: string)
	if waiting[key] then
		waiting[key] = nil
		count -= 1
	end
end

local function run(key: string, e: any)
	while waiting[key] == e do
		local fn = e.fn
		local ok = pcall(fn)
		if waiting[key] ~= e then
			return
		end
		if ok then
			if e.fn == fn then
				drop(key)
				return
			end
			e.wait = Outbox.FIRST -- (a newer write came while this one was on its way: that one next)
		elseif os.clock() - e.at > Outbox.GIVE_UP then
			drop(key)
			return
		else
			task.wait(e.wait * (1 + math.random() * 0.25))
			e.wait = math.min(Outbox.MOST, e.wait * 2)
		end
	end
end

function Outbox.send(key: string, fn: () -> ())
	local e = waiting[key]
	if e then
		e.fn, e.at = fn, os.clock()
		return
	end
	if count >= Outbox.KEEP then
		task.spawn(pcall, fn) -- (no room to keep it: one try)
		return
	end
	e = { fn = fn, at = os.clock(), wait = Outbox.FIRST }
	waiting[key] = e
	count += 1
	task.spawn(run, key, e)
end

function Outbox.waiting(): number
	return count
end

function Outbox.flush()
	local left = 0
	for key, e in table.clone(waiting) do
		drop(key)
		left += 1
		task.spawn(function()
			pcall(e.fn)
			left -= 1
		end)
	end
	local by = os.clock() + 8
	while left > 0 and os.clock() < by do
		task.wait()
	end
end

pcall(function()
	game:BindToClose(function()
		Outbox.flush()
	end)
end)

return Outbox
