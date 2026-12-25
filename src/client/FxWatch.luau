--[[
	WHAT WENT WRONG WITH AN EFFECT, SAID OUT LOUD (BitLeveling, client). An effect that fails must never
	stop a fight, so every one runs in a pcall; and a pcall that says nothing is an effect nobody can
	find. So each says it here: once in the Output with its name, and in the mod menu's Checks
	("What started on this screen", through Hunter/Health).

		FxWatch.try(name, f, ...) -> ok, ...     pcall that tells
		FxWatch.fail(name, err)                  it failed: warns the first time, counts the rest
		FxWatch.alive(instance) -> bool          still in the world
		FxWatch.after(t, f, ...)                 task.delay for what draws: it stays whose it was
		FxWatch.lost(what)                       a piece with no room for it (counted, never warned)
		FxWatch.emit(emitter, n)                 Emit that can be counted on: an emitter told to in the frame
		                                         it was made shows nothing, so a new one waits a moment
		FxWatch.report() -> { failed = { name = { n, err } }, lost = { what = n } }
]]
local FxWatch = {}

local failed: { [string]: any } = {}
local lost: { [string]: number } = {}
local Health: any = nil

function FxWatch.fail(name: string, err: any)
	local e = failed[name]
	if e then
		e.n += 1
		return
	end
	failed[name] = { n = 1, err = tostring(err) }
	warn("[Effects] " .. name .. ": " .. tostring(err))
	pcall(function()
		if Health == nil then
			Health = require((game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter:FindFirstChild("Health"))
		end
		Health.fail("effect: " .. name, err)
	end)
end
function FxWatch.try(name: string, f: (...any) -> ...any, ...: any): (boolean, ...any)
	local r = table.pack(pcall(f, ...))
	if not r[1] then
		FxWatch.fail(name, r[2])
	end
	return table.unpack(r, 1, r.n)
end
function FxWatch.lost(what: string)
	lost[what] = (lost[what] or 0) + 1
end
-- WHOSE IT IS: true while what is being drawn is somebody else's (client/CombatFx.asTheirs), so yours
-- keeps its room in every pool. What a drawing leaves for later must carry it along: after() does
FxWatch.theirs = false
function FxWatch.as(theirs: boolean?, f: (...any) -> ...any, ...: any): (boolean, ...any)
	local was = FxWatch.theirs
	FxWatch.theirs = theirs == true
	local r = table.pack(pcall(f, ...))
	FxWatch.theirs = was
	return table.unpack(r, 1, r.n)
end
-- task.delay for anything that draws
function FxWatch.after(t: number, f: (...any) -> ...any, ...: any)
	local whose, a = FxWatch.theirs, table.pack(...)
	return task.delay(t, function()
		local ok, err = FxWatch.as(whose, f, table.unpack(a, 1, a.n))
		if not ok then
			FxWatch.fail("a later beat", err)
		end
	end)
end
-- is it still in the world? (swept away with its folder, a pool is drawn in nowhere)
function FxWatch.alive(x: any): boolean
	local ok, there = pcall(function()
		return x:IsDescendantOf(workspace)
	end)
	if ok then
		return there == true
	end
	local has, parent = pcall(function()
		return x.Parent
	end)
	return has and parent ~= nil
end
FxWatch.WARM = 0.07
local seen: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function FxWatch.emit(pe: ParticleEmitter, n: number)
	local now = os.clock()
	local born = seen[pe]
	if not born then
		born = now
		seen[pe] = now
	end
	local wait = math.min(born + FxWatch.WARM - now, FxWatch.WARM)
	if wait <= 0 then
		FxWatch.try("Emit", pe.Emit, pe, n)
	else
		task.delay(wait, function()
			-- (gone already: whatever drew it was cleared away)
			if pe.Parent then
				FxWatch.try("Emit", pe.Emit, pe, n)
			end
		end)
	end
end
function FxWatch.report(): any
	return { failed = failed, lost = lost }
end
function FxWatch.clear()
	table.clear(failed)
	table.clear(lost)
end

return FxWatch
