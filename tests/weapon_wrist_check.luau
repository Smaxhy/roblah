--[[
	THE WEAPON DOES THE HITTING. Every design with a wrist (tools/blender/mk_wrist.py), in each manner of
	blow it can have, wound up and loosed as the server does it, stopped as the blow lands: the angle
	between the blade and the way from the fist to whoever is struck is under 50 degrees, and the tip is
	nearer to them than the fist is. At rest, before a blow and after it, the weapon stands as it was
	modelled. What has no wrist moves as it always did.

	Run from the repo's root:  lune run tests/weapon_wrist_check [-- id id... --dump=file.json]
	(--dump: where every joint stands at the hit, with the wrist and without, for a picture of it)
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local CF, V3 = roblox.CFrame, roblox.Vector3

local NOW = 100 -- (the server's clock, as the client reads it)
local ME = {} -- (the one who plays: PrimaryPart)
local PEOPLE = { GetPlayers = function() return {} end, LocalPlayer = { Character = ME } }
local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local warnings = {}
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	task = { spawn = function() end, delay = function() end, wait = function() return 0 end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Players" then
			return PEOPLE
		elseif name == "RunService" then
			return { RenderStepped = { Connect = function() end } }
		elseif name == "Workspace" then
			return { GetServerTimeNow = function() return NOW end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Monsters = Loader.require(server.HunterLive.Monsters)
local MonsterAnim = Loader.require(client.MonsterAnim)

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local MonsterKit = Loader.require(shared.Hunter.MonsterKit)
local Moves = Loader.require(client.MonsterMoves)
local Stand = require("./boss_stand").new({ Loader = Loader, shared = shared, MonsterAnim = MonsterAnim, roblox = roblox })

local only, dump = {}, nil
for _, a in process.args do
	local d = string.match(a, "^%-%-dump=(.+)$")
	if d then
		dump = d
	elseif a ~= "--" then
		only[a] = true
	end
end
local fails = 0
local function check(ok: boolean, what: string, list: { string }?)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then
		fails += 1
		for i, x in list or {} do
			if i <= 30 then print("          " .. x) end
		end
	end
end

local rows, bosses = {}, 0
local byOwn = {}
for _, row in Stand.list() do
	-- (one of each design: its biggest Gate rank stands for it)
	if row.own and (not byOwn[row.own] or byOwn[row.own].rank < row.rank) then
		byOwn[row.own] = row
	end
end
local Defs = Loader.require(shared.Hunter.Monsters).DEFS
for _, id in MonsterKit.ids() do
	if next(only) and not only[id] then
		continue
	end
	local d = MonsterKit.design(id)
	if d.points.TipR or d.points.TipL then
		if byOwn[id] then
			table.insert(rows, { id = id, boss = byOwn[id], d = d, reach = (Defs[byOwn[id].kind].reach or 6) * byOwn[id].scale, atk = Defs[byOwn[id].kind].atk })
			bosses += 1
		elseif Defs[id] then
			table.insert(rows, { id = id, d = d, reach = Defs[id].reach or 6, atk = Defs[id].atk })
		end
	end
end
print(string.format("== %d designs with a wrist: %d bosses, %d kinds", #rows, bosses, #rows - bosses))

local DT = 1 / 60
local MELEE = { swing = true, slam = true, claw = true, bite = true, horn = true, lunge = true, peck = true, sting = true }
local bad, moved, worst, out = {}, {}, {}, {}
local blows = 0
local jumps: { any } = {}
local function placed(model: any, d: any): any
	local all = {}
	local root = model.PrimaryPart
	local s = root.Size.Y / d.root.Y
	local base = root.CFrame * CF.new(0, -d.rootY * s, -d.rootZ * s)
	for _, j in d.joints do
		local p = model:FindFirstChild(j.name)
		local R = p.CFrame.Rotation * j.rest.Rotation:Inverse()
		local t = base:PointToObjectSpace(p.CFrame.Position) / s - R * j.rest.Position
		all[j.name] = { t.X, t.Y, t.Z, { R:GetComponents() } }
	end
	return all
end
for _, row in rows do
	local styles = {}
	if MELEE[row.atk or "swing"] then styles[row.atk or "swing"] = true end
	if row.boss then styles.swing, styles.slam, styles.great = true, true, true end
	for style in styles do
		local model = if row.boss then Stand.up(row.boss) else (Defs[row.id] and Loader.require(shared.Hunter.Monsters).build(row.id))
		if type(model) ~= "userdata" then
			model = (model :: any)
		end
		model:SetAttribute("Attack", if style == "great" then "slam" else style)
		local r = MonsterAnim.rig(model)
		r.phase, r.seed = 1, 7
		local root = model.PrimaryPart
		local t = 100
		-- (how far each blade turns from one frame to the next, as it is seen: against the body, not the arm
		-- that swings it. One that takes the other way round, or is dropped back in one frame, is a jump)
		local chain: { [string]: { any } } = {}
		for _, side in { "R", "L" } do
			local list, m = {}, r.joints["Hand" .. side]
			while m do
				table.insert(list, 1, m)
				local up = nil
				for _, x in r.joints do
					if x.Part1 == m.Part0 then
						up = x
					end
				end
				m = up
			end
			chain[side] = list
		end
		local last: { [string]: any } = {}
		local phase = ""
		local function step(n: number)
			for i = 1, n do
				t += DT
				NOW = t
				MonsterAnim.animate(r, DT, t)
				for _, side in { "R", "L" } do
					local m = row.d.points["Tip" .. side] and r.joints["Hand" .. side]
					if m then
						local now = CF.identity
						for _, x in chain[side] do
							now = now * x.C0 * x.Transform * x.C1:Inverse()
						end
						now = now.Rotation
						if last[side] then
							-- (the blade's own line, and for one with an edge the side that cuts)
							local hand = m.Part1
							local dir = (hand["Tip" .. side].CFrame.Position - m.C1.Position).Unit
							local e = nil
							for _, q in { "Edge", "Edges", "Hook" } do
								local a = hand:FindFirstChild(q .. side)
								if a then
									e = a.CFrame.Position - m.C1.Position
									e = (e - dir * e:Dot(dir)).Unit
								end
							end
							local a1, a2 = last[side] * dir, now * dir
							local line = math.acos(math.clamp(a1:Dot(a2), -1, 1))
							local roll = 0
							if e then
								roll = math.acos(math.clamp((last[side] * e):Dot(now * e), -1, 1))
							end
							local turn = math.max(line, roll)
							table.insert(jumps, { turn = turn, phase = phase, what = string.format("%s %s Hand%s, %s frame %d: line %.2f edge %.2f", row.id, style, side, phase, i, line, roll) })
						end
						last[side] = now
					end
				end
			end
		end
		local function still(when: string)
			for _, side in { "R", "L" } do
				local m = row.d.points["Tip" .. side] and r.joints["Hand" .. side]
				if m then
					local x, y, z = m.Transform:ToEulerAnglesXYZ()
					if math.abs(x) + math.abs(y) + math.abs(z) > 0.02 then
						table.insert(moved, string.format("%s %s Hand%s %.2f", row.id, when, side, math.abs(x) + math.abs(y) + math.abs(z)))
					end
				end
			end
		end
		phase = "rest"
		step(10)
		still("before")
		phase = "wind"
		if style == "great" then
			-- (a boss's own, told by the moment it lands)
			model:SetAttribute("BossWind", 0.9)
			model:SetAttribute("BossMotion", "slam")
			model:SetAttribute("BossImpact", t + 0.9)
			-- (and here the one who plays stands before it)
			local reach = row.reach * 0.8
			ME.PrimaryPart = { Position = V3.new(root.CFrame.Position.X + reach * 0.2, root.CFrame.Position.Y - root.Size.Y / 2 - r.hip + 2.6, root.CFrame.Position.Z - reach) }
			step(44)
			phase = "blow"
			step(10)
			ME.PrimaryPart = nil
		else
			model:SetAttribute("BlowTime", 0.45)
			model:SetAttribute("Charging", "blow")
			step(27)
			model:SetAttribute("Charging", nil)
			model:SetAttribute("BlowOut", (model:GetAttribute("BlowOut") or 0) + 1)
			phase = "blow"
			local heavy = r.gait == "stomp" or r.gait == "golem"
			step(math.max(1, math.floor(0.15 * (if heavy then 0.75 else 0.55) / DT + 0.5)))
		end
		Stand.settle(model, true)
		local floor = root.CFrame.Position.Y - root.Size.Y / 2 - r.hip
		for _, side in { "R", "L" } do
			local m = row.d.points["Tip" .. side] and r.joints["Hand" .. side]
			if not m then continue end
			blows += 1
			local fist = (m.Part1.CFrame * m.C1).Position
			local tip = (m.Part1.CFrame * m.Part1:FindFirstChild("Tip" .. side).CFrame).Position
			local long = (tip - fist).Magnitude
			local far = math.max(row.reach * 0.8, 0.7 * long + math.max(0, root.CFrame.Position.Z - fist.Z))
			local who = V3.new(root.CFrame.Position.X, floor + 2.6, root.CFrame.Position.Z - far)
			local a, b = (tip - fist).Unit, (who - fist).Unit
			local deg = math.deg(math.acos(math.clamp(a:Dot(b), -1, 1)))
			local near = (who - tip).Magnitude < (who - fist).Magnitude
			local what = string.format("%s %s %s: %.0f degrees%s", row.id, style, side, deg, if near then "" else ", the fist is nearer")
			table.insert(worst, { deg = deg, what = what })
			if deg >= 50 or not near then
				table.insert(bad, what)
			end
		end
		if dump and not out[row.id] then
			local with = placed(model, row.d)
			for _, side in { "R", "L" } do
				local m = r.joints["Hand" .. side]
				if m then m.Transform = CF.identity end
			end
			Stand.settle(model, true)
			local s = root.Size.Y / row.d.root.Y
			local base = root.CFrame * CF.new(0, -row.d.rootY * s, -row.d.rootZ * s)
			local far = math.max(row.reach * 0.8, 0.7 * row.d.root.Y * s)
			local at = base:PointToObjectSpace(V3.new(root.CFrame.Position.X, floor, root.CFrame.Position.Z - far)) / s
			out[row.id] = { with = with, without = placed(model, row.d), who = { at.X, at.Y, at.Z }, s = s }
		end
		phase = "after"
		step(60)
		still("after")
	end
end
check(#rows > 0, "some designs have a wrist")
check(#bad == 0, string.format("in %d blows the blade points at whoever is struck, and gets there before the fist", blows), bad)
check(#moved == 0, "at rest, before a blow and after it, the weapon lies as it was modelled", moved)
-- (a frame is a sixtieth. Raised: a third of a radian at most. The blow itself takes a tenth of a second for half a
-- circle, and the arm lies back in about as long as that again, the blade with it)
local MOST = { rest = 0.05, wind = 0.4, after = 0.7, blow = 1 }
local jumped, seen = {}, {}
table.sort(jumps, function(a, b)
	return a.turn > b.turn
end)
for _, j in jumps do
	if j.turn > MOST[j.phase] then
		table.insert(jumped, j.what)
	end
end
check(#jumped == 0, string.format("no blade jumps from one frame to the next (%d times)", #jumped), jumped)
for _, j in jumps do
	seen[j.phase] = (seen[j.phase] or 0) + 1
	if seen[j.phase] <= 4 then
		print("          " .. j.what)
	end
end
table.sort(worst, function(a, b)
	return a.deg > b.deg
end)
print("        the worst ten:")
for i = 1, math.min(10, #worst) do
	print("          " .. worst[i].what)
end
-- what has none is left as it was
do
	local id = nil
	for _, x in MonsterKit.ids() do
		local d = MonsterKit.design(x)
		if Defs[x] and not d.points.TipR and not d.points.TipL and Defs[x].gait == "biped" then
			id = x
			break
		end
	end
	local model = Loader.require(shared.Hunter.Monsters).build(id)
	local r = MonsterAnim.rig(model)
	local pose = {}
	check(Moves.wrist(r, pose, 1, 1) == false and next(pose) == nil, "what has no wrist moves as it always did (" .. id .. ")")
end
if dump then
	fs.writeFile(dump, serde.encode("json", out))
end
if fails > 0 then
	print(fails .. " FAILED")
	process.exit(1)
end
print("weapon_wrist_check: all ok")
