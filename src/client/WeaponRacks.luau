--[[
	THE WEAPONS ON WALLS AND RACKS, drawn by the client that looks at them (BitLeveling). Each is the game's own
	model with its own meshes and colours (Hunter/WeaponStand builds it, client/KitDresser dresses it), never a
	plain grey bar. Nobody sees one half made: it hangs there once it is whole.

		WeaponRacks.hang(parent, id, at, opts) -> Model?     one, for whoever builds a place on this client
		                                                    (opts: Hunter/WeaponStand.put's)
		WeaponRacks.fill(parent, hooks, ids, opts) -> { Model }   a wall: hooks = { CFrame } (ForgePlace's
		                                                    set.hooks), one weapon a hook
		WeaponRacks.wall(parent, hooks, what, opts)          the same, chosen here (Hunter/WeaponStand.pick)
		WeaponRacks.start()      the racks the server built (tag "WeaponRack"): the ones near you are drawn,
		                         and drawn again when what hangs there changes; the others cost nothing
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Tags = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponRacks = {}

-- how near a rack is drawn, by the player's graphics level; its weapons go again a little farther out
WeaponRacks.RANGE = { low = 42, medium = 70, high = 100 }
WeaponRacks.PATIENCE = 14 -- seconds a weapon's meshes may take before it is built from plain shapes

local AWAY = Vector3.new(0, -400, 0)

local FigureReady = require(script.Parent:WaitForChild("FigureReady")) :: any
local stand: any = nil
local function Stand(): any
	if stand == nil then
		local ok, m = pcall(function()
			return require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("WeaponStand")) :: any
		end)
		stand = if ok then m else nil
	end
	return stand
end

WeaponRacks.stand = Stand -- (Hunter/WeaponStand, once it is there)

function WeaponRacks.hang(parent: Instance, id: string, at: CFrame, opts: any?): Model?
	local W = Stand()
	if not W then
		return nil
	end
	local o = table.clone(opts or {})
	o.plain = o.plain or FigureReady.refused("arms")
	local m: Model? = W.put(parent, id, at, o)
	if not m or o.plain or FigureReady.whole(m) then
		return m
	end
	local model = m :: Model
	local home = model:GetPivot()
	model:PivotTo(home + AWAY)
	task.spawn(function()
		-- (its place may be put away for a while, the Forge's room behind the circle: only what is shown is dressed)
		local waited = 0
		repeat
			local dt = task.wait(0.15)
			if model:IsDescendantOf(game) then
				waited += dt or 0.15
			end
		until model.Parent == nil or FigureReady.whole(model) or FigureReady.refused("arms") or waited > WeaponRacks.PATIENCE
		if model.Parent == nil then
			return
		end
		if FigureReady.whole(model) then
			model:PivotTo(home)
		else
			-- (its meshes won't come: built from its family's own shapes)
			local to = model.Parent
			model:Destroy()
			o.plain = true
			W.put(to, id, at, o)
		end
	end)
	return model
end

function WeaponRacks.fill(parent: Instance, hooks: { CFrame }, ids: { string }, opts: any?): { Model }
	local out = {}
	local o = table.clone(opts or {})
	o.hang = true
	for i, at in hooks do
		local id = ids[i]
		local m = if id then WeaponRacks.hang(parent, id, at, o) else nil
		if m then
			table.insert(out, m)
		end
	end
	return out
end

function WeaponRacks.wall(parent: Instance, hooks: { CFrame }, what: any, opts: any?): { Model }
	local W = Stand()
	return if W then WeaponRacks.fill(parent, hooks, W.pick(#hooks, what), opts) else {}
end

-- ── the server's racks ──────────────────────────────────────────────────────
local racks: { [BasePart]: any } = {}
local folder: Instance? = nil
local function holder(): Instance
	if not folder or folder.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "RackWeapons"
		-- (what this client built itself is dressed as such: client/KitDresser)
		f:SetAttribute("ClientScene", true)
		f.Parent = workspace
		folder = f
	end
	return folder :: Instance
end
local function clear(r: any)
	if r.box then
		r.box:Destroy()
	end
	r.box, r.key = nil, nil
end

function WeaponRacks.look(eye: Vector3)
	local W = Stand()
	if not W then
		return
	end
	local me = Players.LocalPlayer
	local range = WeaponRacks.RANGE[me and me:GetAttribute("Graphics")] or WeaponRacks.RANGE.medium
	for part, r in racks do
		if not part:IsDescendantOf(workspace) then
			clear(r)
			if part.Parent == nil then
				racks[part] = nil
			end
			continue
		end
		local d = (part.Position - eye).Magnitude
		if d > range + (if r.box then 12 else 0) then
			clear(r)
			continue
		end
		local key = part:GetAttribute("Hang")
		if r.key ~= key then
			clear(r)
			r.key = key
			local box = Instance.new("Model")
			box.Name = "Rack"
			box.Parent = holder()
			r.box = box
			for _, e in W.onRack(part) do
				WeaponRacks.hang(box, e.id, e.at, { hang = e.hang, room = e.room })
			end
		end
	end
end

function WeaponRacks.start()
	local W = Stand()
	if not W then
		return
	end
	local function add(part: Instance)
		if part:IsA("BasePart") and not racks[part] then
			racks[part] = {}
		end
	end
	for _, p in Tags:GetTagged(W.TAG) do
		add(p)
	end
	Tags:GetInstanceAddedSignal(W.TAG):Connect(add)
	local slow = 1
	RunService.Heartbeat:Connect(function(dt: number)
		slow += dt
		if slow >= 0.4 then
			slow = 0
			local cam = workspace.CurrentCamera
			if cam then
				WeaponRacks.look(cam.CFrame.Position)
			end
		end
	end)
end

WeaponRacks.racks = racks
return WeaponRacks
