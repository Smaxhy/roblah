--[[
	THE NAMES OVER A GUILD'S PEOPLE (client/GuildTags): never one over another, and who is with you
	at a glance.
		lune run tests/guild_tags_check
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Stage = require("./stage_env")
local env = Stage.new({ device = "laptop" })
local Theme = env.load("UI", "Theme")
Theme.apply({ style = "hunter" })
local Tags = env.load("GuildTags")
local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil and not ok then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end

print("1. where they go")
local function touching(list: { any }, at: { any }): number
	local n = 0
	for i, a in list do
		for j = i + 1, #list do
			local b = list[j]
			if at[i].show and at[j].show and math.abs(a.x - b.x) < (a.w + b.w) / 2 and a.y - at[i].up > b.y - at[j].up - b.h and a.y - at[i].up - a.h < b.y - at[j].up then
				n += 1
			end
		end
	end
	return n
end
do
	-- (the picture of the war: Chanwoo Do nearer, Siwoo Ahn behind him, 14 pixels apart)
	local two = { { x = 530, y = 330, w = 90, h = 40, d = 12 }, { x = 524, y = 316, w = 90, h = 40, d = 20 } }
	local at = Tags.layout(two)
	check(at[1].up == 0 and at[1].show and at[2].show and at[2].up == 26, "of two that touch, the nearer stays and the one behind goes up just over it", at[2].up)
	check(touching(two, at) == 0, "and they don't touch any more")
	local apart = Tags.layout({ { x = 100, y = 300, w = 90, h = 40, d = 12 }, { x = 300, y = 300, w = 90, h = 40, d = 30 } })
	check(apart[1].up == 0 and apart[2].up == 0, "two apart stay where they are")
	local four = {}
	for i = 1, 4 do
		four[i] = { x = 400 + i, y = 300 + i, w = 90, h = 40, d = i }
	end
	local r = Tags.layout(four)
	check(r[1].show and r[1].up == 0 and r[2].show and not r[4].show and touching(four, r) == 0, "four in one spot: the nearest two are read, the others left out")
	local edge = { { x = 0, y = 100, w = 90, h = 40, d = 1 }, { x = 0, y = 100, w = 90, h = 40, d = 2, shown = false } }
	check(not Tags.layout(edge)[2].show, "one that was left out needs a little more room to come back (no flicker)")
	-- a crowd, every way round
	local bad, shown, all = 0, 0, 0
	local seed = 11
	local function rand(): number
		seed = seed * 48271 % 2147483647
		return seed / 2147483647
	end
	for _ = 1, 200 do
		local crowd = {}
		for i = 1, 14 do
			crowd[i] = { x = rand() * 900, y = 200 + rand() * 250, w = 60 + rand() * 90, h = 40, d = 5 + rand() * 60 }
		end
		local c = Tags.layout(crowd)
		bad += touching(crowd, c)
		for i in crowd do
			all += 1
			shown += if c[i].show then 1 else 0
		end
	end
	check(bad == 0 and shown / all > 0.8, string.format("in 200 crowds of fourteen nobody's name is over another's, and %d%% of them can be read", math.floor(shown / all * 100)), bad)
end

print("2. whose side they are on")
do
	local me = env.attributes -- (what the player carries)
	local function body(a: any): any
		local m = roblox.Instance.new("Model")
		for k, v in a do
			m:SetAttribute(k, v)
		end
		return m
	end
	local blue, red = Theme.tint.blue, Theme.tint.red
	me.War = 3
	me.WarSide = "a"
	check(Tags.colorOf(body({ War = 3, WarSide = "a" })) == blue, "your side of a war is blue")
	check(Tags.colorOf(body({ War = 3, WarSide = "b", Hostile = true })) == red, "theirs is red")
	me.WarSide = "b"
	check(Tags.colorOf(body({ War = 3, WarSide = "b", Hostile = true })) == blue and Tags.colorOf(body({ War = 3, WarSide = "a" })) == red, "the same war from the other side is the other way round")
	me.War = nil
	me.WarSide = nil
	check(Tags.colorOf(body({ War = 3, WarSide = "b", Hostile = true })) == nil, "a war that isn't yours has no side for you")
	check(Tags.colorOf(body({ Hostile = true })) == red, "somebody who hunts you is red")
	me.HouseGuild = "ironvale"
	check(Tags.colorOf(body({ Guild = "ironvale" })) == blue and Tags.colorOf(body({ Guild = "skyforge" })) == nil, "the people of your own guild are blue, any other guild's white")
end
print(if failures == 0 then "\nguild_tags_check: every name can be read, and who is with you is blue." else string.format("\n%d failure(s)", failures))
process.exit(if failures > 0 then 1 else 0)
