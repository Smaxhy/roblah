-- WEAPONS THAT NOBODY HOLDS (Hunter/WeaponStand, client/WeaponRacks), each place they hang as a picture, on the
-- real client with its real meshes:
--   lune run tools/bench/rack_sheet.luau OUTDIR [forge1,forge2,forge3,mine,stall,room,home,place,own,cards]
--   node tools/gui_render/shoot.js --dump OUTDIR --png OUTDIR/png --scale 1
local process = require("@lune/process")
local fs = require("@lune/fs")
local Rig = require("../ui/rig")
local States = require("../ui/states")
States.pack = "BitLeveling"
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local OUT, ONLY = args[1], args[2]
local dumps: { [string]: string } = {}
local h = Rig.boot("pc", { pack = "BitLeveling" })
local function wanted(name: string): boolean
	return ONLY == nil or string.find("," .. ONLY .. ",", "," .. name .. ",", 1, true) ~= nil
end

local function main()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.after then
			pcall(s.after, h)
		end
		if s.name == "hud" then
			break
		end
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	h.wait(1)
	pcall(h.dismissDaily)
	h.clearPending()
	h.closeSheets()
	local roblox = require("@lune/roblox")
	local V, CF, C3, U2 = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.UDim2
	-- (as the app sees an instance)
	local I = {
		new = function(class: string): any
			return h.wrap(roblox.Instance.new(class))
		end,
	}
	local FP = h.require(h.sharedRoot.Hunter.ForgePlace)
	local PI = h.require(h.sharedRoot.Hunter.PlaceInside)
	local HT = h.require(h.sharedRoot.Hunter.HomeThings)
	local Stand = h.require(h.sharedRoot.Hunter.WeaponStand)
	local Racks = h.require(h.clientRoot.WeaponRacks)
	local FigureReady = h.require(h.clientRoot.FigureReady)
	-- a picture of its own over everything
	local function page(name: string, eye: any, at: any, fov: number, build: (any) -> ())
		if not wanted(name) then
			return
		end
		local sg = I.new("ScreenGui")
		sg.Name, sg.DisplayOrder, sg.IgnoreGuiInset = "RackSheet", 900, true
		local vp = I.new("ViewportFrame")
		vp.Size, vp.BackgroundColor3, vp.BorderSizePixel = U2.fromScale(1, 1), C3.fromRGB(96, 104, 120), 0
		vp.Ambient, vp.LightColor, vp.LightDirection = C3.fromRGB(150, 146, 144), C3.fromRGB(235, 226, 214), V.new(-0.4, -1, -0.6)
		vp.ZIndex = 5
		local cam = I.new("Camera")
		-- (by hand: Lune's own lookAt isn't Roblox's)
		local back = (eye - at).Unit
		local right = V.new(0, 1, 0):Cross(back).Unit
		local up = back:Cross(right)
		cam.CFrame, cam.FieldOfView = CF.new(eye.X, eye.Y, eye.Z, right.X, up.X, back.X, right.Y, up.Y, back.Y, right.Z, up.Z, back.Z), fov
		cam.Parent = vp
		vp.CurrentCamera = cam
		vp.Parent = sg
		sg.Parent = h.gui
		build(vp)
		-- (until every weapon in it is whole)
		local t = 0
		while t < 12 do
			h.wait(0.3)
			t += 0.3
			local all = true
			for _, d in vp:GetDescendants() do
				if d:IsA("Model") and d:GetAttribute("Shown") and not FigureReady.whole(d) then
					all = false
				end
			end
			if all and t > 1 then
				break
			end
		end
		h.wait(0.4)
		local n, low = 0, 0
		for _, d in vp:GetDescendants() do
			if d:IsA("Model") and d:GetAttribute("Shown") then
				n += 1
				local arm = d:FindFirstChild("Right Arm")
				if arm and arm.CFrame.Position.Y < -200 then
					low += 1
				end
			end
		end
		print(string.format("%-8s %d weapons, %d still waiting, %.1f s", name, n, low, t))
		dumps[name .. ".json"] = (Rig.dump(h, name, "rack_sheet"))
		sg:Destroy()
		h.wait(0.2)
	end
	local function racksOf(root: any, vp: any)
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Hang") then
				for _, e in Stand.onRack(d) do
					Racks.hang(vp, e.id, e.at, { hang = e.hang, room = e.room })
				end
			end
		end
	end
	for t = 1, 3 do
		page("forge" .. t, V.new(1.1, 6.9, 7.6), V.new(0.1, 3.35, -0.4), 40, function(vp)
			local set = FP.forge(vp, CF.new(), t, { lights = false })
			Racks.fill(set.model, set.hooks, Stand.pick(#set.hooks, { set = set.kind, grade = t + 2, seed = 7 + t }), { room = set.drop })
		end)
	end
	page("stall", V.new(4, 6, 12), V.new(1.4, 4.6, -3), 52, function(vp)
		local set = FP.stall(vp, CF.new(), 2, { lights = false })
		Racks.fill(set.model, set.hooks, Stand.pick(#set.hooks, { set = "wall", grade = 4, seed = 21 }), { room = set.drop })
	end)
	page("room", V.new(2, 6, 10), V.new(0.6, 3.6, -2), 52, function(vp)
		local set = FP.stall(vp, CF.new(), 3, { room = true, lights = false })
		Racks.fill(set.model, set.hooks, Stand.pick(#set.hooks, { set = "wall", grade = 5, seed = 4 }), { room = set.drop })
	end)
	page("fire", V.new(6.5, 6, 11.5), V.new(0, 4.6, 0), 46, function(vp)
		local m = I.new("Model")
		m.Parent = vp
		FP.beacon(m, CF.new(), { lights = false })
		racksOf(m, vp)
	end)
	page("home", V.new(3, 5.6, -11), V.new(0, 3.6, 0), 46, function(vp)
		local m = I.new("Model")
		m.Parent = vp
		HT.put("gearrack", PI.pen(m, CF.new()), HT.STYLE[3], { arms = { "w_starfall_edge_3", "w_heavenrend_2" }, grade = 4 })
		racksOf(m, vp)
	end)
	page("place", V.new(-13, 6.5, 0), V.new(0, 3.2, 0), 46, function(vp)
		local m = I.new("Model")
		m.Parent = vp
		local b = PI.pen(m, CF.new())
		PI.F.rackOf(b, 0, 0, 1, C3.fromRGB(176, 92, 70), 3)
		racksOf(m, vp)
	end)
	page("own", V.new(2, 6.6, -12), V.new(0, 4.2, 0), 60, function(vp)
		for i, id in { "w_starfall_edge_3", "w_wyvern_lance_2", "w_fang_of_the_deep_2" } do
			local m = PI.standing(vp, CF.new((i - 2) * 7, 0, 0), id, {})
			racksOf(m, vp)
		end
	end)
end
local fault: string? = "it never ended"
Rig.run(h, function()
	local ok, err = pcall(main)
	fault = if ok then nil else tostring(err)
end)
if fault then
	print("ERROR " .. fault)
end
fs.writeDir(OUT)
for name, text in dumps do
	fs.writeFile(OUT .. "/" .. name, text)
end
process.exit(if fault then 1 else 0)
