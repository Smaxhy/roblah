--[[
	THE MOUNT KEY (Hunter/Rides, Hunter/Controls "mount"): one key gets on your best ride or off it.
		lune run tests/rides_check
	Exit code 1 on any failure.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local Loader = require("./loader")
process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local sim = Engine.new(pack)
local Rides = Loader.require(root.Hunter.Rides)
local Controls = Loader.require(root.Hunter.Controls)

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

-- the key
local mount, help = Controls.byId.mount, Controls.byId.help
check(mount ~= nil and mount.key == "H" and mount.group == "Moving" and mount.name == "Mount / ride", "Mount / ride is an action on H")
local seen, clash = {}, nil
for _, a in Controls.ACTIONS do
	if seen[a.key] and not Controls.shareOk(a.id, seen[a.key]) then
		clash = a.id .. " and " .. seen[a.key]
	end
	seen[a.key] = a.id
end
check(clash == nil and help.key ~= "H", "no two default keys clash (Help moved off H)", clash)
local old = Controls.sanitize({ keys = { help = "H", sprint = "LeftControl" } })
check(old.keys.mount == "H" and old.keys.help == help.key, "keys saved before the Mount key: H is the ride's, Help moves to its new key", old.keys.help)
local own = Controls.sanitize({ keys = { help = "H", mount = "M" } })
check(own.keys.mount == "M" and own.keys.help == "H", "a player who chose their own keys keeps them")

-- the rides
local life = sim:newLife({ seed = 31, difficulty = "normal" })
life.age = 30
life.gear, life.stash = {}, {}
local none = Rides.toggle(sim, life)
check(none.ok == false and none.riding == false and string.find(none.toast, "Pick one here", 1, true) ~= nil, "no ride owned: the toast says where to get one", none.toast)
table.insert(life.stash, "gw_ride_bike")
table.insert(life.stash, "gw_ride_raid_bike")
local list = Rides.owned(sim, life)
check(#list == 2 and list[1].id == "gw_ride_raid_bike" and list[1].speed > list[2].speed, "the rides owned, fastest first")
local on = Rides.toggle(sim, life)
check(on.ok and on.riding and life.gear.ride == "gw_ride_raid_bike" and not table.find(life.stash, "gw_ride_raid_bike") and string.find(on.toast, "Raid Motorbike", 1, true) ~= nil, "one press: on the best ride you own", on.toast)
local off = Rides.toggle(sim, life)
check(off.ok and not off.riding and life.gear.ride == nil and table.find(life.stash, "gw_ride_raid_bike") ~= nil, "again: put away, and it is still yours", off.toast)
life.gear.ride = "gw_ride_bike"
table.remove(life.stash, table.find(life.stash, "gw_ride_bike"))
local swap = Rides.toggle(sim, life)
check(swap.riding and life.gear.ride == "gw_ride_raid_bike" and table.find(life.stash, "gw_ride_bike") ~= nil and #life.stash == 1, "on a slower one: swapped for the best, the slower one kept")
life.age = 12
life.gear.ride = nil
life.stash = { "gw_ride_raid_bike", "gw_ride_bike" }
local kid = Rides.toggle(sim, life)
check(kid.riding and life.gear.ride == "gw_ride_bike", "a child rides what a child may: the bicycle, not the motorbike")

-- wired up
local server = fs.readFile("src/server/HunterLive/init.luau")
local client = fs.readFile("src/client/HunterLive.luau")
local hud = fs.readFile("src/client/UI/CombatHud.luau")
check(string.find(server, "function handlers.hwMount", 1, true) ~= nil and string.find(client, 'call("hwMount")', 1, true) ~= nil and string.find(hud, '"mount"', 1, true) ~= nil, "the server answers it, the key calls it, and the dock has a RIDE button")

print(if fails == 0 then "\nrides_check: the Mount key holds." else string.format("\nrides_check: %d failed", fails))
process.exit(if fails == 0 then 0 else 1)
