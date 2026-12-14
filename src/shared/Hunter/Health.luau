--[[
	THE HEALTH REPORT (BitLeveling; printed in Studio only). Each system's start runs through
	Health.run (a pcall), so one that breaks can't stop the ones after it, and its result is kept:
	OK, or FAILED with the error. After pressing Play in Studio the client prints ONE block to
	Output, its own systems and the server's (asked for over the Request remote), so a play-test
	can be checked from a single screenshot:

		[BitLeveling] health: 21 OK, 1 FAILED
		  client  kit/mesh .......... OK      Mesh API: EditableMesh on, kit tier 2
		  server  dungeon entry ..... FAILED  Dungeon:123: attempt to index nil with 'layout'

	A failure after the block is out adds one line of its own ("[BitLeveling] health: X FAILED").
	In a live game nothing is printed (a failed start still warns, as before).

		Health.run(name, fn, ...) -> (ok, ...)   fn in a pcall; the result kept under name
		Health.ok(name, note?)                   an OK (a FAILED already kept stays FAILED)
		Health.fail(name, err)                   a FAILED (the first error is the one kept)
		Health.seen(name, note?)                 an OK that comes later in play (a line of its own, once)
		Health.entries() -> { { name, ok, note, side? } }   in the order first seen
		Health.block(others?) -> string          the block (others: the server's entries)
		Health.studio() -> boolean               RunService:IsStudio(), false if it can't say
		Health.side                              "client" or "server" (set by whoever starts it)
]]

local Health = {}

Health.side = "?"
Health.printed = false
Health.quiet = false -- (tests) never print
local list: { any } = {}
local byName: { [string]: any } = {}

function Health.studio(): boolean
	local ok, yes = pcall(function()
		return game:GetService("RunService"):IsStudio()
	end)
	return ok and yes == true
end

local function short(err: any): string
	local s = tostring(err)
	-- (Roblox prefixes the whole path of the script: keep its last part and the line)
	s = string.gsub(s, "^[%w_%.]+%.([%w_]+:%d+:)", "%1")
	s = string.gsub(s, "[\r\n]+", " ")
	if #s > 160 then
		s = string.sub(s, 1, 157) .. "..."
	end
	return s
end

local function entry(name: string): any
	local e = byName[name]
	if not e then
		e = { name = name, ok = nil, note = nil, count = 0 }
		byName[name] = e
		table.insert(list, e)
	end
	return e
end

local function late(e: any)
	if Health.printed and not Health.quiet and Health.studio() then
		print(string.format("[BitLeveling] health (%s): %s FAILED  %s", Health.side, e.name, e.note or ""))
	end
end

function Health.ok(name: string, note: string?)
	local e = entry(name)
	if e.ok == false then
		return
	end
	e.ok = true
	if note ~= nil then
		e.note = note
	end
end

-- an OK for something that happens later in play (a cutscene that played): after the block is
-- out it adds one line of its own, the first time only
function Health.seen(name: string, note: string?)
	local e = entry(name)
	if e.ok ~= nil then
		if e.ok == true and note ~= nil then
			e.note = note
		end
		return
	end
	e.ok = true
	e.note = note
	if Health.printed and not Health.quiet and Health.studio() then
		print(string.format("[BitLeveling] health (%s): %s OK  %s", Health.side, e.name, e.note or ""))
	end
end

function Health.fail(name: string, err: any)
	local e = entry(name)
	e.count += 1
	if e.ok == false then
		return
	end
	e.ok = false
	e.note = short(err)
	late(e)
end

function Health.run(name: string, fn: (...any) -> ...any, ...: any): (boolean, ...any)
	local res = table.pack(pcall(fn, ...))
	if res[1] then
		Health.ok(name)
	else
		Health.fail(name, res[2])
	end
	return table.unpack(res, 1, res.n)
end

function Health.entries(): { any }
	local out = {}
	for _, e in list do
		table.insert(out, { name = e.name, ok = e.ok, note = e.note, side = Health.side })
	end
	return out
end

function Health.get(name: string): any
	return byName[name]
end

-- (tests) start again
function Health.reset()
	table.clear(list)
	table.clear(byName)
	Health.printed = false
end

local function line(side: string, e: any): string
	local name = tostring(e.name)
	local dots = string.rep(".", math.max(2, 20 - #name))
	local state = if e.ok == false then "FAILED" elseif e.ok == true then "OK" else "NOT RUN"
	return string.format("  %-6s  %s %s %-7s %s", side, name, dots, state, tostring(e.note or ""))
end

function Health.block(others: { any }?): string
	local rows, okN, badN = {}, 0, 0
	local function add(side: string, e: any)
		if e.ok == false then
			badN += 1
		elseif e.ok == true then
			okN += 1
		end
		table.insert(rows, line(side, e))
	end
	for _, e in list do
		add(Health.side, e)
	end
	if type(others) == "table" then
		for _, e in others do
			if type(e) == "table" and type(e.name) == "string" then
				add(tostring(e.side or "server"), e)
			end
		end
	end
	local head = string.format("[BitLeveling] health: %d OK, %d FAILED", okN, badN)
	return head .. "\n" .. table.concat(rows, "\n")
end

-- the Studio plugin put INSIDE the place (dragged into the Explorer instead of the Plugins
-- folder: the play-test's Workspace.BitLevelingStudio): its path, or nil. It's known by its name,
-- or by its parts (a Main script, a Lib folder and the game's copy, LifeSimKit, side by side).
-- Two levels under the services a place keeps things in.
Health.PLUGIN_NAME = "BitLevelingStudio"
function Health.misplacedPlugin(dm: any?): string?
	local found: string? = nil
	pcall(function()
		local g = dm or game
		local function isPlugin(x: Instance): boolean
			if x.Name == Health.PLUGIN_NAME then
				return true
			end
			return x:FindFirstChild("Lib") ~= nil and x:FindFirstChild("Main") ~= nil and x:FindFirstChild("LifeSimKit") ~= nil
		end
		for _, name in { "Workspace", "ReplicatedStorage", "ServerStorage", "ServerScriptService", "StarterGui", "StarterPack", "StarterPlayer", "ReplicatedFirst", "Lighting" } do
			local okS, svc = pcall(function()
				return g:GetService(name)
			end)
			if okS and svc then
				for _, a in svc:GetChildren() do
					if isPlugin(a) then
						found = a:GetFullName()
						return
					end
					if a:IsA("Folder") or a:IsA("Model") then
						for _, b in a:GetChildren() do
							if isPlugin(b) then
								found = b:GetFullName()
								return
							end
						end
					end
				end
			end
		end
	end)
	return found
end
Health.PLUGIN_ADVICE = "the Studio plugin is inside the place: delete it from the Explorer and install it as a plugin (Plugins tab > Plugins Folder, put BitLevelingStudio.rbxmx there, restart Studio; see HOW_TO)"

-- print the block once (Studio only); later failures add a line each
function Health.print(others: { any }?)
	if Health.printed then
		return
	end
	Health.printed = true
	if Health.quiet or not Health.studio() then
		return
	end
	print(Health.block(others))
end

return Health
