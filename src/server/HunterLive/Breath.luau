--[[
	GIVING WAY (BitLeveling, server). A Gate's dungeon is thousands of parts: built in one go the whole
	server stood still for it, everybody in the city with it. Built through here it takes a few
	thousandths of a second of each frame and goes on in the next one.

		Breath.slowly(told, fn, ...) -> what fn returns
			runs fn in this thread, one at a time (whoever comes second waits for the first), and lets it
			give way. `told` (or nil) is called once, the first time anybody has to wait for it. An
			error in fn comes out of here as fn's own, and the next in line goes on.
		Breath.give(whole)   called from inside long loops: waits for the next frame when this one's share
			is used up (`whole`: whenever this work has had to wait before, for what goes out to
			everybody's screen in one piece). Anywhere else, in a check or a straight call, it does nothing.
		Breath.gave()        has this thread's work had to wait?
		Breath.keep(get, set)  something a module keeps to itself while it works, put back after each wait
]]

local Breath = {}

Breath.SHARE = 0.006 -- seconds of a frame
Breath.SLOW = 0.3 -- ... or this much of it, where the frames are long already
Breath.MOST = 0.03
Breath.PATIENCE = 5 -- seconds somebody stands at the Gate before it takes more at once
Breath.LATE = 0.03
Breath.clock = os.clock
Breath.wait = function()
	task.wait()
end

local line: { any } = {}
local works: { [thread]: any } = setmetatable({}, { __mode = "k" }) :: any
local running = 0
local keeps: { { get: () -> any, set: (any) -> () } } = {}

function Breath.keep(get: () -> any, set: (any) -> ())
	table.insert(keeps, { get = get, set = set })
end

local function pause(w: any)
	if not w.gave then
		w.gave = true
		if w.told then
			pcall(w.told)
		end
	end
	local was = {}
	for i, k in keeps do
		was[i] = k.get()
	end
	local from = Breath.clock()
	Breath.wait()
	w.from = Breath.clock()
	local share = math.clamp((w.from - from) * Breath.SLOW, Breath.SHARE, Breath.MOST)
	w.share = if w.from - w.asked > Breath.PATIENCE then math.max(share, Breath.LATE) else share
	for i, k in keeps do
		k.set(was[i])
	end
end

function Breath.give(whole: boolean?)
	if running == 0 then
		return
	end
	local w = works[coroutine.running()]
	if w and ((whole and w.gave) or Breath.clock() - w.from >= w.share) then
		pause(w)
	end
end

function Breath.gave(): boolean
	local w = works[coroutine.running()]
	return w ~= nil and w.gave == true
end

function Breath.slowly(told: (() -> ())?, fn: (...any) -> ...any, ...: any): ...any
	local me = coroutine.running()
	if works[me] or not coroutine.isyieldable() then
		return fn(...)
	end
	local now = Breath.clock()
	local w = { asked = now, from = now, share = Breath.SHARE, told = told }
	table.insert(line, w)
	while line[1] ~= w do
		pause(w)
	end
	w.from = Breath.clock()
	works[me] = w
	running += 1
	local out = table.pack(pcall(fn, ...))
	running -= 1
	works[me] = nil
	table.remove(line, 1)
	if not out[1] then
		error(out[2], 0)
	end
	return table.unpack(out, 2, out.n)
end

return Breath
