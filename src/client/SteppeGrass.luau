--[[
	THE GRASS OF THE HOLLOW STEPPE (BitLeveling, client). A ring of tufts round the camera: standing close and high
	near you, wide and thin further out, none where a trail runs. Each tuft belongs to its own square of the land
	(the same one stands there every time you come back); squares you leave behind give their tuft to the ones ahead.

	It moves: the wind goes through it in long waves, it bends away from whoever rides through it, and where a pack
	runs hidden in it you see it part (Grass.stir). A phone gets a smaller, thinner ring.

		local G = Grass.new(folder, { short = part, deep = part, far = part }, low)
		G.step(eye, now, dt, full?)     each frame; full: everything at once (arriving)
		G.stir(list)                    { { x, z, r } } in the land's places: something runs there
		G.close()
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HunterShared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(HunterShared:WaitForChild("SteppeLand")) :: any
local Look = require(HunterShared:WaitForChild("SteppeLook")) :: any

local Grass = {}
local V = Vector3.new
local floor, sqrt, max, min, sin, cos, abs = math.floor, math.sqrt, math.max, math.min, math.sin, math.cos, math.abs
local hash = Land.hash

-- how far each ring reaches (studs), and how many squares a frame may change
Grass.RINGS = { near = 118, far = 430 }
Grass.LOW = { near = 62, far = 210 }
Grass.MOVES = 26
Grass.NEAR_W, Grass.FAR_W = 12, 40
Grass.WIND = 66 -- (within this the wind moves every tuft)

local TIP_NEAR = 0.24

-- what stands in a square: nil, or { kind, CFrame, size, color, x, z } (pure)
function Grass.near(gx: number, gz: number): any
	local W = Grass.NEAR_W
	local x, z = (gx + 0.5) * W + (hash(gx, gz, 1) - 0.5) * 4, (gz + 0.5) * W + (hash(gx, gz, 2) - 0.5) * 4
	if not Land.solid(x, z) then
		return nil
	end
	local g = Land.grass(x, z)
	if g < 0.08 or Land.inside(x, z) < 7 then
		return nil
	end
	local y, sx, sz = Land.y(x, z)
	local deep = g > 0.56
	local T = Look.TUFT[if deep then "deep" else "short"]
	local tall = if deep then 0.5 + (g - 0.56) * 1.2 else 0.35 + g * 1.5
	tall *= 0.85 + hash(gx, gz, 3) * 0.32
	local up = V(-sx, 1, -sz).Unit
	local turn = (hash(gx, gz, 4) - 0.5) * 1.5
	local right = V(cos(turn), 0, sin(turn))
	right = (right - up * right:Dot(up)).Unit
	local cf = CFrame.fromMatrix(V(x, y, z), right, up)
	local c = Land.tint(x, z, true):Lerp(Land.C.tip, TIP_NEAR + 0.22 * hash(gx, gz, 5) + g * 0.1)
	return { kind = if deep then "deep" else "short", cf = cf, size = V(1.06, tall, 1.06), color = c, x = x, z = z, h = T.h * tall }
end
function Grass.wide(gx: number, gz: number): any
	local W = Grass.FAR_W
	local x, z = (gx + 0.5) * W + (hash(gx, gz, 1) - 0.5) * 10, (gz + 0.5) * W + (hash(gx, gz, 2) - 0.5) * 10
	if not Land.solid(x, z) or Land.inside(x, z) < 26 then
		return nil
	end
	local g = Land.grass(x, z)
	if g < 0.22 or Land.offTrail(x, z) < 17 or Land.offLake(x, z) < 30 then
		return nil
	end
	local y, sx, sz = Land.y(x, z)
	local up = V(-sx, 1, -sz).Unit
	local right = V(1, sx, 0).Unit
	local tall = 0.42 + g * 1.05
	return { kind = "far", cf = CFrame.fromMatrix(V(x, y - 0.3, z), right, up), size = V(1, tall, 1), color = Land.tint(x, z, true):Lerp(Land.C.tip, TIP_NEAR + 0.05 + 0.16 * hash(gx, gz, 5) + g * 0.1), x = x, z = z, h = 4.4 * tall }
end

function Grass.move(parts: { any }, frames: { CFrame })
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Grass.new(folder: Instance, kinds: any, low: boolean?): any
	local G: any = { live = 0, moved = 0, wind = 1 } -- (wind: how hard it blows, 1 on an ordinary day)
	local RING = if low then Grass.LOW else Grass.RINGS
	local base: { [string]: Vector3 } = {}
	local mid: { [string]: Vector3 } = {}
	for k, p in kinds do
		base[k] = p.Size
		mid[k] = p:GetAttribute("Mid") or V(0, p.Size.Y / 2, 0)
	end
	local free: { [string]: { any } } = { short = {}, deep = {}, far = {} }
	local FAR_OFF = CFrame.new(0, -4000, 0)
	local rings = {
		{ w = Grass.NEAR_W, from = 0, r = RING.near, make = Grass.near, on = {}, n = 0, at = nil :: any },
		{ w = Grass.FAR_W, from = RING.near - 22, r = RING.far, make = Grass.wide, on = {}, n = 0, at = nil :: any },
	}
	local stirs: { any } = {}
	function G.stir(list: { any })
		stirs = list
	end
	local function take(kind: string): any
		local f = free[kind]
		local p = table.remove(f)
		if not p then
			p = kinds[kind]:Clone()
			p.Parent = folder
			G.live += 1
		end
		return p
	end
	local function lay(t: any)
		local p = take(t.kind)
		t.part = p
		p.Size = base[t.kind] * t.size
		p.Color = t.color
		-- (the mesh's middle isn't its foot)
		t.at = CFrame.new(Land.ORIGIN) * t.cf * CFrame.new(mid[t.kind] * t.size)
		p.CFrame = t.at
		G.moved += 1
	end
	local function drop(t: any)
		if t.part then
			t.part.CFrame = FAR_OFF
			table.insert(free[t.kind], t.part)
			t.part = nil
		end
	end
	local queue: { any } = {}
	-- which squares are in reach now: asks again whenever the camera has gone half a square
	local function round_(ring: any, x: number, z: number, full: boolean?)
		local w = ring.w
		local gx, gz = floor(x / w), floor(z / w)
		if ring.at and ring.at[1] == gx and ring.at[2] == gz and not full then
			return
		end
		ring.at = { gx, gz }
		local n = math.ceil(ring.r / w)
		local want: { [number]: number } = {}
		local r2, f2 = ring.r * ring.r, max(0, ring.from) ^ 2
		for a = -n, n do
			for b = -n, n do
				local d = (a * w) ^ 2 + (b * w) ^ 2
				if d <= r2 and d >= f2 then
					want[(gx + a + 4000) * 10000 + gz + b + 4000] = d
				end
			end
		end
		for k, t in ring.on do
			if not want[k] then
				drop(t)
				ring.on[k] = nil
			end
		end
		for k, d in want do
			if not ring.on[k] then
				local t = { key = k, d = d, ring = ring, wait = true }
				ring.on[k] = t
				table.insert(queue, t)
			end
		end
	end
	local function fill(most: number)
		if #queue == 0 then
			return
		end
		if #queue > 1 then
			table.sort(queue, function(a, b)
				return a.d > b.d
			end)
		end
		local left = most
		while left > 0 and #queue > 0 do
			local t = table.remove(queue) :: any
			if t.ring.on[t.key] == t then
				local a, b = floor(t.key / 10000) - 4000, t.key % 10000 - 4000
				local made = t.ring.make(a, b)
				if made then
					for k, v in made do
						t[k] = v
					end
					lay(t)
					left -= 1
				else
					left -= 0.15
				end
				t.wait = nil
			end
		end
	end
	local parts, frames = {}, {}
	local turn = 0
	-- the wind, and whoever goes through it
	local function blow(x: number, z: number, high: number, now: number, me: any)
		table.clear(parts)
		table.clear(frames)
		turn = 1 - turn
		local reach = Grass.WIND
		for _, t in rings[1].on do
			if t.part then
				local dx, dz = t.x - x, t.z - z
				local d = dx * dx + dz * dz
				local close = d < reach * reach
				local lean, lx, lz = 0, 0, 0
				if close or t.bent then
					if close and (floor(t.x) + turn) % 2 == 0 then
						-- (long waves out of the west)
						lean = 0.055 + 0.075 * sin(t.x / 21 - now * 2.3 + sin(t.z / 33) * 1.6)
						lean *= G.wind
						lx = lean
					elseif close then
						continue
					end
				end
				local pressed = 0
				for _, s in stirs do
					local ex, ez = t.x - s[1], t.z - s[2]
					local q = sqrt(ex * ex + ez * ez)
					if q < s[3] then
						local k = 1 - q / s[3]
						lx += ex / max(q, 1) * k * 0.7
						lz += ez / max(q, 1) * k * 0.7
						pressed = max(pressed, k)
					end
				end
				if me then
					local ex, ez = t.x - me[1], t.z - me[2]
					local q = sqrt(ex * ex + ez * ez)
					if q < 11 then
						local k = 1 - q / 11
						lx += ex / max(q, 1) * k * 0.8
						lz += ez / max(q, 1) * k * 0.8
						pressed = max(pressed, k * 0.8)
					end
				end
				-- (none of it stands in front of the camera's own eye)
				if d < 170 and high < t.cf.Position.Y + t.h + 3 then
					pressed = max(pressed, 3.4 * (1 - sqrt(d) / 13.1))
				end
				if abs(lx) + abs(lz) > 0.002 or t.bent then
					t.bent = pressed > 0 or close
					local foot = CFrame.new(Land.ORIGIN + V(t.x, 0, t.z))
					-- (it leans about its foot, not about its middle)
					local y = t.cf.Position.Y
					local f = CFrame.new(0, y - pressed * t.h * 0.3, 0)
					table.insert(parts, t.part)
					table.insert(frames, foot * f * CFrame.Angles(lz, 0, -lx) * t.cf.Rotation * CFrame.new(mid[t.kind] * t.size))
				end
			end
		end
		if #parts > 0 then
			Grass.move(parts, frames)
		end
	end
	function G.step(eye: Vector3, now: number, _dt: number, full: boolean?, me: Vector3?)
		local x, z, high = Land.of(eye)
		for _, r in rings do
			round_(r, x, z, full)
		end
		G.moved = 0
		fill(if full then 1e9 else Grass.MOVES)
		if not low and not full then
			local m = nil
			if me then
				local a, b = Land.of(me)
				m = { a, b }
			end
			blow(x, z, high, now, m)
		end
	end
	function G.waiting(): number
		return #queue
	end
	function G.close()
		for _, r in rings do
			for _, t in r.on do
				t.part = nil
			end
			table.clear(r.on)
		end
		table.clear(queue)
	end
	local _ = min
	return G
end

return Grass
