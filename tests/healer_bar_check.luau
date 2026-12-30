--[[
	A HEALER WHO NEVER TOUCHED THEIR BAR CAN HEAL (BitLeveling): lune run tests/healer_bar_check

	The bar a Hunter starts with (Abilities.resolveBar) puts the moves of their own path first. An Exorcist's
	three took Q, E and R, and nobody was healed. For every class, path, rank and class upgrade: Q, E, R, T and G
	each have a move, and a Healer has a heal on Q, E or R (or the moves of a crown, whose rule heals).
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local Loader = require("./loader")
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))

local bad = 0
local function check(ok: any, what: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or not detail then "" else ": " .. tostring(detail)))
	bad += if ok then 0 else 1
end

local Abilities = Loader.require(shared.Hunter.Abilities)
local Sub = Loader.require(shared.Hunter.Subclasses)

local empty, bare, seen = {}, {}, 0
for _, class in Abilities.CLASSES do
	local paths = { "" }
	for _, d in Sub.list do
		if d.class == class then
			table.insert(paths, d.id)
		end
	end
	check(#paths >= 4, class .. " has its paths", tostring(#paths - 1))
	for _, path in paths do
		for rank = 1, 6 do
			for up = 0, if rank == 6 and path ~= "" then 3 else 0 do
				for _, crown in { false, true } do
					if crown and up == 0 then
						continue
					end
					local has: { [string]: boolean } = {}
					if path ~= "" then
						has["@sub_" .. path] = true
					end
					for u = 1, up do
						has["@up" .. u] = true
					end
					if crown then
						has["@crown_" .. path] = true
					end
					local bar = Abilities.resolveBar(class, nil, has, rank)
					local who = string.format("%s/%s rank %d up %d%s", class, path, rank, up, if crown then " crowned" else "")
					seen += 1
					local heals = false
					for _, slot in { "Q", "E", "R", "T", "G" } do
						local ab = bar[slot] and Abilities.byId[bar[slot]]
						if not ab then
							table.insert(empty, who .. " " .. slot)
						elseif (ab.heal or string.sub(tostring(ab.play), 1, 6) == "reign_") and slot ~= "T" and slot ~= "G" then
							-- (a Healer's crown heals by what it is: Dawn's sun, Bloom's roots, Choir's song)
							heals = true
						end
					end
					if class == "healer" and not heals then
						table.insert(bare, string.format("%s (Q %s, E %s, R %s)", who, tostring(bar.Q), tostring(bar.E), tostring(bar.R)))
					end
				end
			end
		end
	end
end
check(seen > 150 and #empty == 0, seen .. " bars nobody has touched: a move on every key", table.concat(empty, ", ", 1, math.min(#empty, 8)))
check(#bare == 0, "a Healer's own bar always has a heal on Q, E or R", table.concat(bare, "; ", 1, math.min(#bare, 8)))
print(if bad == 0 then "healer_bar_check: all good" else "healer_bar_check: " .. bad .. " FAILED")
process.exit(if bad == 0 then 0 else 1)
