--[[
	LAMPS (BitLeveling, client): how many of the world's lamps burn at once, on this device.

	A real light is one of the dearest things to draw. So of all the lamps the server built, only the
	nearest few burn (client/Graphics sets how many, by level); the lamp itself still glows, it just
	stops lighting the floor. A lamp that is already on keeps its place a little longer than one that
	isn't, so none of them flickers as you walk.

	  always on    a boss's own light and the light of a way out (the builder marks them "KeepLamp")
	  never ours   a spell's light, a monster's, a player's: only lamps handed over with Lamps.add

		Lamps.add(list, light, holder)   -- a list is any table the caller keeps
		Lamps.pick(list, at)             -- a few times a second: on and off, the nearest first
		Lamps.city(folder)               -- the city's street lamps, watched from here on
		Lamps.restore(list)              -- every one on again that the server has on
]]

local Lamps = {}

Lamps.COUNT = 90 -- the most that burn at once
Lamps.FAR = 260 -- and never one further off than this
Lamps.KEEP = 380 -- (a boss's and a way out's: this far)
Lamps.STAY = 0.86 -- (one that is on counts as this much nearer)

-- `want`: the server's own on and off (the street lamps come on at dusk), `mine`: what we last set
function Lamps.add(list: any, light: any, holder: BasePart)
	if list[light] then
		return
	end
	local rec = { holder = holder, want = light.Enabled, mine = light.Enabled, keep = light:GetAttribute("KeepLamp") == true }
	list[light] = rec
	pcall(function()
		light:GetPropertyChangedSignal("Enabled"):Connect(function()
			if light.Enabled ~= rec.mine then
				rec.want, rec.mine = light.Enabled, light.Enabled
			end
		end)
	end)
end

local function set(light: any, rec: any, on: boolean)
	rec.mine = on
	if light.Enabled ~= on then
		light.Enabled = on
	end
end

function Lamps.pick(list: any, at: Vector3): number
	local near = {}
	local burning = 0
	for light, rec in list do
		if not light.Parent or not rec.holder.Parent then
			list[light] = nil
		elseif rec.want then
			local d = (rec.holder.Position - at).Magnitude * (if light.Enabled then Lamps.STAY else 1)
			if rec.keep then
				local on = d < Lamps.KEEP
				set(light, rec, on)
				burning += if on then 1 else 0
			elseif d < Lamps.FAR then
				table.insert(near, { light = light, rec = rec, d = d })
			else
				set(light, rec, false)
			end
		end
	end
	if #near > Lamps.COUNT then
		table.sort(near, function(a, b)
			return a.d < b.d
		end)
	end
	for i, e in near do
		set(e.light, e.rec, i <= Lamps.COUNT)
	end
	return burning + math.min(#near, Lamps.COUNT)
end

function Lamps.restore(list: any)
	for light, rec in list do
		if light.Parent and rec.want then
			set(light, rec, true)
		end
	end
end

local city: any = setmetatable({}, { __mode = "k" })
local watching = false
function Lamps.city(folder: Instance)
	if watching then
		return
	end
	watching = true
	local function look(d: Instance)
		if (d:IsA("PointLight") or d:IsA("SpotLight")) and d.Parent and d.Parent:IsA("BasePart") then
			Lamps.add(city, d, d.Parent :: BasePart)
		end
	end
	folder.DescendantAdded:Connect(look)
	task.spawn(function()
		for i, d in folder:GetDescendants() do
			if i % 400 == 0 then
				task.wait()
			end
			look(d)
		end
		while folder.Parent do
			local cam = workspace.CurrentCamera
			if cam then
				pcall(Lamps.pick, city, cam.CFrame.Position)
			end
			task.wait(0.4)
		end
		watching = false
	end)
end

return Lamps
