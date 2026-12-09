--[[
	THE LIVE CITY'S NEWS LINES (server/HunterLive/Broadcasts.luau, used by HunterLive/init at every
	stage of a Gate): pools for every stage, picked by rank, kind of place, the world's mode and a
	Red Gate or a spreading break; never the same line twice in a row; every line filled in,
	short, and kind to read.
		lune run tests/broadcasts_check
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local Loader = require("./loader")

local server = Loader.preload(Loader.node("src/server", "Server", nil))
local B = Loader.require(server.HunterLive.Broadcasts)

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil and tostring(detail) ~= "" then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local function lcg(seed: number): () -> number
	local s = seed % 2147483647 + 1
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local STAGES = { "appeared", "discovered", "police", "reading", "raid", "red", "break", "relief" }
local KINDS = { "street", "plaza", "station", "park", "riverside", "residential", "industrial", "construction", "parking", "rooftop" }
local rand = lcg(3)

print("1. a pool for every stage")
do
	local thin = {}
	for _, st in STAGES do
		local P = B.POOLS[st]
		local n = 0
		for _, v in P or {} do
			if type(v) == "table" then
				for _, x in v do
					n += if type(x) == "table" then #x else 1
				end
			end
		end
		if not P or #(P.any or {}) < 3 or n < 6 then
			table.insert(thin, st .. " " .. n)
		end
	end
	check(#thin == 0, "every stage has three or more lines for any Gate, and more for its rank, place, mode, Red Gate or break", table.concat(thin, ", "))
end

print("2. never twice in a row; chosen by what's going on")
do
	B.reset()
	local repeats, distinct = 0, {}
	for _, st in STAGES do
		local lastLine = nil
		distinct[st] = {}
		for i = 1, 200 do
			local ctx = { place = "the central plaza", rank = (i % 6) + 1, kind = KINDS[(i % #KINDS) + 1], mode = if i % 3 == 0 then "crisis" else "normal", red = i % 5 == 0, broke = i % 4 == 0 }
			local l = B.line(st, ctx, rand)
			-- (the same template twice; the rank or place filled in differently doesn't count)
			local key = string.gsub(string.gsub(l, "[EDCBAS]%-rank", "X"), "an X", "a X")
			if key == lastLine then
				repeats += 1
			end
			lastLine = key
			distinct[st][key] = true
		end
	end
	local few = {}
	for _, st in STAGES do
		local n = 0
		for _ in distinct[st] do
			n += 1
		end
		if n < 6 then
			table.insert(few, st .. " " .. n)
		end
	end
	check(repeats == 0, "no stage says the same line twice in a row (1,600 lines)", repeats)
	check(#few == 0, "and each stage says six or more different things", table.concat(few, ", "))
	-- what's going on steers it
	local function seen(st: string, ctx: any, pat: string): boolean
		for _ = 1, 120 do
			if string.find(B.line(st, ctx, rand), pat, 1, true) then
				return true
			end
		end
		return false
	end
	local base = { place = "5th St in Hillside", rank = 3, kind = "street", mode = "normal" }
	local function with(t: any): any
		local c = table.clone(base)
		for k, v in t do
			c[k] = v
		end
		return c
	end
	check(seen("appeared", with({ kind = "rooftop", place = "a rooftop in Hillside" }), "Look up!") and not seen("appeared", base, "Look up!"), "the kind of place: a Gate on a roof is news of its own (and only there)")
	check(seen("reading", with({ rank = 6 }), "top guilds") and not seen("reading", with({ rank = 1 }), "top guilds") and seen("reading", with({ rank = 1 }), "small team"), "the rank: an S-rank reading calls in the top guilds; an E-rank, a small team")
	check(seen("break", with({ mode = "crisis" }), "stretched thin") and not seen("break", base, "stretched thin"), "the mode: High-Danger has lines of its own")
	check(seen("red", with({ red = true }), "the moment the raid stepped in") and seen("break", with({ broke = true }), "spreading") and not seen("break", base, "spreading"), "a Red Gate, a spreading break: their own lines")
end

print("3. every line filled in, short and kind")
do
	local bad, long = {}, {}
	local BANNED = { "kill", "blood", "dead", "death", "die", "dies", "corpse", "gore", "murder", "hell", "damn", "beer", "wine", "drunk", "bet", "casino" }
	for _, st in STAGES do
		for r = 1, 6 do
			for _, k in KINDS do
				for _, mode in { "normal", "crisis" } do
					for _, flag in { false, true } do
						for _, t in B.pool(st, { rank = r, kind = k, mode = mode, red = flag, broke = flag }) do
							local l = B.line(st, { place = "the north end of the Grand Bridge", rank = r, kind = k, mode = mode, red = flag, broke = flag }, rand)
							if string.find(l, "[{}]") or not string.find(l, "the north end of the Grand Bridge", 1, true) then
								table.insert(bad, l)
							end
							if #l > 130 then
								table.insert(long, l)
							end
							local low = string.lower(t.text)
							for _, w in BANNED do
								if string.find(low, "%f[%a]" .. w .. "%f[%A]") then
									table.insert(bad, "banned word: " .. t.text)
								end
							end
						end
					end
				end
			end
		end
	end
	check(#bad == 0, "every line names the place and leaves nothing unfilled; no gore, nothing grim", bad[1])
	check(#long == 0, "every line fits the news screen (130 letters at most, with a long place name)", long[1])
	B.reset()
	local e = B.line("reading", { place = "X", rank = 1, kind = "street" }, function()
		return 0.25
	end)
	local found = {}
	for r = 1, 6 do
		for _ = 1, 30 do
			local l = B.line("raid", { place = "X", rank = r }, rand)
			if string.find(l, "an? [EDCBAS]%-rank") then
				found[r] = string.match(l, "an? [EDCBAS]%-rank")
			end
		end
	end
	check(type(e) == "string" and found[1] == "an E-rank" and found[3] == "a C-rank" and found[6] == "an S-rank", "it reads right: an E-rank, a C-rank, an S-rank", tostring(found[1]) .. " / " .. tostring(found[3]) .. " / " .. tostring(found[6]))
end

print("4. the live city says them")
do
	local src = fs.readFile("src/server/HunterLive/init.luau")
	local fixed = { "A Gate has opened at %s.\"", "police are on their way.\"", "Cordon up at %s.", "Raid rights are being assigned.", "A raid team is going into the %s Gate", "has turned RED. The raid team is sealed inside.", "monsters are in the streets.\", inc.label", "Hunters have arrived at the break at %s." }
	local still = {}
	for _, f in fixed do
		if string.find(src, f, 1, true) then
			table.insert(still, f)
		end
	end
	local uses = 0
	for _ in string.gmatch(src, "says%(inc, \"%a+\"%)") do
		uses += 1
	end
	check(#still == 0 and uses >= 8, string.format("HunterLive/init asks Broadcasts at every stage (%d stages), and no stage's line is fixed any more", uses), table.concat(still, " | "))
end

print(if failures == 0 then "\nbroadcasts_check: all held" else "\nbroadcasts_check: " .. failures .. " FAILED")
if failures > 0 then
	process.exit(1)
end
