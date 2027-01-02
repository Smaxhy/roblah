--[[
	IS THIS FIGURE WHOLE? A character is built from plain parts, and its body, hair, clothes and
	weapon become models over the next moments (Hunter/KitFromData, Hunter/GarbClient,
	client/KitDresser). Shown meanwhile it looks half built: a sleeve without an arm, a head
	without hair. Whoever shows a figure asks here first, and waits a little.

		FigureReady.count(model, dressed?) -> done, total     how many of its pieces are what they'll
		                                            be (dressed: its clothes alone. A beast or a weapon
		                                            whose model is still to come is whole as parts)
		FigureReady.ready(model) -> boolean         all of them (or this device can't: then it's as
		                                            whole as it will ever be)
		FigureReady.standing(model) -> boolean      ready, or whole in Roblox's own parts while its meshes are
		                                            on their way: nothing of it is missing, it is only
		                                            simpler (they change places in one go when they're there)
		FigureReady.wait(model, max) -> boolean     yields until it's ready, at most `max` seconds
		FigureReady.plain(model) -> Model?          the same figure standing still, in Roblox's own parts
		                                            (Hunter/GarbWedges; or six plain limbs in its
		                                            colours): what stands there meanwhile
		FigureReady.present(world, model, opts?)    puts it into a picture's world without its half-built
		                                            moments: what stood there stays (nobody yet: the
		                                            plain body) until it's whole, opts.max seconds at
		                                            most (3), then they change places in one frame. A
		                                            newer one takes over from one still on its way
		FigureReady.change(world, model) -> Model?  the same for somebody who stands there already, in the next
		                                            haircut or another coat: only what differs changes
		                                            hands, on the figure standing there (-> that figure;
		                                            `model` is used up). nil: it differs in more than
		                                            what it wears (its size, its weapon): present() it
		FigureReady.refused(what) -> boolean        this device can't make them ("arms": weapons, "garb":
		                                            clothes): nothing more will come
		FigureReady.whole(item) -> boolean          an item on its own (a weapon, a boot, an armour):
		                                            every mesh it is made of is there. Without them it's a
		                                            few plain blocks, or nothing at all
		FigureReady.hurry(model)                    its weapon's shapes are made before anybody else's
		FigureReady.late(model, max, there?)        a figure already standing in a scene: nobody sees it until
		                                            it's whole (`max` seconds at most), then there()
	It only reads: how a body is dressed is the outfits' business.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FigureReady = {}
FigureReady.LIMBS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
FigureReady.PLAIN = 180 -- parts, the one that stands there meanwhile

local function hunter(name: string): any
	local ok, m = pcall(function()
		return require((ReplicatedStorage :: any):FindFirstChild("LifeSim").Hunter[name]) :: any
	end)
	return if ok then m else nil
end

function FigureReady.count(model: Instance, dressed: boolean?): (number, number)
	local Garb, Lib, Kit = hunter("GarbClient"), hunter("MeshLibrary"), hunter("KitFromData")
	-- (its clothes aren't modelled here: the device can't, or nothing does it)
	local garbOff = not Garb or Garb.failed == true
	if not garbOff and Garb.ready ~= true then
		pcall(function()
			local any = 0
			for _, n in Garb.stats().figures do
				any += n
			end
			garbOff = any == 0
		end)
	end
	local state = if Kit then Kit.state("kit") else "none"
	local coming = Lib and Lib.coming
	-- (nobody is building any: a weapon stays the parts it is)
	local arms = Kit and Kit.arms and Kit.arms() and state ~= "idle" and state ~= "failed" and state ~= "none"
	-- (no mesh is ever made here, or there's no room for all of its: it's whole once its clothes stand
	-- there in Roblox's own parts, Hunter/GarbWedges)
	local fig = Garb and Garb.figs and Garb.figs[model]
	if Garb and Garb.failed == true then
		garbOff = model:FindFirstChild("GarbWedges") ~= nil or fig ~= nil and fig.shown ~= nil
	elseif fig and fig.spent then
		garbOff = model:FindFirstChild("GarbWedges") ~= nil
	end
	local done, total = 0, 0
	-- (further off, or on a small device, the clothes are one simple mesh a limb: that's whole too)
	local simple = false
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d:GetAttribute("GarbLaid") then
			simple = true
		end
	end
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") or d:GetAttribute("GarbLaid") or d:GetAttribute("KitRole") ~= nil then
			continue
		end
		if d:GetAttribute("GarbMesh") ~= nil then
			total += 1
			if garbOff or simple or d:GetAttribute("GarbDressed") then
				done += 1
			end
		elseif d:GetAttribute("Dressed") then
			total += 1
			done += 1
		elseif d:GetAttribute("KitWeapon") then
			total += 1
			if not arms or dressed then
				done += 1
			end
		elseif state == "building" and not dressed and coming and Lib.roleOf then
			-- (only what's still to be made: a part with no model of its own is whole as it is)
			local ok, role = pcall(Lib.roleOf, d)
			if ok and role and coming(role) then
				total += 1
			end
		end
	end
	if state == "waiting" and not dressed then
		total += 1
	end
	return done, total
end

function FigureReady.ready(model: Instance): boolean
	local ok, done, total = pcall(FigureReady.count, model)
	return not ok or done >= total
end

function FigureReady.standing(model: Instance): boolean
	-- (Hunter/GarbWedges: all it wears, its hair and its face, in a few dozen parts)
	local box = model:FindFirstChild("GarbWedges")
	return (box ~= nil and #box:GetChildren() > 0) or FigureReady.ready(model)
end

function FigureReady.wait(model: Instance, max: number): boolean
	local by = os.clock() + max
	while os.clock() < by do
		if FigureReady.ready(model) then
			return true
		end
		task.wait(0.1)
	end
	return FigureReady.ready(model)
end

-- (a film asks for forty weapons at once, and whoever asked last is served first: yours came at the end)
function FigureReady.hurry(model: Instance)
	local Lib, Kit = hunter("MeshLibrary"), hunter("KitFromData")
	if not Lib or not Lib.roleOf or not Kit or not Kit.arm then
		return
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("KitWeapon") and not d:GetAttribute("Dressed") then
			local ok, role = pcall(Lib.roleOf, d)
			if ok and role then
				pcall(Kit.arm, role, true)
			end
		end
	end
end

function FigureReady.refused(what: string): boolean
	if what == "garb" then
		local Garb = hunter("GarbClient")
		return Garb ~= nil and Garb.failed == true
	end
	local Kit = hunter("KitFromData")
	-- (no meshes, but fitted shapes in their place: Hunter/SolidKit)
	if not (Kit and Kit.arms) or Kit.solid then
		return false
	end
	return Kit.state("kit") == "failed" or (Kit.state("kit") ~= "none" and not Kit.arms())
end

function FigureReady.whole(item: Instance): boolean
	local Garb, Kit = hunter("GarbClient"), hunter("KitFromData")
	local garb = Garb ~= nil and (Garb.ready == true or Garb.failed == true)
	local arms = Kit ~= nil and Kit.arms ~= nil and Kit.state("kit") ~= "none" and Kit.state("kit") ~= "idle"
	-- (small, or on a small device, clothes are one simple mesh a limb)
	for _, d in item:GetChildren() do
		if d:IsA("BasePart") and d:GetAttribute("GarbLaid") then
			garb = false
			break
		end
	end
	for _, d in item:GetDescendants() do
		if not d:IsA("BasePart") or d:GetAttribute("GarbLaid") or d:GetAttribute("KitRole") ~= nil then
			continue
		elseif garb and d:GetAttribute("GarbMesh") ~= nil and not d:GetAttribute("GarbDressed") then
			return false
		elseif arms and d:GetAttribute("KitWeapon") and not d:GetAttribute("MeshFine") and not d:GetAttribute("Dressed") then
			return false
		end
	end
	return true
end

function FigureReady.plain(model: Instance): Model?
	-- (what it wears, in a few parts, made at once)
	local Wedges = hunter("GarbWedges")
	local okW, dressed = pcall(function(): any
		return if Wedges and model:FindFirstChild("Torso") then Wedges.still(model, FigureReady.PLAIN) else nil
	end)
	local worn: any = if okW then dressed else nil
	local out = worn or Instance.new("Model")
	out.Name = "PlainBody"
	for _, name in FigureReady.LIMBS do
		local limb = model:FindFirstChild(name)
		if limb and limb:IsA("BasePart") and (name == "Head" or not worn) then
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.Material = Enum.Material.SmoothPlastic
			p.Size, p.CFrame, p.Color = limb.Size, limb.CFrame, limb.Color
			if name == "Head" then
				-- (R6's round head)
				local m = Instance.new("SpecialMesh")
				m.MeshType = Enum.MeshType.Head
				m.Scale = Vector3.new(1.25, 1.25, 1.25)
				p.Size = Vector3.new(2, 1, 1) * (limb.Size.Y / 1)
				m.Parent = p
				p:SetAttribute("KitBlock", true)
			end
			p.Parent = out
		end
	end
	if #out:GetChildren() == 0 then
		out:Destroy()
		return nil
	end
	return out
end

local places: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any
local AWAY = Vector3.new(0, -400, 0)
function FigureReady.present(world: Instance, model: Model, opts: any?)
	local o = opts or {}
	local at = places[world]
	if not at then
		at = {}
		places[world] = at
	end
	if at.next then
		at.next:Destroy()
		at.next = nil
	end
	if not (at.shown and at.shown.Parent == world) then
		at.shown = FigureReady.plain(model)
		if at.shown then
			at.shown.Parent = world
		end
	end
	local home = model:GetPivot()
	at.next = model
	local Garb = hunter("GarbClient")
	if Garb and Garb.rush then
		Garb.rush(model)
	end
	model:PivotTo(home + AWAY)
	model.Parent = world
	task.spawn(function()
		task.wait() -- (whoever dresses it hears of it first)
		local by = os.clock() + (o.max or 3)
		while at.next == model and model.Parent == world and os.clock() < by and not FigureReady.ready(model) do
			task.wait(0.05)
		end
		if at.next ~= model or model.Parent ~= world then
			return
		end
		at.next = nil
		model:PivotTo(home)
		if at.shown then
			at.shown:Destroy()
		end
		at.shown = model
		if o.onShown then
			pcall(o.onShown)
		end
	end)
end

-- what of a figure no change of clothes touches, in a line: its weapon, its plain parts
local function restOf(model: Instance): string
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("GarbMesh") == nil and d:GetAttribute("GarbLaid") == nil and d:GetAttribute("KitRole") == nil and not d:FindFirstAncestor("GarbWedges") then
			local s = d.Size
			-- (a limb's colour goes with the clothes: R6Rig.change)
			local limb = d.Parent == model and table.find(FigureReady.LIMBS, d.Name) ~= nil
			table.insert(out, string.format("%s %.2f %.2f %.2f %s %s", d.Name, s.X, s.Y, s.Z, tostring(d:GetAttribute("MeshId")), if limb then "" else (d :: BasePart).Color:ToHex()))
		end
	end
	table.sort(out)
	return table.concat(out, "\n")
end
function FigureReady.change(world: Instance, model: Model): Model?
	local at = places[world]
	local stands = at and not at.next and at.shown
	local Rig, Garb = hunter("R6Rig"), hunter("GarbClient")
	if not (stands and stands.Parent == world and stands:GetAttribute("R6Look") and Rig and Rig.change and Garb) or Garb.failed == true then
		return nil
	end
	local ok, same = pcall(function()
		return stands:GetAttribute("WeaponBase") == model:GetAttribute("WeaponBase") and restOf(stands) == restOf(model)
	end)
	if not (ok and same) then
		return nil
	end
	if Garb.rush then
		Garb.rush(stands)
	end
	Rig.change(stands, model, function(on: { BasePart }): boolean
		local fig = Garb.figs and Garb.figs[stands]
		if not fig or fig.box then
			return true -- (it stands there in Roblox's own parts: those are made again, whole)
		end
		for _, p in on do
			if p.Parent == stands and not p:GetAttribute("GarbDressed") then
				return false
			end
		end
		return true
	end)
	return stands
end

function FigureReady.late(model: Model, max: number, there: (() -> ())?)
	if FigureReady.ready(model) then
		if there then
			there()
		end
		return
	end
	local home = model:GetPivot()
	model:PivotTo(home + AWAY)
	task.spawn(function()
		task.wait() -- (whoever dresses it hears of it first)
		FigureReady.wait(model, max)
		if model.Parent == nil then
			return
		end
		model:PivotTo(home)
		if there then
			pcall(there)
		end
	end)
end

return FigureReady
