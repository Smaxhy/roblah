--[[
	THE LOOP THAT MOVES EVERY MONSTER (client/MonsterAnim.start), RUN AS ROBLOX RUNS IT.
		lune run tests/monster_loop_check
	Here ReplicatedStorage has only what the installed game has (LifeSim), and to wait for anything else
	is to wait for ever, as there. A wrong folder name once hung a thread every frame, and every monster
	in the game stood stiff while all the other tests were green.
	  1. a frame of the loop always comes to its end
	  2. monsters with models of their own move, standing and walking
	  3. one that goes wrong (its design won't unpack, its joints are broken) doesn't stop the others,
	     is said once, not every frame, and is well again when what was wrong is
	  4. one that is made bigger after it was first seen is set up anew, at its own size, and what it
	     was doing goes on; one whose last joints come late gets them
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I, CF, V3 = roblox.Instance, roblox.CFrame, roblox.Vector3
local clock = 100
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local warnings: { string } = {}
local frame: any = nil
local hung: { string } = {}
-- (plain tables: Lune hands out a new value each time an Instance is asked for, and the loop keeps what
-- it knows of a monster by the monster itself)
local here: { any } = {}
local live = { Parent = true, GetChildren = function()
	return here
end }
local world = { FindFirstChild = function(_, name)
	return if name == "LiveNPCs" then live else nil
end }
local storage = {
	WaitForChild = function(_, name)
		if name == "LifeSim" then
			return shared
		end
		table.insert(hung, tostring(name))
		return coroutine.yield()
	end,
	FindFirstChild = function(_, name)
		return if name == "LifeSim" then shared else nil
	end,
}
local signal = { Connect = function() end }
local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new()
	return setmetatable({}, RandomStub)
end
function RandomStub:NextNumber(a, b)
	return (a or 0) + math.random() * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return math.random(a, b)
end
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3,
	CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	os = setmetatable({ clock = function()
		return clock
	end }, { __index = os }),
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	task = { spawn = function() end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return storage
		elseif name == "Workspace" then
			return { CurrentCamera = { CFrame = CF.new(0, 6, 20) }, FindFirstChild = function(_, n)
				return if n == "BitLevelingLive" then world else nil
			end }
		elseif name == "Players" then
			return { GetPlayers = function()
				return {}
			end }
		elseif name == "RunService" then
			return { RenderStepped = signal, Heartbeat = signal, PreSimulation = { Connect = function(_, f)
				frame = f
			end } }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Monsters = Loader.require(server.HunterLive.Monsters)
local MonsterAnim = Loader.require(client.MonsterAnim)
local failures = 0
local function check(ok: any, msg: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and more ~= nil then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end
local ended = true
local function run(n: number)
	for _ = 1, n do
		clock += 1 / 60
		local co = coroutine.create(frame)
		local ok, why = coroutine.resume(co, 1 / 60)
		if not ok then
			error(why)
		end
		ended = ended and coroutine.status(co) == "dead"
	end
end
local function spawn(id: string, x: number): any
	local m = Monsters.build(id)
	m.Name = id
	m.PrimaryPart.CFrame = CF.new(x, 5, 0)
	table.insert(here, m)
	return m
end
-- (how far its joints have turned from where they were)
local function pose(m: any): { any }
	local out = {}
	for _, d in m:GetDescendants() do
		if d:IsA("Motor6D") then
			table.insert(out, d.Transform)
		end
	end
	return out
end
local function moved(a: { any }, b: { any }): number
	local most = 0
	for i, x in a do
		local y = b[i]
		if y then
			local _, t = (x:Inverse() * y):ToAxisAngle()
			most = math.max(most, math.abs(t) + (x.Position - y.Position).Magnitude)
		end
	end
	return most
end
local function alive(m: any): number
	local a = pose(m)
	local most = 0
	for _ = 1, 8 do
		run(6)
		most = math.max(most, moved(a, pose(m)))
	end
	return most
end

MonsterAnim.start()
check(frame ~= nil, "the loop is there")
local first, broken, torn, last = spawn("goblin", -8), spawn("troll", 0), spawn("orc_warrior", 8), spawn("warlord", 16)
check(last:GetAttribute("MonsterDesign") ~= nil, "a boss with a model of its own")
run(3)
check(ended and #hung == 0, "a frame comes to its end: nothing waits for what isn't there", table.concat(hung, ", "))
local a, b = alive(first), alive(last)
check(a > 0.01 and b > 0.01, string.format("standing, they breathe and shift (%.3f, %.3f)", a, b))

-- one that goes wrong
local r = MonsterAnim.tracked[torn]
r.joints, r.legsR = nil, nil -- (nothing left of its body)
MonsterAnim.tracked[broken] = nil
broken:SetAttribute("MonsterDesign", "no_such_design")
warnings = {}
run(20)
a, b = alive(first), alive(last)
check(a > 0.01 and b > 0.01, string.format("two that went wrong stop nobody else (%.3f, %.3f)", a, b))
check(#warnings >= 1 and #warnings <= 2, "it is said once, not every frame", #warnings .. " " .. table.concat(warnings, " | "))
run(60)
local now = MonsterAnim.tracked[torn]
local by = alive(torn)
check(type(now) == "table" and now ~= r and by > 0.01, "and it moves again after half a second", string.format("%s, new %s, moved %.4f", type(now), tostring(now ~= r), by))
check(alive(broken) > 0.01, "one whose design won't unpack moves the plain way")

-- one made bigger since
local before = MonsterAnim.tracked[last]
before.phase = 3.25
last.PrimaryPart.Size *= 2 -- (Model:ScaleTo, as far as the loop sees it)
run(30)
local after = MonsterAnim.tracked[last]
check(type(after) == "table" and after ~= before and math.abs(after.tall - last.PrimaryPart.Size.Y) < 0.01, "made bigger after it was seen: set up at its own size")
check(after.seed == before.seed and after.hp == before.hp and after.seen, "and what it was doing goes on")
local same = after
run(60)
check(MonsterAnim.tracked[last] == same, "once, not again and again")

-- its last joints come late
local late = spawn("troll", 24)
local arm = nil
for _, d in late:GetDescendants() do
	if d:IsA("Motor6D") and d.Name == "ForeRJoint" then
		arm = d
	end
end
if arm then
	local home = arm.Parent
	arm.Parent = nil
	run(5)
	check(MonsterAnim.tracked[late].joints.ForeR == nil, "a joint that isn't there yet")
	arm.Parent = home
	run(40)
	check(MonsterAnim.tracked[late].joints.ForeR ~= nil, "is taken up when it comes")
else
	check(false, "a joint to take away")
end
check(ended and #hung == 0, "every frame of it came to its end", table.concat(hung, ", "))
print(if failures == 0 then "monster_loop_check: the loop runs as it does in the game" else "monster_loop_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
