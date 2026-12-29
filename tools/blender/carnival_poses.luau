--[[ THE NIGHT CARNIVAL'S CREATURES AS THE GAME MOVES THEM (client/CarnivalAnim through client/MonsterAnim), for a
	picture: where each joint is, in each of the poses asked for.
		lune run tools/blender/carnival_poses.luau -- out.json [kinds,..|all] [poses,..|all]
	poses: idle walk1 walk2 walk3 hurt dead hide; an attack's id with -w (drawn back), -s (struck), -r (half way down its line),
	-a (in the air); blow-w blow-s; act2 act3 bow1..3 open1..3 (The Last Guest's). Then: mk_carnival.py poses out.json out.png ]]
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("../../tests/loader")
local CF, V3 = roblox.CFrame, roblox.Vector3
local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = roblox.Instance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3,
	CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	warn = print,
	task = { spawn = function() end, delay = function() end, wait = function() return 0 end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function() end }
		elseif name == "Players" then
			return { GetPlayers = function()
				return {}
			end }
		elseif name == "RunService" then
			return { RenderStepped = { Connect = function() end } }
		elseif name == "Workspace" then
			return { GetServerTimeNow = os.clock, GetAttribute = function() end }
		end
		return {}
	end },
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Monsters = Loader.require(shared.Hunter.Monsters)
local Attacks = Loader.require(shared.Hunter.CarnivalAttacks)
local Kettle = Loader.require(shared.Hunter.LavaAttacks) -- (the kettlekin's too: kinds kk_.., then mk_lava.py poses)
local MonsterAnim = Loader.require(client.MonsterAnim)
pcall(MonsterAnim.noFx, true)

local ALL = { "stubbit", "wickskate", "ratchet", "vesperlace", "drub", "selvage", "hushpipe", "giltstride", "sundial", "snips", "pavilion", "brassmaw", "tollbelly", "votive", "last_guest" }
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local out = args[1]
local kinds = if args[2] and args[2] ~= "all" then string.split(args[2], ",") else ALL
local wanted = if args[3] and args[3] ~= "all" then string.split(args[3], ",") else nil

local function posesOf(kind: string): { string }
	local list = { "idle", "walk1", "walk2", "walk3" }
	local own = table.clone(if #Kettle.of(kind) > 0 then Kettle.of(kind) else Attacks.of(kind))
	for _, id in Kettle.HELD do
		if Kettle.LIST[id].by == kind then
			table.insert(own, id)
		end
	end
	for _, id in own do
		local a = Attacks.find(id)
		table.insert(list, id .. "-w")
		if a.go == "leap" or a.go == "stamp" then
			table.insert(list, id .. "-a")
		end
		table.insert(list, id .. (if a.go == "run" then "-r" else "-s"))
	end
	for _, p in { "blow-w", "blow-s", "hurt", "dead" } do
		table.insert(list, p)
	end
	if kind == "ratchet" then
		table.insert(list, "hide")
	elseif kind == "last_guest" then
		for _, q in { "act2", "act3", "bow1", "bow2", "bow3", "open1", "open2", "open3" } do
			table.insert(list, q)
		end
	end
	return list
end

local function shot(kind: string, pose: string): any
	local model, hum = Monsters.build(kind)
	local d = Monsters.DEFS[kind]
	model:SetAttribute("Staged", nil)
	local r = MonsterAnim.rig(model)
	r.phase, r.seed = 1, 7
	local t = 100
	local function run(secs: number, speed: number?)
		local n = math.max(1, math.floor(secs * 60 + 0.5))
		for _ = 1, n do
			t += secs / n
			if speed then
				model.PrimaryPart.CFrame = model.PrimaryPart.CFrame * CF.new(0, 0, -speed * secs / n)
			end
			MonsterAnim.animate(r, secs / n, t)
		end
	end
	run(0.5)
	local id, how = string.match(pose, "^([ck]v_%w+)%-(%w)$")
	local blow = string.match(pose, "^blow%-(%w)$")
	if pose == "idle" then
		run(1.4)
	elseif string.sub(pose, 1, 4) == "walk" then
		run(1 + tonumber(string.sub(pose, 5)) * 0.13, d.speed * 0.8)
	elseif id then
		local a = Attacks.find(id)
		model:SetAttribute("Charging", id)
		local air = Attacks.airFor(a)
		run(if how == "a" then a.t - air * 0.5 else a.t * (if air > 0 then 1 - air / a.t else 0.99))
		if how == "s" or how == "r" then
			run(math.max(0.01, a.t - (if air > 0 then a.t - air else a.t * 0.99)))
			model:SetAttribute("Charging", nil)
			model:SetAttribute("Special", 1)
			run(if how == "r" then Attacks.runFor(a) * 0.5 elseif id == "cv_solo" or id == "cv_loft" then 0.2 else 0.12, if how == "r" then a.len / Attacks.runFor(a) else nil)
		end
	elseif blow then
		model:SetAttribute("BlowTime", 0.5)
		model:SetAttribute("Charging", "blow")
		run(0.48)
		if blow == "s" then
			model:SetAttribute("Charging", nil)
			model:SetAttribute("BlowOut", 1)
			run(0.12)
		end
	elseif pose == "hurt" then
		hum.Health = hum.MaxHealth * 0.8
		run(0.08)
	elseif pose == "dead" then
		hum.Health = 0
		run(1)
	elseif pose == "hide" then
		model:SetAttribute("Disguised", true)
		run(1.5)
	elseif string.sub(pose, 1, 3) == "bow" or string.sub(pose, 1, 4) == "open" then
		model:SetAttribute("Act", tonumber(string.sub(pose, -1)))
		run(2)
		model:SetAttribute("GuestPose", string.sub(pose, 1, -2))
		run(1.2)
	else
		model:SetAttribute("Act", tonumber(string.sub(pose, 4)))
		run(2)
	end
	MonsterAnim.applyOffline(model, r)
	local root = model.PrimaryPart
	local at0 = root.CFrame.Position
	local floor = at0.Y - root.Size.Y / 2 - hum.HipHeight
	local base = CF.new(at0.X, floor, at0.Z)
	local js = {}
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") then
			local at = base:Inverse() * (m.Part1.CFrame * m.C1)
			js[(string.gsub(m.Name, "Joint$", ""))] = { at:GetComponents() }
		end
	end
	return { kind = kind, pose = pose, size = d.size, joints = js }
end

local list = {}
for _, kind in kinds do
	for _, pose in wanted or posesOf(kind) do
		table.insert(list, shot(kind, pose))
	end
end
fs.writeFile(out, serde.encode("json", list))
print(#list .. " poses")
