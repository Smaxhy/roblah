--[[
	A BODY KEEPS ITS SHAPE AND ITS COLORS, HOWEVER MANY EFFECTS ARE ON IT (client/BodyLight).
		lune run tests/body_light_check
	The owner sent a picture of a totally white figure at "Opening Strike", a mage boss washed out with a
	white outline, and a raised army glowing like lamps.
	  1. every Highlight anybody lays over a body is held: a white one shows two thirds of it, a strong color
	     half, a dark shadow is left alone; none through a wall, no thick white line
	  2. two bright ones never add up, and the first is seen again once the second is gone
	  3. a fade goes on as it was asked
	  4. ten monsters in one place, all casting, and a flash on top: what reaches each stays under the limit;
	     alone again, each has its own light back; the lamps of the place are never touched
	  5. the code that lays them asks for little in the first place
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local Loader = require("./loader")
local V3, C3 = roblox.Vector3, roblox.Color3
local fails = 0
local function check(ok: any, what: string)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	fails += if ok then 0 else 1
end

-- a small world with signals
local function signal(): any
	local s = { list = {} }
	function s:Connect(f)
		local c = { f = f }
		function c:Disconnect()
			s.list[c] = nil
		end
		s.list[c] = true
		return c
	end
	function s:fire(...)
		for c in table.clone(s.list) do
			c.f(...)
		end
	end
	return s
end
local IS = { Part = { BasePart = true }, Camera = {}, Folder = {}, Workspace = {} }
local world: any
local added = signal()
local function make(class: string, props: any, parent: any?): any
	local P = table.clone(props or {})
	local o: any = { kids = {}, attr = P.attr or {}, changed = {}, AncestryChanged = signal() }
	P.attr = nil
	local m = {}
	function m:IsA(c)
		return c == class or (IS[class] or {})[c] == true
	end
	function m:GetAttribute(k)
		return o.attr[k]
	end
	function m:FindFirstChildOfClass(c)
		for k in o.kids do
			if k:IsA(c) then
				return k
			end
		end
		return nil
	end
	function m:FindFirstChild(n)
		for k in o.kids do
			if k.Name == n then
				return k
			end
		end
		return nil
	end
	function m:GetDescendants()
		local out = {}
		for k in o.kids do
			table.insert(out, k)
			for _, d in k:GetDescendants() do
				table.insert(out, d)
			end
		end
		return out
	end
	function m:GetPropertyChangedSignal(k)
		o.changed[k] = o.changed[k] or signal()
		return o.changed[k]
	end
	function m:IsDescendantOf(a)
		local p = P.Parent
		while p do
			if p == a then
				return true
			end
			p = p.Parent
		end
		return false
	end
	function m:Destroy()
		self.Parent = nil
	end
	local self
	self = setmetatable({}, {
		__index = function(_, k)
			if k == "AncestryChanged" then
				return o.AncestryChanged
			elseif k == "ClassName" then
				return class
			elseif k == "_kids" then
				return o.kids
			end
			return if m[k] then m[k] else P[k]
		end,
		__newindex = function(_, k, v)
			local was = P[k]
			if k == "Parent" then
				if was then
					was._kids[self] = nil
				end
				P.Parent = v
				if v then
					v._kids[self] = true
					if v == world or v:IsDescendantOf(world) then
						added:fire(self)
						for _, d in self:GetDescendants() do
							added:fire(d)
						end
					end
				end
				o.AncestryChanged:fire()
				return
			end
			if was ~= v then
				P[k] = v
				if o.changed[k] then
					o.changed[k]:fire()
				end
			end
		end,
	})
	if parent then
		self.Parent = parent
	end
	return self
end
world = make("Workspace", { Name = "Workspace", DescendantAdded = added })
world.CurrentCamera = make("Camera", { CFrame = { Position = V3.new(0, 10, 20) } }, world)
Loader.globals = {
	Vector3 = V3, Color3 = C3, Enum = roblox.Enum, warn = function(t)
		check(false, t)
	end,
	game = { GetService = function(_, n)
		return if n == "Workspace" then world else { Heartbeat = { Connect = function() end } }
	end },
}
local BL = Loader.require(Loader.preload(Loader.node("src/client", "Client", nil)).BodyLight)
BL.start()
local WHITE = C3.new(1, 1, 1)
local function body(x: number): (any, any, any)
	local m = make("Model", { attr = { Gait = "biped" } })
	local root = make("Part", { Name = "HumanoidRootPart", Position = V3.new(x, 3, 0) }, m)
	make("Humanoid", {}, m)
	local l = make("PointLight", { Brightness = 0.9, Range = 10, Enabled = true }, root)
	m.Parent = world
	return m, root, l
end
local function lay(m: any, color: any, fill: number, line: number): any
	return make("Highlight", { Enabled = true, FillColor = color, FillTransparency = fill, OutlineColor = color, OutlineTransparency = line }, m)
end

print("1. one Highlight")
local m = body(0)
local h = lay(m, WHITE, 0, 0)
check(h.FillTransparency >= 0.69, string.format("all white is asked for: %.2f of the body still shows", h.FillTransparency))
check(math.max(h.FillColor.R, h.FillColor.G, h.FillColor.B) < 0.9 and h.OutlineTransparency >= 0.29, "no pure white, no thick white line")
check(h.DepthMode == roblox.Enum.HighlightDepthMode.Occluded, "and nothing of it through a wall")
h:Destroy()
local red = lay(m, C3.fromRGB(200, 30, 30), 0, 0.5)
check(math.abs(red.FillTransparency - 0.5) < 0.02, "a strong color covers half of it")
red:Destroy()
local dark = lay(m, C3.fromRGB(20, 15, 32), 0, 0.3)
check(dark.FillTransparency == 0, "a shadow in the mist stays a shadow")
dark:Destroy()
local door = make("Part", { Name = "Door" }, world)
local mark = lay(door, WHITE, 0, 0)
check(mark.FillTransparency == 0, "what isn't a body is nobody's business here")

print("2. more than one")
local elite = lay(m, C3.fromRGB(255, 200, 90), 0.85, 0.05)
local flash = lay(m, WHITE, 0.05, 0)
local later = lay(m, C3.fromRGB(190, 120, 255), 0.4, 0)
local most = 0
for _, x in { elite, flash, later } do
	most += 1 - x.FillTransparency
end
check(most <= 0.51, string.format("three at once cover %.2f of it, all together", most))
later:Destroy()
flash:Destroy()
check(math.abs(elite.FillTransparency - 0.85) < 0.01, "and the elite's own is seen again when they are gone")
elite:Destroy()

print("3. a fade")
local f = lay(m, WHITE, 0.05, 0)
local seen = {}
for i = 1, 10 do
	f.FillTransparency = 0.05 + 0.95 * i / 10
	table.insert(seen, f.FillTransparency)
end
check(seen[10] == 1 and seen[8] > 0.8 and seen[1] >= 0.69, "it fades to nothing as it was asked")
f:Destroy()

print("4. lights")
local function felt(at: any, list: { any }): number
	local all = 0
	for _, l in list do
		local d = (l.Parent.Position - at).Magnitude
		if l.Enabled and d < l.Range then
			all += l.Brightness * (1 - d / l.Range) ^ 2
		end
	end
	return all
end
local glow, where = {}, {}
for i = 1, 10 do
	local mm, root, l = body(i * 0.4)
	table.insert(glow, l)
	table.insert(where, { mm, root })
	l.Brightness = 4
end
local lampAt = make("Part", { Name = "Lamp", Position = V3.new(0, 9, 0) }, world)
local lamp = make("PointLight", { Brightness = 3, Range = 50, Enabled = true, attr = { DungeonLamp = true } }, lampAt)
local fx = make("Folder", { Name = "CombatFx" }, world)
local spot = make("Part", { Name = "FlareLight", Position = V3.new(1, 3, 0) }, fx)
local flare = make("PointLight", { Brightness = 8, Range = 20, Enabled = true }, spot)
local before = felt(where[5][2].Position, glow)
BL.step()
local worst, flash2 = 0, 0
for _, w in where do
	worst = math.max(worst, felt(w[2].Position, glow))
	flash2 = math.max(flash2, felt(w[2].Position, { flare }))
end
check(worst <= BL.GLOW + 0.05 and before > 20, string.format("ten casting in one place: %.1f reached each, now %.2f", before, worst))
check(flash2 <= BL.FLASH + 0.05, string.format("the flash on top of them: %.2f", flash2))
check(lamp.Brightness == 3, "the place's lamp is as it was")
glow[1].Brightness = 3.9
check(glow[1].Brightness < 1, "what one writes a moment later is held as it is written")
flare.Brightness = 0
check(flare.Brightness == 0, "a flash goes out when it is told to")
for i = 2, 10 do
	where[i][1]:Destroy()
end
for _ = 1, 30 do
	BL.step()
end
check(glow[1].Brightness > 1, string.format("alone again it has its light back (%.2f)", glow[1].Brightness))

print("5. what is asked for")
local white = {}
local function scan(dir: string)
	for _, n in fs.readDir(dir) do
		local p = dir .. "/" .. n
		if fs.isDir(p) then
			scan(p)
		elseif string.sub(n, -5) == ".luau" and n ~= "BodyLight.luau" then
			local s = fs.readFile(p)
			for at in string.gmatch(s, '()Instance%.new%("Highlight"%)') do
				local near = string.sub(s, at, at + 500)
				local fill = tonumber(string.match(near, "FillTransparency = (%d?%.?%d+)"))
				if string.find(near, "FillColor = [%w%s]*WHITE") and fill and fill < 0.3 then
					table.insert(white, p)
				end
			end
		end
	end
end
scan("src/client")
scan("src/server/HunterLive")
check(#white == 0, "no white Highlight that hides a body is written anywhere " .. table.concat(white, ", "))

print(if fails == 0 then "\nall good" else "\n" .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
