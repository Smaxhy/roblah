--[[
	THE HEADLESS PLAYER SEES WHAT A PLAYER SEES (Engine/Sim cardView; tests/variety_lib answers
	with it, because building the whole screen for every card is most of a long test's time).
		lune run tests/card_view_check [lives a side]
	The same lives are lived twice, once answering off the whole screen (Sim:view), once off the
	card alone (Sim:cardView). Every card, every choice and the life at the end must be the same.
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local V = require("./variety_lib")
local N = tonumber(process.args[1]) or 1 -- (one life a side keeps the whole screen tested; ask for more to be surer)

local function live(whole: boolean): (string, { string }, number, number)
	local ctx = V.boot()
	local sim = ctx.sim
	if whole then
		sim.cardView = sim.view
	end
	local took, choose = {}, sim.choose
	sim.choose = function(self: any, life: any, i: number, a: any)
		table.insert(took, string.format("%d %s #%d %s", life.age, tostring(life.pending), i, tostring(a)))
		return choose(self, life, i, a)
	end
	local ends = {}
	local t0 = os.clock()
	for i = 1, N do
		-- (a duel throws its own dice, off math.random and not off the life's: the same ones for both sides)
		math.randomseed(700 + i * 37)
		local life = V.startLife(ctx, V.newProfile("Yoon"), 700 + i * 37, {})
		V.playLife(ctx, life, 70 + i, { maxAge = 90, people = true })
		-- (the key order of a table isn't the life's: sort it)
		local function plain(x: any): string
			if type(x) ~= "table" then
				return tostring(x)
			end
			local ks = {}
			for k in x do
				-- (a person's build is worked out from who they are whenever a screen first asks)
				-- (and so is a friend's gift, always the same one: Bonds.giftOf)
				if not ((k == "build" and x.prof) or (k == "bnG" and x.first)) then
					table.insert(ks, k)
				end
			end
			table.sort(ks, function(a, b)
				return tostring(a) < tostring(b)
			end)
			local out = {}
			for _, k in ks do
				table.insert(out, tostring(k) .. "=" .. plain(x[k]))
			end
			return "{" .. table.concat(out, ",") .. "}"
		end
		table.insert(ends, (string.gsub(plain(serde.decode("json", serde.encode("json", life))), "viewSeq=%d+", "")))
	end
	return table.concat(ends, "\n"), took, os.clock() - t0, #took
end
local endA, tookA, tA = live(true)
local endB, tookB, tB = live(false)
local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		fails += 1
		print("        " .. string.sub(tostring(detail), 1, 400))
	end
end
local at = nil
for i = 1, math.max(#tookA, #tookB) do
	if tookA[i] ~= tookB[i] then
		at = string.format("answer %d: %s / %s", i, tostring(tookA[i]), tostring(tookB[i]))
		break
	end
end
check(at == nil and #tookA > 50 * N, string.format("%d lives, %d answers: the same card and the same choice every time", N, #tookA), at)
local diff = 1
while diff <= #endA and string.sub(endA, diff, diff) == string.sub(endB, diff, diff) do
	diff += 1
end
check(endA == endB, "and the same lives at the end, to the last number", string.sub(endA, math.max(1, diff - 80), diff + 80) .. " / " .. string.sub(endB, math.max(1, diff - 80), diff + 80))
print(string.format("  ..    off the whole screen %.0fs, off the card %.0fs", tA, tB))
process.exit(if fails > 0 then 1 else 0)
