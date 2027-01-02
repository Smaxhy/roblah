--[[
	SOMEBODY IS IN HERE WHO WISHES YOU WELL (E-rank Gates: server/HunterLive/Dungeon).

	One hall of every E-rank Gate has somebody or something friendly in it once its monsters are
	gone: one thing to walk up to, one small kindness, one line. Never a fight, never a trick, and never
	twice in one Gate. E-rank is where people learn that a Gate is a place and not a queue of rooms.

	Friends.install(X) -> { cleared(inst, room), step(inst) }
	  X = { folder, crystals(inst, at, n, floorY), say(inst, line, tone, who?), heal(inst, player, share), creature(kind) -> Model? }
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder

local First = require(script.Parent:WaitForChild("DungeonFirst")) :: any
local Friends = {}
-- id, who says it, what the prompt offers, the line, what it gives (heal: a share of Health; crystals)
Friends.LIST = {
	{ id = "picnic", who = "A man on a picnic blanket", offer = "Sit down a minute", line = "\"Came in through the bathroom. Been here since Tuesday, very quiet, lovely light. Egg sandwich?\"", heal = 0.5, crystals = 0 },
	{ id = "vending", who = "The vending machine", offer = "Press the button", line = "It is plugged into nothing. It hums, thinks about it, and gives you two of something warm.", heal = 0.35, crystals = 1 },
	{ id = "snail", who = "A bead snail", offer = "Hold out your hand", line = "It looks at your hand for a long time. Then it gives you the shiniest thing it has.", heal = 0, crystals = 3, creature = "bead_snail" },
	{ id = "cat", who = "Somebody's cat", offer = "Say hello", line = "There is a tag: 'Not lost. Working.' It walks you to the thing it has been sitting on.", heal = 0.1, crystals = 2 },
	{ id = "trainee", who = "A trainee with a clipboard", offer = "Ask how it's going", line = "\"First one? Me too! Big swings leave them open right after. That's page nine. Here, I was given spares.\"", heal = 0.25, crystals = 1 },
	{ id = "birds", who = "Paper birds", offer = "Let one land", line = "It unfolds in your hand. It is a map of the way out, drawn by a child, and it is right.", heal = 0.2, crystals = 1, creature = "paper_sparrow" },
}

function Friends.pick(seed: number): any
	return Friends.LIST[math.floor(math.abs(seed)) % #Friends.LIST + 1]
end

local function part(model: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery = true, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
	if shape then
		p.Shape = shape
	end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end
-- somebody sitting down (seat: how high): a person like every other in the game (Hunter/R6Rig), the legs
-- out in front. The root is anchored and nothing plays on them, so the joints hold the pose
Friends.LOOKS = {
	picnic = { skin = "fair", hair = 13477818, hairDye = "silver", eyeShape = "gentle", mouth = "smile", top = "cardigan", topColor = "gold", bottom = "slacks", bottomColor = "slate", shoes = "loafers", trim = "cream", extra = "round_glasses" },
	trainee = { skin = "tan", hair = 63690008, hairDye = "chestnut", eyeShape = "round", mouth = "smile", top = "assoc_field", topColor = "navy", bottom = "cargo", bottomColor = "charcoal", shoes = "hightops", trim = "sky", extra = "cap" },
}
local function person(m: Instance, at: CFrame, who: any, seat: number, lean: number)
	local ok, err = pcall(function()
		local Hunter = ((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")) :: any):WaitForChild("Hunter")
		local Looks = require(Hunter:WaitForChild("Looks")) :: any
		local R6Rig = require(Hunter:WaitForChild("R6Rig")) :: any
		local GarbFar = require(Hunter:WaitForChild("GarbFar")) :: any
		local rig = R6Rig.build(Looks.clean(if type(who) == "table" then who else (Friends :: any).LOOKS[who]), { name = "Person", npc = true, civilian = true, weapon = false })
		rig.Name = "Person"
		local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
		local set = at * CFrame.new(0, seat + 1.5, 0) * root.CFrame:Inverse()
		for _, p in rig:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame = set * p.CFrame
			end
		end
		local torso = rig:FindFirstChild("Torso") :: BasePart
		-- (a limb turned at its joint: the joint for the game, its parts for this moment)
		local rides = {}
		for _, p in rig:GetChildren() do
			if p:IsA("BasePart") then
				rides[p] = GarbFar.limbOf(p) or p
			end
		end
		for name, turn in { ["Right Hip"] = lean, ["Left Hip"] = lean, ["Right Shoulder"] = 48, ["Left Shoulder"] = 30 } do
			local j = torso:FindFirstChild(name) :: Motor6D
			local was = j.C0
			j.C0 = CFrame.new(was.Position) * CFrame.Angles(math.rad(turn), 0, 0) * (was - was.Position)
			local move = torso.CFrame * j.C0 * was:Inverse() * torso.CFrame:Inverse()
			for p, limb in rides do
				if limb == j.Part1 or p == j.Part1 then
					p.CFrame = move * p.CFrame
				end
			end
		end
		for _, p in rig:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			end
		end
		root.Anchored = true
		local hum = rig:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayName = "" -- (the prompt says who)
		end
		rig.Parent = m
	end)
	if not ok then
		warn("[DungeonFriends] " .. tostring(err))
	end
end
Friends.person = person -- (who: one of LOOKS, or a look of its own: GotAwaySigns)
local BUILD: any = {
	picnic = function(m: Instance, at: CFrame)
		part(m, "Blanket", V3(9, 0.15, 8), at * CFrame.new(0, 0.1, 0), rgb(206, 74, 70), M.Fabric)
		for k = -1, 1, 2 do
			part(m, "Stripe", V3(9, 0.05, 1), at * CFrame.new(0, 0.2, k * 2), rgb(244, 236, 220), M.Fabric)
		end
		part(m, "Basket", V3(2.4, 1.4, 1.6), at * CFrame.new(2.6, 0.9, 0.6), rgb(176, 126, 70), M.WoodPlanks)
		part(m, "Flask", V3(1.6, 0.6, 0.6), at * CFrame.new(1, 1, -1.8) * CFrame.Angles(0, 0, math.rad(90)), rgb(80, 160, 150), M.Metal, CYL)
		person(m, at * CFrame.new(-1.8, 0, 0.6), "picnic", 0.2, 88)
	end,
	vending = function(m: Instance, at: CFrame)
		part(m, "Machine", V3(4, 7, 3), at * CFrame.new(0, 3.5, 0.6), rgb(206, 58, 64), M.SmoothPlastic)
		part(m, "Window", V3(2.4, 4, 0.2), at * CFrame.new(-0.5, 4.4, -0.98), rgb(255, 240, 206), M.Neon)
		for k = 0, 5 do
			part(m, "Can", V3(0.7, 0.45, 0.45), at * CFrame.new(-1.1 + (k % 3) * 0.6, 3.6 + math.floor(k / 3) * 1.5, -1.12) * CFrame.Angles(0, 0, math.rad(90)), ({ rgb(80, 170, 220), rgb(250, 190, 70), rgb(120, 200, 120) })[k % 3 + 1], M.Metal, CYL)
		end
		part(m, "Tray", V3(2.4, 0.8, 0.3), at * CFrame.new(-0.5, 1.4, -1), rgb(40, 38, 44), M.Metal)
	end,
	snail = function() end,
	birds = function() end,
	cat = function(m: Instance, at: CFrame)
		part(m, "Box", V3(3, 1.6, 2.4), at * CFrame.new(0, 0.8, 0), rgb(190, 148, 96), M.WoodPlanks)
		part(m, "Cat", V3(1.4, 1.5, 1.8), at * CFrame.new(0, 2.3, 0.1), rgb(226, 150, 80), M.Fabric, BALL)
		part(m, "CatHead", V3(1.2, 1.2, 1.2), at * CFrame.new(0, 3.3, -0.5), rgb(226, 150, 80), M.Fabric, BALL)
		for s = -1, 1, 2 do
			part(m, "Ear", V3(0.36, 0.5, 0.2), at * CFrame.new(s * 0.36, 3.95, -0.5), rgb(200, 122, 60), M.Fabric)
			part(m, "Eye", V3(0.14, 0.24, 0.08), at * CFrame.new(s * 0.24, 3.4, -1.08), rgb(60, 120, 70), M.SmoothPlastic)
		end
		part(m, "Tail", V3(0.4, 0.4, 2), at * CFrame.new(0.9, 1.9, 0.9) * CFrame.Angles(0.2, 0.6, 0), rgb(200, 122, 60), M.Fabric)
	end,
	trainee = function(m: Instance, at: CFrame)
		part(m, "Crate", V3(3, 1.8, 2.4), at * CFrame.new(0, 0.9, 0.4), rgb(170, 130, 84), M.WoodPlanks)
		person(m, at, "trainee", 1.8, 74)
		part(m, "Clipboard", V3(1.2, 1.5, 0.12), at * CFrame.new(0.5, 3.1, -1.9) * CFrame.Angles(-0.7, 0, 0), rgb(240, 236, 224), M.SmoothPlastic)
	end,
}

function Friends.install(X: any): any
	local H: any = {}
	-- (which hall: the first plain one that is done, or the second, by the Gate)
	function H.cleared(inst: any, room: any)
		if not inst.raid or inst.rank ~= 1 or inst.friend or inst.maiden or not First.has(inst, "friend") or room.kind ~= "halls" or room.mid or room.layout.islands then
			return
		end
		inst.friendHalls = (inst.friendHalls or 0) + 1
		if inst.friendHalls <= inst.id % 2 and #inst.rooms > 3 then
			return
		end
		local f = Friends.pick(inst.id)
		inst.friend = f.id
		local L = room.layout
		-- (off the way through, clear of what stands in the hall)
		local at: Vector3 = L.center
		local best = -1
		for _, p in L.spawns or {} do
			local away = math.min((p - (L.near or L.center)).Magnitude, (p - (L.far or L.center)).Magnitude)
			local s = inst.secret
			if away > best and not (s and s.room == room.index and (p - s.at).Magnitude < 14) then
				at, best = p, away
			end
		end
		local face = L.near or L.center
		local base = CFrame.lookAt(V3(at.X, L.floorY, at.Z), V3(face.X, L.floorY, face.Z + 0.01))
		local m = Instance.new("Model")
		m.Name = "GateFriend"
		m:SetAttribute("Friend", f.id)
		BUILD[f.id](m, base)
		if f.creature then
			for k = 1, if f.id == "birds" then 4 else 1 do
				local ok, c = pcall(X.creature, f.creature)
				if ok and c then
					local up = if f.id == "birds" then 2 + k % 2 * 2 else 0
					-- (every block moved with its root, then set down on the floor)
					local root = c.PrimaryPart or c:FindFirstChildWhichIsA("BasePart", true)
					local to = base * CFrame.new((k - 2.5) * (if f.id == "birds" then 2.4 else 0), up, 0) * CFrame.Angles(0, k * 0.7, 0)
					local move = to * (root :: BasePart).CFrame:Inverse()
					local list, low = {}, math.huge
					for _, p in c:GetDescendants() do
						if p:IsA("BasePart") then
							p.Anchored, p.CanCollide = true, false
							p.CFrame = move * p.CFrame
							table.insert(list, p)
							if p.Transparency < 1 then
								low = math.min(low, p.CFrame.Position.Y - p.Size.Y / 2)
							end
						end
					end
					for _, p in list do
						p.CFrame += V3(0, L.floorY + up + 0.1 - low, 0)
					end
					c.Parent = m
				end
			end
		end
		-- a warm light over it, so it is seen from the hall's door
		local lamp = part(m, "FriendLight", V3(1, 1, 1), base * CFrame.new(0, 8, 0), rgb(255, 224, 160), M.Neon, BALL)
		lamp.Transparency = 0.35
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = rgb(255, 224, 160), 26, 1.4, false
		light.Parent = lamp
		m.Parent = L.holder or X.folder
		inst.friendModel = m
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = f.offer
		prompt.ObjectText = f.who
		prompt.HoldDuration = 0.4
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = part(m, "Say", V3(1, 1, 1), base * CFrame.new(0, 2, -2), rgb(255, 255, 255), M.SmoothPlastic)
		prompt.Parent.Transparency = 1
		-- (a kindness each, for everyone in the party; the crystals once)
		local met = {}
		local function greet(player: Player)
			if met[player] or inst.done and inst.state == "lost" then
				return
			end
			met[player] = true
			X.say(inst, f.line, "party", f.who)
			if f.heal > 0 then
				X.heal(inst, player, f.heal)
			end
			if f.crystals > 0 and not inst.friendPaid then
				inst.friendPaid = true
				X.crystals(inst, (base * CFrame.new(0, 0, -4)).Position, f.crystals, L.floorY)
			end
		end
		local okP, err = pcall(function()
			prompt.Triggered:Connect(greet)
		end)
		if not okP then
			warn("[DungeonFriends] " .. tostring(err))
		end
		inst.greet = greet
		X.say(inst, "There's somebody in here, and it isn't a monster.", "party")
	end
	return H
end

return Friends
