--!nocheck
--[[
	ONE BROKEN SYSTEM (BitLeveling): whichever of the server's systems fails to start, the game still
	loads: a new life can be begun, it grows older, and the screens' calls are answered. (The live city's
	start had no net under it once: what answers the players is set up after it, so one error there kept
	everybody on the loading screen.)
	  lune run tests/one_broken_check
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

-- (all of these at once: none of them may take the rest down)
local BROKEN = {
	["live city"] = "HunterLive", ["world events"] = "WorldEvents", opening = "Opening", guide = "Guide", codes = "Codes", journey = "HunterJourney",
	city = "City", crews = "Crews", surnames = "Surnames", admin = "Admin", store = "Store", battles = "Battles", duels = "Duels",
}
local h = Rig.boot("pc", { seed = 3 })
local reached = false
Rig.run(h, function()
	for _, name in BROKEN do
		h.require(h.serverRoot[name]).install = function(S)
			h.S = S -- (the rig's own way to the server's state)
			error("broken on purpose")
		end
	end
	local okStart, errStart = pcall(h.startApp)
	check(okStart, "the app starts", errStart)
	pcall(h.dismissDaily)
	local Health = h.S and h.S.Health
	local silent = {}
	for name in BROKEN do
		local e = Health and Health.get(name)
		if not (e and e.ok == false) then
			table.insert(silent, name .. " (" .. tostring(e and e.ok) .. ")")
		end
	end
	check(#silent == 0, "the server knows which didn't start", table.concat(silent, ", "))
	local hello = h.call("hello", { openingFinished = true })
	check(type(hello) == "table" and hello.ok ~= false, "the first screen is answered", type(hello) == "table" and hello.error or hello)
	local born = h.call("newLife", { confirm = true })
	check(type(born) == "table" and born.ok ~= false and born.life ~= nil, "a life can be begun", type(born) == "table" and born.error or born)
	local a0 = born and born.life and born.life.age or 0
	local life, why = nil, nil
	for _ = 1, 12 do
		for _, session in h.S.sessions do
			local l = session.profile.Data.life
			if l then
				l.pending = nil
			end
		end
		local r = h.call("ageUp")
		life, why = type(r) == "table" and r.life, type(r) == "table" and r.error or nil
		if life and life.age > a0 then
			break
		end
	end
	check(life and life.age > a0, "and it grows older", why or (life and life.age))
	reached = true
end, nil, 300)
check(reached, "the game got that far")
for k, e in h.errors or {} do
	if k <= 14 then
		print("  (error) " .. string.sub(tostring(e), 1, 220))
	end
end
print(string.format("one_broken_check: %d FAILED", fails))
if fails > 0 then
	process.exit(1)
end
