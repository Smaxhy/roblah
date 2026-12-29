--[[
	Lists everything a BitLeveling session could see or hear from the old game the kit shipped
	(the City pack, Undermere, the other kit games), file:line, and what keeps each one out.
	The checks themselves are in tools/audit/oldgame.luau; tests/no_old_models_check runs them
	and a real session.

		lune run tools/audit/old_models              everything (ok and BAD)
		lune run tools/audit/old_models -- --bad     only what isn't kept out
	Exit 1 when anything is BAD. Run from the repo root.
]]

local process = require("@lune/process")
local Loader = require("../../tests/loader")
local Audit = require("./oldgame")

local onlyBad = table.find(process.args, "--bad") ~= nil

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.require(shared.Config).pack = "BitLeveling"
local pack = Loader.require(shared.Pack)

local assets, allowed = Audit.assets()
local n = 0
for _ in allowed do
	n += 1
end
local bad = Audit.report({
	{ title = "1. CODE THAT NAMES AN OLD GAME'S MODULE", list = Audit.code() },
	{ title = "2. SHARED ENGINE CONTENT MADE FOR THE CITY, CHECKED ON THE BITLEVELING PACK", list = Audit.pack(pack, Loader, shared) },
	{ title = string.format("3. ASSET IDS (%d known, from %d sources)", n, (function()
		local c = 0
		for _ in Audit.ASSET_SOURCES do
			c += 1
		end
		return c
	end)()), list = assets },
}, onlyBad)
print(string.format("\nold game in a BitLeveling session: %d BAD", bad))
process.exit(if bad > 0 then 1 else 0)
