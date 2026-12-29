--!nocheck
-- A CLIENT TO RUN CODE IN, OFFLINE: instances with signals and attributes, a clock that is stepped a frame
-- at a time, task.wait and task.delay on that clock (tests/monster_wear_check). new() -> {
--   Instance, signal, clock(), frame() (one sixtieth of a second), errors, task, os, workspace }
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame

local M = {}
local BASE = { Part = true, WedgePart = true, CornerWedgePart = true, MeshPart = true }
function M.signal()
	local fns = {}
	local n = 0
	return {
		Connect = function(_, fn)
			n += 1
			local k = n
			fns[k] = fn
			return { Disconnect = function() fns[k] = nil end }
		end,
		fire = function(...)
			for k = 1, n do
				if fns[k] then fns[k](...) end
			end
		end,
	}
end
function M.new(): any
	local W: any = { errors = {} }
	local clock, waiting, late = 0, {}, {}
	function W.clock() return clock end
	local function go(t, ...)
		local ok, e = coroutine.resume(t, ...)
		if not ok then table.insert(W.errors, tostring(e)) end
	end
	W.task = {
		wait = function(s)
			local from = clock
			table.insert(waiting, { t = coroutine.running(), at = clock + (s or 0) })
			coroutine.yield()
			return clock - from
		end,
		spawn = function(f, ...)
			local t = if type(f) == "thread" then f else coroutine.create(f)
			go(t, ...)
			return t
		end,
		defer = function(f, ...) table.insert(late, { f = f, at = clock, a = { ... } }) end,
		delay = function(s, f, ...) table.insert(late, { f = f, at = clock + s, a = { ... } }) end,
	}
	W.os = setmetatable({ clock = W.clock }, { __index = os })
	-- (a frame: what waited goes on, what was put off is done)
	function W.frame()
		clock += 1 / 60
		local now, on = waiting, {}
		waiting = {}
		for _, w in now do
			if w.at <= clock + 1e-9 then table.insert(on, w) else table.insert(waiting, w) end
		end
		for _, w in on do go(w.t) end
		local d = late
		late = {}
		for _, x in d do
			if x.at <= clock + 1e-9 then go(coroutine.create(x.f), table.unpack(x.a)) else table.insert(late, x) end
		end
	end

	local Fake, methods, meta = {}, {}, {}
	local function sig(self, name)
		local s = rawget(self, "_s")
		s[name] = s[name] or M.signal()
		return s[name]
	end
	function methods.IsA(self, c)
		local k = rawget(self, "_c")
		return c == k or c == "Instance" or c == "BasePart" and BASE[k] == true or c == "PVInstance" and (k == "Model" or BASE[k] == true)
	end
	function methods.GetAttribute(self, k) return rawget(self, "_a")[k] end
	function methods.SetAttribute(self, k, v)
		local a = rawget(self, "_a")
		if a[k] ~= v then
			a[k] = v
			local s = rawget(self, "_s")["@" .. k]
			if s then s.fire() end
		end
	end
	function methods.GetAttributes(self) return table.clone(rawget(self, "_a")) end
	function methods.GetAttributeChangedSignal(self, k) return sig(self, "@" .. k) end
	function methods.GetPropertyChangedSignal(self, k) return sig(self, k) end
	function methods.GetChildren(self) return table.clone(rawget(self, "_k")) end
	function methods.GetDescendants(self)
		local out = {}
		local function walk(i)
			for _, c in rawget(i, "_k") do
				table.insert(out, c)
				walk(c)
			end
		end
		walk(self)
		return out
	end
	function methods.FindFirstChild(self, n) for _, c in rawget(self, "_k") do if c.Name == n then return c end end return nil end
	function methods.WaitForChild(self, n) return methods.FindFirstChild(self, n) end
	function methods.FindFirstChildOfClass(self, n) for _, c in rawget(self, "_k") do if rawget(c, "_c") == n then return c end end return nil end
	function methods.FindFirstChildWhichIsA(self, n) for _, c in rawget(self, "_k") do if c:IsA(n) then return c end end return nil end
	function methods.IsDescendantOf(self, o) local a = self.Parent while a do if a == o then return true end a = a.Parent end return false end
	function methods.GetFullName(self) return self.Name end
	function methods.GetPivot(self) return self.PrimaryPart.CFrame end
	function methods.AddTag() end
	function methods.Destroy(self)
		for _, c in table.clone(rawget(self, "_k")) do c:Destroy() end
		self.Parent = nil
		rawset(self, "_gone", true)
	end
	function methods.Clone(self)
		local map = {}
		local function copy(i)
			local c = Fake.new(rawget(i, "_c"))
			map[i] = c
			for k, v in rawget(i, "_p") do if k ~= "Parent" then rawget(c, "_p")[k] = v end end
			for k, v in rawget(i, "_a") do rawget(c, "_a")[k] = v end
			for _, k in rawget(i, "_k") do copy(k).Parent = c end
			return c
		end
		local c = copy(self)
		for _, n in map do
			for k, v in rawget(n, "_p") do if k ~= "Parent" and type(v) == "table" and map[v] then rawget(n, "_p")[k] = map[v] end end
		end
		return c
	end
	local EVENTS = { ChildAdded = true, ChildRemoved = true, DescendantAdded = true, AncestryChanged = true, Changed = true }
	meta.__index = function(self, k)
		if methods[k] then return methods[k] end
		if EVENTS[k] then return sig(self, k) end
		if k == "Position" then return rawget(self, "_p").CFrame.Position end
		return rawget(self, "_p")[k]
	end
	local function tell(self, name, ...)
		local s = rawget(self, "_s")[name]
		if s then s.fire(...) end
	end
	meta.__newindex = function(self, k, v)
		local p = rawget(self, "_p")
		if k == "Parent" then
			local old = p.Parent
			if old == v then return end
			if v and rawget(self, "_gone") then error("The Parent property of " .. p.Name .. " is locked (it was destroyed)", 2) end
			if old then table.remove(rawget(old, "_k"), table.find(rawget(old, "_k"), self)) end
			p.Parent = v
			if v then
				table.insert(rawget(v, "_k"), self)
				tell(v, "ChildAdded", self)
				local a = v
				while a do
					if rawget(a, "_s").DescendantAdded then
						tell(a, "DescendantAdded", self)
						for _, d in methods.GetDescendants(self) do tell(a, "DescendantAdded", d) end
					end
					a = a.Parent
				end
			end
			tell(self, "AncestryChanged", self, v)
			return
		end
		if p[k] == v then return end
		p[k] = v
		tell(self, k)
		tell(self, "Changed", k)
	end
	function Fake.new(c: string): any
		local base: any = if BASE[c] then { Transparency = 0, LocalTransparencyModifier = 0, Size = V3.new(1, 1, 1), CFrame = CF.new(), Anchored = false, Color = roblox.Color3.new(0.6, 0.6, 0.6), Material = roblox.Enum.Material.Plastic, CastShadow = true, Reflectance = 0 }
			elseif c == "Humanoid" then { Health = 100, MaxHealth = 100, HipHeight = 0 } else {}
		base.Name = c
		return setmetatable({ _c = c, _p = base, _a = {}, _k = {}, _s = {} }, meta)
	end
	W.Instance = Fake
	W.workspace = Fake.new("Workspace")
	return W
end
return M
