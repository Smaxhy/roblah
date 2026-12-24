--[[
	THE START, BEFORE THE APP: your save is asked for while the loading screen is up, so the title
	knows who you are the moment it opens, and the loading screen can dress your own character.

		Boot.begin()          -- ask (once; returns at once). It keeps asking until there's an answer
		Boot.hello            -- the answer, once it's here
		Boot.take(max?)       -- waits up to `max` seconds for it (0: only looks) -> the answer or nil;
		                      -- it's handed out once: the app keeps it from there
		Boot.said             -- why it isn't here yet, in words for a screen
		Boot.remote(max?)     -- the Request remote, or nil: never waits for good
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(script.Parent:WaitForChild("Net")) :: any

local Boot: any = { hello = nil, asked = false, said = "Finding your save" }

function Boot.remote(max: number?): any
	local by = os.clock() + (max or 10)
	local at: any = ReplicatedStorage
	for _, name in { "LifeSim", "Remotes", "Request" } do
		local child = at:FindFirstChild(name)
		while not child and os.clock() < by do
			task.wait(0.1)
			child = at:FindFirstChild(name)
		end
		if not child then
			return nil
		end
		at = child
	end
	return at
end

function Boot.begin()
	if Boot.asked then
		return
	end
	Boot.asked = true
	task.spawn(function()
		while Boot.hello == nil and Boot.asked do
			local remote = Boot.remote(10)
			if remote then
				local ok, res = pcall(Net.ask, remote, "hello", nil)
				if ok and type(res) == "table" and res.ok then
					if Boot.asked then
						Boot.hello = res
					end
					return
				end
				Boot.said = if ok and type(res) == "table" and type(res.error) == "string" then res.error else Net.SLOW
			else
				Boot.said = "Waiting for the server"
			end
			task.wait(1.5)
		end
	end)
end

function Boot.take(max: number?): any
	local by = os.clock() + (max or 0)
	while Boot.asked and Boot.hello == nil and os.clock() < by do
		task.wait()
	end
	local h = Boot.hello
	if h then
		Boot.hello, Boot.asked = nil, false
	end
	return h
end

return Boot
