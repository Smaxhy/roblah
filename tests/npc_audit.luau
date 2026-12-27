--[[
	WHAT EVERY NPC DOES, SECOND BY SECOND, as a page of numbers (tests/npc_rig walks them,
	tests/npc_watch looks). No limits here: tests/npc_sense_check has those.
		lune run tests/npc_audit gate <rank> [team] [class] [kind] [seconds] [trace (0 none)] [seconds stood after a hall]
		lune run tests/npc_audit boss <rank> [team] [class]
		lune run tests/npc_audit city [seconds] [people] [trace every n s]
		lune run tests/npc_audit load               60 people, 40 monsters, 4 Hunters: what a second costs
]]
local process = require("@lune/process")
local a = process.args
local what = a[1] or "gate"
local Rig = require("./npc_rig")
local Watch = require("./npc_watch")
if what == "gate" or what == "boss" then
	local R = Rig.new({})
	local rank, team = tonumber(a[2]) or 1, tonumber(a[3]) or 0
	local o = { rank = rank, team = if team > 0 then team else nil, class = a[4] or "fighter", kind = a[5] or "gate", seconds = tonumber(a[6]) or 240, trace = if tonumber(a[7]) == 0 then nil else a[7] and (tonumber(a[7]) or true), boss = what == "boss", keep = if a[5] == "red" then 0.75 else nil, keepTo = if a[5] == "red" then 1 else nil, stops = tonumber(a[8]) }
	-- (PACKOFF=1: the same Gate with the pack's mind switched off, to put two numbers side by side)
	local Pack = R.Npcs.MonsterAI.Pack
	if Pack and process.env.PACKOFF then
		Pack.meet = function(m: any)
			m.unaware = false
		end
		Pack.tick, Pack.got, Pack.shot = function() end, function() end, function() end
		Pack.waits, Pack.behind = function() return false end, function() return false end
		Pack.slot, Pack.pace = function() return true end, function() return 1 end
	end
	o.film = process.env.PACK and { path = process.env.PACK, hall = tonumber(process.env.HALL), seconds = 14 } or nil
	Watch.show(string.format("%s, rank %s, %d with you, %s", what, Rig.LETTER and Rig.LETTER[rank] or rank, team, o.class), Watch.gate(R, o))
elseif what == "load" then
	Watch.show("what it costs", Watch.load(Rig.new({ civilians = 60 }), { seconds = tonumber(a[2]) or 30 }))
else
	local R = Rig.new({ civilians = tonumber(a[3]) or 60 })
	local film = process.env.FILM and { path = process.env.FILM, seconds = 13 } or nil
	Watch.show("the city", Watch.city(R, { seconds = tonumber(a[2]) or 300, trace = tonumber(a[4]), film = film }))
end
