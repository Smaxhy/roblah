--[[
	AN ULTIMATE IS THE BIG ONE (the owner, Dec 25: "Buff ultimates also by alot aoe size and more"):
	next to the biggest ordinary move of its own class and tier it covers more floor and lands far harder.
		lune run tests/ult_size_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
Loader.globals = { Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, game = { GetService = function()
	error("none")
end } }
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local A = Loader.require(shared.Hunter.Abilities)
local Npc = Loader.require(shared.Hunter.NpcHunter)
local fails = 0
local function check(ok: any, what: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		fails += 1
	end
end
local function median(t: { number }): number
	table.sort(t)
	return t[math.max(1, math.ceil(#t / 2))] or 0
end
local function worth(ab: any): number
	local m = ab.mult or 0
	return if ab.play then m elseif ab.kind == "zone" then m * ab.duration / ab.tick elseif ab.kind == "construct" then m * ab.duration / 0.9 else m
end
for tier = 4, 6 do
	local r, g, wr, wg = {}, {}, {}, {}
	for _, ab in A.list do
		if ab.tier == tier and (ab.kind == "aoe" or ab.kind == "zone") and ab.radius and (ab.mult or 0) > 0 then
			table.insert(if ab.slot == "G" then g else r, ab.radius)
			if ab.slot == "G" or ab.slot == "R" then
				table.insert(if ab.slot == "G" then wg else wr, worth(ab))
			end
		end
	end
	local a, b, c, d = median(r), median(g), median(wr), median(wg)
	check(b >= a * 1.7, string.format("%s: an ultimate's area is %.0f studs, an ordinary move's %.0f", A.TIER_LETTER[tier], b, a))
	check(d >= c * 2.1, string.format("%s: it does %.1f of a blow, a power move %.1f", A.TIER_LETTER[tier], d, c))
end
do
	local far, odd = {}, {}
	for _, ab in A.list do
		if ab.slot == "G" then
			if (ab.radius or 0) > 125 then
				table.insert(far, ab.id .. " " .. ab.radius)
			end
			if Npc.strength(ab, "G") > 3.6 then
				table.insert(odd, ab.id)
			end
		end
	end
	check(#far == 0, "none of them covers a whole city", table.concat(far, ", "))
	check(#odd == 0, "a computer-run Hunter's ultimate is what it was", table.concat(odd, ", "))
end
print(string.format("%d FAILED", fails))
process.exit(if fails > 0 then 1 else 0)
