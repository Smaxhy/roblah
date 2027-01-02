--[[
	THE PLATE, AS THE SERVER HOLDS IT (docs/DUNGEON_BENEATH.md, "The plate"). 37 six-sided slabs (Beneath/Lay), each a
	Model of three blocks that lie over one another. Any of them cracks, gives way, hangs somewhere else, is put back.
	What holds people up is this file's; how a slab breaks, falls, climbs and heals is drawn by client/Beneath/Place.

		local T = Tiles.new(model, centre, o?)     centre: the middle of the plate, on its floor
		T.warn(i, secs, next?)     cracks for so long. next = { drop = {..} } or { hang = up, secs, tilt, stay }: and then that
		                           (with no next and nobody asking anything more of it, it is whole again a moment later)
		T.drop(i, { back = secs?, heal = secs? })          it gives way. back: and is put back after so long
		T.hang(i, up, { secs?, tilt?, turn?, stay? })      it gives way and hangs `up` studs over the floor. secs: how long the way
		                           there takes (0.9); tilt: degrees it leans, turn: to which side; stay: seconds until it comes home
		T.mend(i?, secs?)          put back (nil: all of them); secs: how long the healing takes (1.2)
		T.solid() -> { i }         the slabs that hold somebody now, wherever they are
		T.state(i) -> s, y, holds  "on" | "warn" | "off" | "hang" | "mend", its height over the floor, does it hold
		T.at(p) -> i?              the slab that holds under a place (nil: a hole, or past the edge). Which slab it would
		                           be, whole or not: Lay.tileAt(x, z)
		T.ground(p) -> y?          the height to stand on there, nil where there is none
		T.safe(p, who?) -> Vector3 the middle of the nearest slab that holds (one that isn't cracking, before one that is)
		T.top(i) -> Vector3        the middle of its top, where it is now
		T.firm(p) -> boolean       may somebody be put back here later? (a slab that lies still)
		T.stop()                   all of it away

	EVERY CHANGE ANSWERS: drop and hang give false when they would leave fewer than Tiles.LEAST slabs to stand on, and
	nothing happens then. A slab NEVER MOVES WITH SOMEBODY ON IT: it gives way, is somewhere else, and can be stood on
	there. It never becomes solid inside a body: it waits until they are out of it, and after Tiles.WAIT they are set on top.

	Each slab is Model `Slab<i>`, tagged BeneathSlab: I, S (the state), Y (its height over the floor), T (server time of the
	change), N (how often it changed), D (seconds the change takes), A (Vector3: lean, side, 0; degrees).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lay = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Beneath"):WaitForChild("Lay")) :: any

local Tiles = {}
Tiles.TAG = "BeneathSlab"
Tiles.LEAST = 3 -- slabs that always hold
Tiles.WAY = 0.9 -- seconds from where it was to where it hangs
Tiles.HEAL = 1.2
Tiles.HOME = 0.5 -- (from where it hung back to its place: it holds there from the first moment)
Tiles.AFTER = 0.7 -- a crack that nothing came of closes this long after
Tiles.WAIT = 1.5 -- somebody in the place where it has to be: so long it waits
Tiles.FEET = 3 -- from a Hunter's root to their soles
Tiles.LEAN = 12 -- degrees at most: everybody can stand on it
Tiles.COLOR = Color3.fromRGB(33, 32, 40)

local V, CF = Vector3.new, CFrame.new

-- is a place (in the slab's own frame) over its six sides, this much wider?
local function over(x: number, z: number, more: number): boolean
	x, z = math.abs(x), math.abs(z)
	local k = (Lay.ACROSS / 2 + more) / (Lay.ACROSS / 2)
	return x <= Lay.ACROSS / 2 * k and z <= Lay.SIDE * k - x / math.sqrt(3)
end
Tiles.over = over

function Tiles.new(model: Instance, centre: Vector3, o: any?): any
	o = o or {}
	local delay_ = o.delay or task.delay
	local now = o.now or function(): number
		return workspace:GetServerTimeNow()
	end
	-- everybody a slab must not appear in: { { at = Vector3 (the root), lift = fn(Vector3) } }
	local bodies = o.bodies or function(): { any }
		local out = {}
		for _, p in game:GetService("Players"):GetPlayers() do
			local ch = p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root then
				table.insert(out, {
					at = root.Position,
					lift = function(to: Vector3)
						pcall(function()
							ch:PivotTo(CF(to) * root.CFrame.Rotation)
							root.AssemblyLinearVelocity = Vector3.zero
						end)
					end,
				})
			end
		end
		return out
	end
	local T: any = { centre = centre, slabs = {}, stopped = false, model = model }
	local slabs = T.slabs

	for _, t in Lay.TILES do
		local m = Instance.new("Model")
		m.Name = "Slab" .. t.i
		local home = CF(centre + V(t.x, 0, t.z)) -- (its frame: the middle of its top)
		local s: any = { i = t.i, model = m, home = home, cf = home, s = "on", y = 0, n = 0, holds = true, parts = {}, off = {} }
		for k, b in Lay.blocks(t.i) do
			local p = Instance.new("Part")
			p.Name = "Block"
			p.Anchored, p.CanTouch, p.CanCollide = true, false, true
			p.Size = V(b.size[1], b.size[2], b.size[3])
			p.Color, p.Material = Tiles.COLOR, Enum.Material.Slate
			-- (the three tops a hair apart: no two faces in one plane)
			s.off[k] = CF(0, -b.size[2] / 2 - (k - 1) * 0.015, 0) * CFrame.Angles(0, b.yaw, 0)
			p.CFrame = home * s.off[k]
			p:SetAttribute("Floor", true)
			p.Parent = m
			s.parts[k] = p
		end
		m.PrimaryPart = s.parts[1]
		m:SetAttribute("I", t.i)
		m:SetAttribute("S", "on")
		m:SetAttribute("Y", 0)
		m:SetAttribute("T", now())
		m:SetAttribute("N", 0)
		m:SetAttribute("D", 0)
		m:SetAttribute("A", Vector3.zero)
		m:AddTag(Tiles.TAG)
		m.Parent = model
		slabs[t.i] = s
	end

	-- a new state: everything that was still going to happen to it is off. Gives the number of the change
	local function change(s: any, state: string, y: number, secs: number, lean: Vector3?): number
		s.n += 1
		s.s, s.y = state, y
		local m = s.model
		-- (S last: whoever listens for it finds the rest already there)
		m:SetAttribute("Y", y)
		m:SetAttribute("D", secs)
		m:SetAttribute("A", lean or Vector3.zero)
		m:SetAttribute("T", now())
		m:SetAttribute("N", s.n)
		m:SetAttribute("S", state)
		return s.n
	end
	-- (the Gate can be gone while a slab is still on its way: then there is nothing left to move)
	local function lost(s: any): boolean
		return T.stopped or s.model.Parent == nil
	end
	local function later(s: any, n: number, secs: number, f: () -> ())
		delay_(math.max(0, secs), function()
			if not lost(s) and s.n == n then
				f()
			end
		end)
	end
	local function holds(s: any, yes: boolean)
		s.holds = yes
		for _, p in s.parts do
			p.CanCollide = yes
			p.CanQuery = yes
		end
	end
	local function put(s: any, cf: CFrame)
		s.cf = cf
		for k, p in s.parts do
			p.CFrame = cf * s.off[k]
		end
	end
	-- who is where this slab would be
	local function inside(cf: CFrame): { any }
		local out = {}
		for _, b in bodies() do
			local q = cf:PointToObjectSpace(b.at)
			if q.Y - Tiles.FEET < -0.6 and q.Y + 2.2 > -Lay.THICK - 0.4 and over(q.X, q.Z, 2.2) then
				table.insert(out, b)
			end
		end
		return out
	end
	-- it is there and can be stood on, as soon as nobody is in the way
	local function settle(s: any, n: number, cf: CFrame, done: (() -> ())?, waited: number?)
		local w = waited or 0
		local who = inside(cf)
		if #who > 0 then
			if w < Tiles.WAIT then
				later(s, n, 0.1, function()
					settle(s, n, cf, done, w + 0.1)
				end)
				return
			end
			for _, b in who do
				if b.lift then
					local q = cf:PointToObjectSpace(b.at)
					b.lift((cf * CF(q.X, 0, q.Z)).Position + V(0, Tiles.FEET + 0.5, 0))
				end
			end
		end
		put(s, cf)
		holds(s, true)
		if done then
			done()
		end
	end
	local function spare(): number
		local n = 0
		for _, s in slabs do
			n += if s.holds then 1 else 0
		end
		return n
	end

	function T.state(i: number): (string?, number?, boolean?)
		local s = slabs[i]
		if not s then
			return nil
		end
		return s.s, s.y, s.holds
	end
	function T.warn(i: number, secs: number?, next_: any?): boolean
		local s = slabs[i]
		if not s or lost(s) or not s.holds then
			return false
		end
		local d = secs or 1
		local was = s.s
		local y, lean = s.y, s.model:GetAttribute("A")
		if was == "warn" then
			was = s.was
		end
		local n = change(s, "warn", y, d, lean)
		s.was = was
		later(s, n, d, function()
			if next_ and next_.drop then
				if T.drop(i, next_.drop) then
					return
				end
			elseif next_ and next_.hang then
				if T.hang(i, next_.hang, next_) then
					return
				end
			end
			later(s, n, Tiles.AFTER, function()
				change(s, if was == "hang" then "hang" else "on", y, 0.4, lean)
			end)
		end)
		return true
	end
	function T.drop(i: number, a: any?): boolean
		local s = slabs[i]
		if not s or lost(s) or s.s == "off" or (s.holds and spare() <= Tiles.LEAST) then
			return false
		end
		a = if type(a) == "table" then a else {}
		holds(s, false)
		local n = change(s, "off", s.y, 1, s.model:GetAttribute("A"))
		if a.back then
			later(s, n, a.back, function()
				T.mend(i, a.heal)
			end)
		end
		return true
	end
	function T.hang(i: number, up: number, a: any?): boolean
		local s = slabs[i]
		if not s or lost(s) or (s.holds and spare() <= Tiles.LEAST) then
			return false
		end
		a = if type(a) == "table" then a else {}
		local lean = V(math.clamp(tonumber(a.tilt) or 0, -Tiles.LEAN, Tiles.LEAN), tonumber(a.turn) or (i * 77) % 360, 0)
		local secs = math.max(0.1, tonumber(a.secs) or Tiles.WAY)
		local t = math.rad(lean.Y)
		local cf = s.home * CF(0, up, 0) * CFrame.fromAxisAngle(V(math.cos(t), 0, math.sin(t)), math.rad(lean.X))
		holds(s, false)
		local n = change(s, "hang", up, secs, lean)
		later(s, n, secs, function()
			settle(s, n, cf)
		end)
		if a.stay then
			later(s, n, secs + a.stay, function()
				T.mend(i, a.heal)
			end)
		end
		return true
	end
	local function mend(s: any, secs: number?)
		if lost(s) or s.s == "on" or s.s == "mend" then
			return
		end
		if s.s == "warn" and s.was ~= "hang" then
			change(s, "on", 0, secs or 0.4)
			return
		end
		if s.s == "off" then
			local d = math.max(0.1, secs or Tiles.HEAL)
			local n = change(s, "mend", 0, d)
			later(s, n, d, function()
				settle(s, n, s.home, function()
					change(s, "on", 0, 0)
				end)
			end)
			return
		end
		-- (it hung: whoever stood on it falls, and it is already there to land on)
		holds(s, false)
		local n = change(s, "on", 0, math.min(secs or Tiles.HOME, Tiles.HOME))
		settle(s, n, s.home)
	end
	function T.mend(i: number?, secs: number?)
		if T.stopped then
			return
		end
		if i then
			if slabs[i] then
				mend(slabs[i], secs)
			end
			return
		end
		for _, s in slabs do
			mend(s, secs)
		end
	end
	function T.solid(): { number }
		local out = {}
		for i, s in slabs do
			if s.holds then
				table.insert(out, i)
			end
		end
		return out
	end
	function T.top(i: number): Vector3
		return slabs[i].cf.Position
	end

	-- the height of its top over a place, or nil beside it
	local function face(s: any, p: Vector3): number?
		local up = s.cf.UpVector
		local c = s.cf.Position
		local y = c.Y - (up.X * (p.X - c.X) + up.Z * (p.Z - c.Z)) / up.Y
		local q = s.cf:PointToObjectSpace(V(p.X, y, p.Z))
		return if over(q.X, q.Z, 0.05) then y else nil
	end
	local function under(p: Vector3): (any, number?)
		local best, by = nil, nil
		for _, s in slabs do
			if s.holds then
				local y = face(s, p)
				if y and y <= p.Y + 1 and (by == nil or y > by) then
					best, by = s, y
				end
			end
		end
		return best, by
	end
	function T.at(p: Vector3): number?
		local s = under(p)
		return s and s.i
	end
	function T.ground(p: Vector3): number?
		local _, y = under(p)
		return y
	end
	function T.firm(p: Vector3): boolean
		local s = under(p)
		return s ~= nil and s.s == "on"
	end
	function T.safe(p: Vector3): Vector3
		local best, bd = nil, math.huge
		for _, s in slabs do
			if s.holds then
				local c = s.cf.Position
				local d = math.sqrt((c.X - p.X) ^ 2 + (c.Z - p.Z) ^ 2) + (if s.s == "on" then 0 else 1000) + math.abs(s.y) * 2
				if d < bd then
					best, bd = s, d
				end
			end
		end
		return if best then best.cf.Position else centre -- (LEAST: there is always one)
	end
	function T.stop()
		if T.stopped then
			return
		end
		T.stopped = true
		for _, s in slabs do
			s.holds = false
			if s.model.Parent ~= nil then -- (else it went with its Gate)
				s.model:RemoveTag(Tiles.TAG)
				s.model:Destroy()
			end
		end
	end
	return T
end

return Tiles
