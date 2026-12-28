--[[
	A SETTING WORKS THE MOMENT IT IS PRESSED (App's actions.setSetting), on the real server and client:
		lune run tests/settings_check
	  - with a slow answer, with none, and when the server says no: it is on already, and said once if it wasn't saved
	  - three quick presses end on the last one, whichever answer comes last
	  - what isn't a number is never kept as a volume (a store can't hold it, and the whole save would fail)
]]
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local h = Rig.boot("pc1366", { pack = "BitLeveling" })
local task = h.vtask -- (the test stand's own clock)
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	fails += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

local why: any = nil
Rig.run(h, function()
	local _, e = pcall(function()
	for _, s in States.list do
		if States.forPack(s, "BitLeveling") then
			pcall(h.dismissDaily)
			pcall(s.run, h)
			h.wait(s.settle or 0.6)
			if s.name == "hud" then
				break
			end
		end
	end
	h.wait(1)
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local kept = function()
		return S.sessions[me].profile.Data.settings
	end
	local Kit, Motion = h.ui("Kit"), h.ui("Motion")
	local real = S.handlers.setSetting
	local function said(): number
		local n = 0
		for _, d in h.gui:GetDescendants() do
			if d:IsA("TextLabel") and string.find(d.Text, "Not saved", 1, true) then
				n += 1
			end
		end
		return n
	end

	print("a slow answer")
	S.handlers.setSetting = function(...)
		task.wait(3)
		return real(...)
	end
	task.spawn(h.actions.setSetting, "effects", false)
	h.wait(0.1)
	check(Kit.effects == false, "off at once, long before the answer", Kit.effects)
	h.wait(4)
	check(kept().effects == false and Kit.effects == false, "and saved when it comes")
	check(said() == 0, "nothing is said about it")

	print("three quick presses")
	local n = 0
	S.handlers.setSetting = function(...)
		n += 1
		local out = real(...)
		local copy = { ok = out.ok, meta = { settings = table.clone(out.meta.settings) } }
		for k, v in out.meta do
			copy.meta[k] = copy.meta[k] or v
		end
		task.wait(3 - n) -- (the first press's answer comes last)
		return copy
	end
	for _, v in { "reduced", "full", "reduced" } do
		task.spawn(h.actions.setSetting, "motion", v)
		h.wait(0.05)
	end
	check(Motion.level == "reduced", "the last one counts", Motion.level)
	local turned = false
	for _ = 1, 16 do
		h.wait(0.25)
		turned = turned or Motion.level ~= "reduced"
	end
	check(not turned, "and no older answer turns it back, not even for a moment")

	print("no")
	S.handlers.setSetting = function()
		return { ok = false, error = "Bad request." }
	end
	h.actions.setSetting("effects", true)
	h.wait(0.3)
	check(Kit.effects == true, "it works here all the same", Kit.effects)
	check(said() == 1, "and says once that it isn't saved", said())
	h.actions.setSetting("effects", false)
	h.actions.setSetting("effects", true)
	h.wait(0.3)
	check(said() <= 1, "not again with every press", said())
	S.handlers.setSetting = real

	print("not a number")
	local before = kept().musicVolume
	local res = real(me, S.sessions[me], { key = "musicVolume", value = 0 / 0 })
	local after = kept().musicVolume
	check(after == before and after == after, "is not kept as a volume", after)
	check(type(res) == "table", "and answered")
	finished = true
	end)
	why = e
end, nil, 600)
check(finished, "it ran to its end", why)
print(if fails == 0 then "settings_check: all ok" else "settings_check: " .. fails .. " FAILED")
if fails > 0 then
	require("@lune/process").exit(1)
end
