--[[
	WHAT THE MOMENT ASKS FOR (client). While you walk the world this looks at it twice a second
	and tells client/Music which cue fits: a district by day or night, a window you have open, a
	Gate, a fight in it, its boss, the boss's last phase, the end. The words the server sends
	anyway are listened to (one line in client/HunterLive); nothing new is asked of it.

		MusicWatch.run(look, going)    look() -> { walking, dungeon, monsters }
		MusicWatch.on(d)               every message of the Hunter world
		MusicWatch.guildWar(view)      a guild war's score (App hands it on)
		MusicWatch.step(look)          one look (tests)

	A fight begins with the first enemy awake near you and is over LINGER seconds after the last:
	the next wave finds the same track still going.
]]

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

local Music = require(script.Parent:WaitForChild("Music")) :: any

local Watch: any = {}
Watch.EVERY = 0.5
Watch.LINGER = 9
Watch.WAVES = 25 -- (more of them are on their way: the track waits longer)
Watch.NEAR = 110
Watch.CITY_NEAR = 60

local score: any = nil
local function Score(): any
	if not score then
		score = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Score") :: any)
	end
	return score
end

local S: any = {}
local function fresh()
	S = {
		fight = nil, -- { cue, over }
		boss = nil, -- { cue, last, over }
		done = {}, -- Gates and duels whose end has been played
		events = {}, siege = {}, siegeAt = 0, warAt = 0, struck = 0, window = nil, windowAt = 0,
	}
end
fresh()
Watch.reset = fresh

local function rootOf(): BasePart?
	local me = Players.LocalPlayer
	local ch = me and me.Character
	return ch and (ch.PrimaryPart or ch:FindFirstChild("HumanoidRootPart")) :: any
end
function Watch.placeOf(): string
	local ok, p = pcall(function()
		return (require(script.Parent:FindFirstChild("WorldLight") :: any) :: any).place()
	end)
	return if ok and type(p) == "string" then p else "city"
end
function Watch.windowUp(): string?
	local ok, name = pcall(function()
		local top = (require(script.Parent:FindFirstChild("UI"):FindFirstChild("Layers") :: any) :: any).top()
		return top and top.name
	end)
	return if ok then name else nil
end
local WINDOWS = { Forge = "forge", Association = "association", GuildSheet = "guild", GuildMaker = "guild", GuildWar = "guild" }

-- the enemies awake near you: how many, and the heaviest kind of them
local function awake(monsters: any, reach: number): (number, boolean)
	local root = rootOf()
	local n, heavy = 0, false
	if not root then
		return 0, false
	end
	for m in monsters or {} do
		if m.Parent and m:GetAttribute("Asleep") == nil and m:GetAttribute("RisenBy") == nil then
			local hum = m:FindFirstChildOfClass("Humanoid")
			local part = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
			if hum and part and hum.Health > 0 and (part.Position - root.Position).Magnitude < reach then
				n += 1
				-- (an elite's mark is the name of what makes it one)
				heavy = heavy or m:GetAttribute("Elite") ~= nil or m:GetAttribute("Boss") ~= nil
			end
		end
	end
	return n, heavy
end

local function finish(id: any, sting: string)
	if S.done[id] then
		return
	end
	S.done[id] = true
	S.boss, S.fight = nil, nil
	-- (whatever fight was on is over: the piece at its end is not cut short by it)
	Music.scene(Music.QUIET)
	Music.sting(sting)
end

local function gateWon(g: any)
	if g.kind == "duel" then
		finish(g.id, "winSmall")
		return
	end
	local big = g.kind == "red" or g.kind == "double" or g.mark ~= nil or (tonumber(g.rank) or 1) >= 5
	finish(g.id, if big then "winBig" else "win")
end

local function isTrial(g: any): boolean
	return type(g.twists) == "string" and string.find(g.twists, "Sealed Gate", 1, true) ~= nil
end
local function bossOf(g: any, mid: boolean?): string
	if g.theme == "beneath" then
		-- (THE SYSTEM watches while its guardians fight: its own piece begins as it comes down. server/HunterLive/Beneath/Fight)
		local b = type(g.boss) == "table" and g.boss or {}
		return if (tonumber(b.hp) or 1) / math.max(1, tonumber(b.maxHp) or 1) > 0.782 then "systemGuards" else "systemBoss"
	end
	return if mid then "elite" elseif isTrial(g) then "trial" else Score().boss(g.rank, g.mark)
end
-- (a duel fought for real comes the same way, as a Gate of kind "duel")
local function inGate(g: any, look: any, now: number): string
	local Sc = Score()
	local state = g.state
	-- (its end has its own piece; then the walk again, for as long as you are still in there: the
	-- hoard to pick up, the way out)
	local over = state == "won" or state == "cleared" or state == "lost" or state == "fled"
	if over then
		-- (won, and the way out is gone: no fanfare, and nothing plays while something comes out of the wall. Beneath/Way)
		if state == "won" and g.exitLocked then
			S.done[g.id] = true
			S.boss, S.fight = nil, nil
			return Music.QUIET
		end
		if state == "lost" then
			finish(g.id, "lose")
		elseif state ~= "fled" then
			gateWon(g)
		end
		S.boss, S.fight = nil, nil
		return if g.kind == "duel" then Music.QUIET else Sc.walk(g.theme, g.kind, nil)
	end
	-- (carried out and back in: the same Gate goes on, and so does its music)
	S.done[g.id] = nil
	if S.gate ~= g.id then
		S.gate, S.boss, S.fight = g.id, nil, nil
	end
	if g.kind == "duel" then
		return "duel"
	end
	local trial = isTrial(g)
	local kind = g.kind
	local fightCue = Sc.fight(g.rank, kind, trial)
	-- (the Red Forest's last stand: everything it has)
	local last = type(g.forest) == "table" and g.forest.last == true
	if last then
		fightCue = "bossLast"
	end

	-- the boss, from its entrance to its end
	local b = g.boss
	if type(b) == "table" and (tonumber(b.hp) or 1) > 0 then
		local own = bossOf(g, b.mid)
		local boss = S.boss
		-- (the Red Forest has two: the second one's is its own)
		if not boss or boss.own ~= own or (boss.name and boss.name ~= b.name) then
			boss = { own = own, cue = own }
			S.boss = boss
			if not b.mid then
				Music.prepare("bossLast")
			end
		end
		boss.over, boss.name = now + 4, b.name
		if not b.mid and not boss.last then
			local phases = tonumber(b.phases) or 1
			local low = (tonumber(b.hp) or 1) / math.max(1, tonumber(b.maxHp) or 1)
			if (phases > 1 and (tonumber(b.phase) or 1) >= phases) or (phases <= 1 and low <= 0.35) then
				boss.last = true
				boss.cue = Music.lift("bossLast")
				Music.prepare(if (tonumber(g.rank) or 1) >= 5 or kind == "red" or kind == "double" then "winBig" else "win")
			end
		end
	elseif S.boss and now > S.boss.over then
		S.boss = nil
	end
	if S.boss then
		S.fight = nil
		return S.boss.cue
	end

	-- (its boss is close: that track is loaded before the door opens, so the cut lands on the beat)
	local ahead = type(g.room) == "table" and g.room or nil
	if not ahead or (tonumber(ahead.index) or 1) > (tonumber(ahead.count) or 1) / 2 then
		Music.prepare(bossOf(g, false))
	end
	-- the rest of them
	local n, heavy = awake(look.monsters, Watch.NEAR)
	local room = ahead
	if room and tonumber(room.left) == 0 then
		n = 0 -- (a friendly creature, or your own: nothing in this room is an enemy)
	end
	if n > 0 and state ~= "enter" then
		if not S.fight then
			S.fight = { cue = fightCue }
		end
		-- (an elite lifts it, and it stays there till the fight is over)
		if (heavy or (room and room.mid)) and not trial and not last then
			S.fight.cue = "elite"
		elseif last then
			S.fight.cue = fightCue
		end
		S.fight.over = now + Watch.LINGER
	elseif S.fight and room and room.waves and (tonumber(room.wave) or 1) < (tonumber(room.waves) or 1) then
		S.fight.over = math.max(S.fight.over, math.min(now + Watch.LINGER, (S.fight.since or now) + Watch.WAVES))
		S.fight.since = S.fight.since or now
	end
	if n > 0 and S.fight then
		S.fight.since = nil
	end
	if S.fight and now > S.fight.over then
		S.fight = nil
	end
	if S.fight then
		return S.fight.cue
	end
	Music.prepare(fightCue)
	return Sc.walk(g.theme, kind, room)
end

local function eventCue(now: number): string?
	local root = rootOf()
	if not root then
		return nil
	end
	local best, bd = nil, math.huge
	for _, e in S.events do
		if type(e.at) == "table" then
			local d = (Vector3.new(e.at[1], root.Position.Y, e.at[3]) - root.Position).Magnitude
			local reach = if e.kind == "worldBoss" then 700 elseif e.kind == "break" or e.kind == "invasion" or e.kind == "streetWar" then 420 else 0
			if d < reach and d < bd then
				best, bd = e.kind, d
			end
		end
	end
	if not best and now - S.siegeAt < 12 then
		for _, row in S.siege do
			if type(row.at) == "table" and (Vector3.new(row.at[1], root.Position.Y, row.at[3]) - root.Position).Magnitude < 420 then
				best = "siege"
			end
		end
	end
	if best == "worldBoss" then
		return "worldBoss"
	elseif best == "break" then
		return "streetBreak"
	elseif best or now - S.warAt < 12 then
		return "war"
	end
	return nil
end

local function outside(look: any, now: number): string
	-- (the Monarch Invasion says itself what fits it: client/Invasion/Song)
	local inv = script.Parent:FindFirstChild("Invasion")
	local own = inv and (require(inv) :: any).cue()
	if own then
		return own
	end
	local name = eventCue(now)
	if name then
		return name
	end
	local place = Watch.placeOf()
	local isle = place == "saltwind" or place == "jeju" or place == "kettlehorn"
	-- (a scuffle in the street is a fight once blows land)
	if now - S.struck < Watch.LINGER then
		local n, heavy = awake(look.monsters, Watch.CITY_NEAR)
		-- (a rogue Hunter isn't one of the monsters: being hit by one is a fight all the same)
		if n > 0 or S.fight or S.hurt == S.struck then
			S.fight = S.fight or { cue = if isle then "islandFight" else "fight" }
			if heavy and not isle then
				S.fight.cue = "elite"
			end
			return S.fight.cue
		end
	end
	S.fight = nil
	local win = Watch.windowUp()
	local cue = win and WINDOWS[win]
	if cue ~= S.window then
		S.window, S.windowAt = cue, now
	end
	if cue and now - S.windowAt > 1.2 then
		return cue
	end
	if isle then
		return "island"
	elseif place == "home" or place == "hall" then
		return "life"
	end
	local hour = Lighting.ClockTime
	if hour < 6 or hour >= 18 then
		return "cityNight"
	end
	return if Watch.byWater() then "harbour" else "cityDay"
end

-- (the harbour and the river: the districts' own places, as the map gives them)
local waters: any = nil
function Watch.byWater(): boolean
	local root = rootOf()
	if not root then
		return false
	end
	if waters == nil then
		local ok, list = pcall(function()
			local out = {}
			local ds = (game:GetService("ReplicatedStorage") :: any):FindFirstChild("BitLevelingCity"):FindFirstChild("Districts")
			for _, id in { "harbor", "river" } do
				local c = ds:FindFirstChild(id)
				if c then
					table.insert(out, { c:GetAttribute("Center"), c:GetAttribute("Size") })
				end
			end
			return out
		end)
		if not ok or #list == 0 then
			return false
		end
		waters = list
	end
	local p = root.Position
	for _, w in waters do
		if typeof(w[1]) == "Vector3" and typeof(w[2]) == "Vector3" and math.abs(p.X - w[1].X) < w[2].X / 2 and math.abs(p.Z - w[1].Z) < w[2].Z / 2 then
			return true
		end
	end
	return false
end

function Watch.step(look: any)
	local now = os.clock()
	if not look.walking then
		if S.scened then
			fresh()
		end
		-- (the forge and the desks open from the life screens too)
		local win = Watch.windowUp()
		Music.scene(win and WINDOWS[win] or nil)
		return
	end
	S.scened = true
	local g = look.dungeon
	if type(g) == "table" then
		Music.scene(inGate(g, look, now))
		return
	elseif S.gate then
		S.gate, S.boss, S.fight = nil, nil, nil
	end
	Music.scene(outside(look, now))
end

-- what a cutscene is about
function Watch.entrance(mid: boolean)
	local look = Watch.look and Watch.look()
	local g = look and look.walking and look.dungeon
	if type(g) == "table" and g.kind ~= "duel" and not S.done[g.id] then
		S.gate = g.id
		local own = bossOf(g, mid)
		S.boss = { own = own, cue = own, over = os.clock() + 6 }
		Watch.step(look)
	end
end
local CINE: { [string]: (any) -> () } = {
	-- (the view of the Gate says it too, a moment later: the cut belongs on the entrance)
	bossIntro = function()
		Watch.entrance(false)
	end,
	midBoss = function()
		Watch.entrance(true)
	end,
	crowning = function()
		Music.sting("crowning")
	end,
	rankUp = function()
		Music.sting("rankUp")
	end,
	classUp = function()
		Music.sting("awakening")
	end,
}

function Watch.on(d: any)
	if type(d) ~= "table" then
		return
	end
	if type(d.liveEvents) == "table" then
		S.events = d.liveEvents
	end
	if type(d.siege) == "table" and type(d.siege.rows) == "table" then
		S.siege, S.siegeAt = d.siege.rows, os.clock()
	end
	if d.fx == "cine" then
		local fn = CINE[d.kind]
		if fn then
			fn(d)
		end
	elseif d.fx == "story" and type(d.line) == "string" then
		Music.talk(1.5 + #d.line * 0.05)
	elseif d.fx == "dmg" then
		local me = Players.LocalPlayer
		local id = me and me.UserId
		if d.by == id or (d.kind == "player" and d.player == id) then
			S.struck = os.clock()
			if d.kind == "player" and d.by ~= nil and d.by ~= id then
				S.hurt = S.struck
			end
		end
	end
end
-- a guild war you are in, while it is fought
function Watch.guildWar(view: any)
	if type(view) == "table" then
		S.warAt = if view.state == "live" then os.clock() else 0
	end
end

function Watch.run(look: () -> any, going: () -> boolean)
	Watch.look = look
	while going() do
		local ok, err = pcall(function()
			Watch.step(look())
		end)
		if not ok and not Watch.warned then
			Watch.warned = true
			warn("[MusicWatch] " .. tostring(err))
		end
		task.wait(Watch.EVERY)
	end
	Music.scene(nil)
end

return Watch
