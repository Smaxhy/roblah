--[[
	THE DAY'S REWARD IS SEEN, on the real server and client. The server paid a login reward every day and the
	game never showed it: its window was skipped for a game with a title. A returning player, six days in a
	row behind them: after PLAY, with the life screen clear, the window comes by itself, names everything that
	was paid, and the seventh day gives a piece of clothing they did not have. Then the days after it.
		lune run tests/daily_reward_check [phone] [look FILE]     (look: a dump of the window, for a picture)
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local Loader = require("./loader")
States.pack = "BitLeveling"
local DEVICE = if process.args[1] == "phone" then "phone" else "pc"
local LOOK = nil
for i, a in process.args do
	if a == "look" then LOOK = process.args[i + 1] end
end
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local fails, finished, dump = 0, false, nil
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end
-- the save they come back with: they've seen the opening, and yesterday was their sixth day
local TODAY = math.floor(Loader.globals.os.time() / 86400)
local Store = Loader.overrides["src/server/ProfileStore.luau"]
local fresh = Store.New
Store.New = function(name, template)
	local t = table.clone(template)
	t.flags = table.clone(t.flags or {})
	t.flags.seenIntro = true
	t.daily = { lastDay = TODAY - 1, streak = 6 }
	return fresh(name, t)
end

local function run()
	-- (every step up to the life's first card; the pictures after it have a clean-up that would collect it)
	local early, seen = false, false
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		if s.name == "tutorial" then
			break
		end
		pcall(s.run, h)
		early = early or h.has("Daily")
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	-- the first card is answered; nothing else is pressed until the window is there
	for _ = 1, 60 do
		if h.has("Daily") then
			seen = true
			break
		end
		early = early or (h.has("Daily") and h.has("EventCard"))
		if h.state.life.pending ~= nil then
			h.clearPending()
		end
		h.wait(0.25)
	end
	local S, me, session = h.S, nil, nil
	for p, s in h.S.sessions do
		me, session = p, s
	end
	local data = session.profile.Data
	h.wait(0.8)
	check(seen and h.has("Daily"), "after PLAY, with the life screen clear, the day's reward comes by itself")
	check(not early, "it never lay over a card")
	local function says(text: string): boolean
		return h.findText(text) ~= nil
	end
	check(says("7 DAYS IN A ROW") and says("+4 MANA") and says("+1 NAME ROLL") and says("+10 CRYSTALS"), "it says how many days, and every number that was paid")
	local lit = h.find("Day7")
	check(lit ~= nil and h.has("Day1"), "all seven days are there")
	check(data.daily.streak == 7 and data.daily.lastDay == TODAY, "the save counts the day once")
	-- the prize: a piece of clothing, by its name, theirs from now on
	local prize = h.find("Prize")
	check(prize ~= nil, "the seventh day has a prize")
	local Unlocks = h.require(h.sharedRoot.Hunter.Unlocks)
	local Looks = h.require(h.sharedRoot.Hunter.Looks)
	local named = nil
	for _, field in Unlocks.FIELDS do
		for _, d in Looks[Looks.FIELDS[field]] or {} do
			if type(d.name) == "string" and not Unlocks.rule(field, d.id).free and Unlocks.owns(data.cosmetics, field, d.id) and says(d.name) then
				named = d.name
			end
		end
	end
	check(named ~= nil, "it is a piece they own now, called by its name", named)
	if LOOK then
		dump = (Rig.dump(h, "daily", "daily_reward_check"))
	end
	h.press("Collect")
	h.wait(0.8)
	check(not h.has("Daily"), "COLLECT closes it")
	h.wait(6)
	check(not h.has("Daily"), "and it doesn't come again")
	-- ── the server, day by day ──
	local hello = S.handlers.hello
	local mana, rolls = data.glow, data.rolls
	local again = hello(me, session).daily
	check(again and again.streak == 7 and data.glow == mana and data.rolls == rolls, "asked twice in one visit, it says the same and pays once")
	session.daily = nil
	check(hello(me, session).daily == nil and data.glow == mana, "a second visit the same day pays nothing")
	local function dayAfter(gap: number): any
		data.daily.lastDay = TODAY - gap
		return hello(me, session).daily
	end
	local d = dayAfter(1)
	check(d and d.streak == 8 and d.day == 1 and d.prize == nil and data.glow == mana + d.glow and data.rolls == rolls + d.rolls, "day 8 starts the next week, and pays what it says")
	check(dayAfter(3).streak == 1, "a missed day starts again at one")
	-- week after week: never the same piece twice, and something when they have them all
	local had, weeks, last = {}, 0, nil
	for _ = 1, 400 do
		data.daily.streak = 6
		local w = dayAfter(1)
		last = w.prize
		if not last or not last.field then
			break
		end
		weeks += 1
		local key = last.field .. ":" .. tostring(last.id)
		if had[key] then
			check(false, "a piece came twice", key)
			break
		end
		had[key] = true
	end
	check(weeks >= 20 and last ~= nil and last.rolls == 3, string.format("%d weeks of pieces, no piece twice, and name rolls once they have them all", weeks), last and last.name)
	finished = true
end
Rig.run(h, function()
	local ok, err = pcall(run)
	if not ok then
		check(false, "the check ran to its end", err)
	end
end)
if dump and LOOK then
	fs.writeFile(LOOK, dump)
end
print(string.format("\ndaily_reward_check: %s", if fails == 0 and finished then "OK" else fails .. " FAILED"))
process.exit(if fails == 0 and finished then 0 else 1)
