--!nocheck
--[[
	HOW ACT 3 OF THE MEASURE LOOKS (BitLeveling, client; on client/MeasureLook's lines and words):

		KingsLook.mine(d) -> boolean   is this mark ours (the server's telegraph with own = "plumb" or "king_<id>")
		KingsLook.mark(d)     the Plumb Line's: a line is ruled on the floor and its other half hangs over it until it
		                      falls; a round has a line hanging into the middle of it, with a brass point coming down.
		                      A Monarch's are in its own color, and end the way its world did
		KingsLook.blow(d)     the Monarch beside you strikes: Corrow's rings, Isaura's glass, Marrowen's sweep, Saverne's sea
		KingsLook.call(d)     one of them was called: the door it comes by, its ring, its great blow, and home again
		KingsLook.step(dt)    every frame (MeasureLook.step calls it)

	What the Plumb Line does is on its model, tagged "Plumb": PlumbDoes, PlumbN, PlumbUp, PlumbPins (where somebody is
	pinned) and PlumbCut (how many of the three blows that line has had). Beams, words and turned pieces only.
]]
local Tags = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local KingsLook = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rgb = Color3.fromRGB
local clamp, floor, max, min, sin, cos, pi = math.clamp, math.floor, math.max, math.min, math.sin, math.cos, math.pi
local WHITE, CHALK, GOLD, RED, BRASS, OLD = Color3.new(1, 1, 1), rgb(255, 250, 238), rgb(255, 206, 110), rgb(232, 92, 84), rgb(206, 160, 82), rgb(126, 92, 50)
local STAND = A(0, 0, pi / 2)
KingsLook.COLOR = {
	corrow = { rgb(232, 184, 96), rgb(255, 232, 176) }, isaura = { rgb(150, 214, 255), rgb(236, 248, 255) },
	marrowen = { rgb(236, 74, 82), rgb(255, 206, 120) }, saverne = { rgb(96, 206, 188), rgb(214, 250, 240) },
}

function KingsLook.install(Look: any): any
	local L: any = KingsLook
	local bosses: { [any]: any } = {}
	L.bosses = bosses
	local function call(module: string, name: string, ...)
		local m = script.Parent:FindFirstChild(module)
		if m then
			local ok, api = pcall(require, m)
			if ok and type(api) == "table" and type(api[name]) == "function" then
				pcall(api[name], ...)
			end
		end
	end
	-- a brass point: a ball, a collar, a tip as bright as the line it hangs on
	local BOB = { { 0, 1.0, 1.0, BRASS, true }, { 0.62, 0.5, 1.3, OLD }, { 0.95, 0.4, 0.7, BRASS }, { -0.62, 0.7, 1.24, BRASS }, { -1.15, 0.6, 0.76, BRASS }, { -1.6, 0.5, 0.34, WHITE } } -- (y, height, across, of its radius)
	function L.bob(r: number, parent: any?): any
		local w: any = { parts = {} }
		for _, q in BOB do
			local p = Instance.new("Part") :: any
			p.Name, p.Shape = "Bob", if q[5] then Enum.PartType.Ball else Enum.PartType.Cylinder
			p.Size = if q[5] then V(r * 1.7, r * 1.7, r * 1.7) else V(q[2] * r, q[3] * r, q[3] * r)
			p.Color, p.Material, p.Reflectance = q[4], if q[4] == WHITE then Enum.Material.SmoothPlastic else Enum.Material.Metal, 0.08
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Parent = parent or Look.home()
			table.insert(w.parts, { p = p, off = if q[5] then F(0, 0, 0) else F(0, q[1] * r, 0) * STAND })
		end
		function w.put(at: Vector3, a: number?)
			for _, q in w.parts do
				q.p.CFrame = F(at) * q.off
				q.p.Transparency = a or 0
			end
		end
		function w.gone()
			for _, q in w.parts do
				q.p:Destroy()
			end
			w.parts = {}
		end
		return w
	end
	-- one long line standing where it is told, frame by frame
	local function one(life: number, w: number, f: (any, number) -> ())
		local l = Look.take()
		if l then
			Look.run(life, function(_, t)
				f(function(a: Vector3, b: Vector3, wide: number?, color: any, alpha: number)
					Look.lay(l, a, b, math.min(1, wide or w), color, alpha) -- (a line, never a sheet)
				end, t)
			end, function()
				Look.give(l)
			end)
		end
	end
	L.one = one
	local function dust(at: Vector3, n: number, color: any, R: number)
		call("CombatFx", "emitAt", "dust", F(at + UP * 0.6), if Look.low() then n * 0.4 else n, color, R)
	end

	-- ── the Plumb Line's marks ──
	local MARK: any = {}
	function MARK.line(d: any, at: Vector3)
		local T, W, long = d.time or 1, d.width or 8, d.length or 60
		local dir = V(d.dir[1], 0, d.dir[3]).Unit
		local side = dir:Cross(UP)
		local y = UP * 0.32
		local a, b = at + y, at + dir * long + y
		-- where it will be: the line, its ticks, and how wide
		Look.ruler(a, b, { life = T + 0.05, draw = min(0.4, T * 0.4), every = max(5, long / 18), tall = W * 0.26, w = 0.26, side = side })
		for k = -1, 1, 2 do
			one(T + 0.05, 0.12, function(lay, t)
				local s = side * (k * W / 2)
				lay(a + s, a + s + dir * long * clamp(t / 0.35, 0.02, 1), nil, CHALK, 0.5)
			end)
		end
		-- and its other half, level, up there: it trembles, and then it comes straight down
		one(T + 0.3, 0.5, function(lay, t)
			local k = clamp((t - (T - 0.2)) / 0.2, 0, 1)
			local h = 34 * (1 - k * k * k) + (if k == 0 then sin(t * 40) * 0.12 * clamp((t - T * 0.5) / (T * 0.4), 0, 1) else 0)
			lay(a + UP * h, b + UP * h, if t < T then 0.3 else 1.5, if t < T then CHALK else WHITE, clamp(t / 0.3, 0, 1) * 0.8 * clamp((T + 0.3 - t) / 0.24, 0, 1))
		end)
		task.delay(T, function()
			local n = if Look.low() then 2 else 5
			for i = 0, n do
				dust(a + dir * long * (i / n), 3, rgb(226, 222, 212), 2)
			end
			call("CombatFx", "shake", 0.16)
		end)
	end
	function MARK.circle(d: any, at: Vector3)
		local T, R = d.time or 1, d.radius or 9
		local s = L.boss()
		local does = s and s.does
		local pin, big = does == "pin", does == "drop" and R > 11
		Look.round(at + UP * 0.3, R, { life = T + 0.05, draw = min(0.35, T * 0.4), color = if pin then GOLD else CHALK })
		if does == "needle" then
			for k = 0, 5 do
				local u = V(cos(k * pi / 3), 0, sin(k * pi / 3))
				Look.ruler(at + UP * 0.3 + u * 3, at + UP * 0.3 + u * R, { life = T + 0.05, draw = T * 0.6, every = 4, tall = 1, side = u:Cross(UP) })
			end
			return
		end
		-- the line it hangs on: into the middle of the ring, whatever is standing there
		one(T + 0.35, 0.18, function(lay, t)
			lay(at + UP * 0.3, at + UP * 70, if t < T then 0.18 else 0.5, if pin then GOLD else CHALK, 0.75 * clamp(t / 0.15, 0, 1) * clamp((T + 0.35 - t) / 0.3, 0, 1))
		end)
		if big then
			-- (it is the point itself that comes)
			Look.round(at + UP * 0.34, R * 0.5, { life = T + 0.05, draw = 0.2 })
			task.delay(T, function()
				Look.round(at + UP * 0.3, R * 1.5, { life = 0.5, draw = 0.02, grow = true, w = 0.4 })
				dust(at, 14, rgb(226, 222, 212), R * 0.4)
				call("CombatFx", "shake", 0.55)
			end)
			return
		end
		local r = clamp(R * 0.24, 1.2, 2.6)
		local w = L.bob(r)
		Look.run(T + 0.5, function(_, t)
			local k = clamp((t - (T - 0.36)) / 0.36, 0, 1)
			w.put(at + UP * (r * 1.7 + 46 * (1 - k * k)), if t < T - 0.36 then 1 else clamp((t - T - 0.2) / 0.3, 0, 1))
			if k >= 1 and not w.down then
				w.down = true
				Look.round(at + UP * 0.2, R, { life = 0.4, draw = 0.02, grow = true, w = 0.28 })
				dust(at, 5, rgb(226, 222, 212), R * 0.3)
				call("CombatFx", "shake", 0.2)
			end
		end, w.gone)
	end
	function MARK.ring(d: any, at: Vector3)
		local T, R, r = d.time or 1, d.radius or 26, d.inner or 0
		Look.round(at + UP * 0.3, R, { life = T + 0.05, draw = T * 0.5 })
		if r > 2 then
			Look.round(at + UP * 0.32, r, { life = T + 0.05, draw = 0.2, color = GOLD })
		end
		task.delay(T, function()
			for k = 0, 2 do
				Look.round(at + UP * (0.3 + k * 0.9), r + (R - r) * (1 - k * 0.12), { life = 0.42 + k * 0.07, draw = 0.02, grow = true, w = 0.42 - k * 0.1 })
			end
			call("CombatFx", "shake", 0.35)
		end)
	end
	function MARK.cone(d: any, at: Vector3)
		local T, R = d.time or 1, d.radius or 30
		local dir = V(d.dir[1], 0, d.dir[3]).Unit
		local half = math.rad((d.angle or 60) / 2)
		for k = -1, 1 do
			local e = CFrame.fromAxisAngle(UP, half * k):VectorToWorldSpace(dir)
			Look.ruler(at + UP * 0.35 + e * 2, at + UP * 0.35 + e * R, { life = T + 0.05, draw = 0.3, every = 7, tall = 1.4, side = e:Cross(UP) })
		end
	end

	-- ── a Monarch's ──
	local BLOW: any = {}
	-- Corrow: a bell nobody sees. Ring in ring in ring, and the air stands still for a moment
	function BLOW.corrow(at: Vector3, R: number, c: any, _dir: any, big: boolean?)
		for k = 0, if big then 4 else 2 do
			task.delay(k * 0.09, function()
				Look.round(at + UP * (0.4 + k * 1.4), R * (1 - k * 0.1), { life = 0.5, draw = 0.02, grow = true, w = 0.5 - k * 0.07, color = c[1]:Lerp(c[2], k / 5), tall = 0.4 })
			end)
		end
		call("CombatFx", "shake", if big then 0.5 else 0.2)
	end
	-- Isaura: a window breaks, upward
	function BLOW.isaura(at: Vector3, R: number, c: any, _dir: any, big: boolean?)
		local n = if Look.low() then 6 else 12
		for i = 1, n do
			local a = i * 2.39
			local u = V(cos(a), 0, sin(a))
			local h = R * (0.5 + 0.7 * ((i * 5) % 7) / 7)
			one(0.5, 0.5, function(lay, t)
				local k = 1 - (1 - clamp(t / 0.16, 0, 1)) ^ 3
				local foot = at + u * R * (0.25 + 0.7 * ((i * 3) % 5) / 5)
				lay(foot, foot + (UP + u * 0.45) * max(0.1, h * k), (if big then 1.1 else 0.7) * (1 - t * 1.2), c[1]:Lerp(c[2], i % 3 / 2), clamp((0.5 - t) / 0.3, 0, 1))
			end)
		end
		Look.round(at + UP * 0.3, R, { life = 0.4, draw = 0.02, grow = true, w = 0.3, color = c[1] })
	end
	-- Marrowen: one sweep, as long as a field
	function BLOW.marrowen(at: Vector3, R: number, c: any, dir: any, big: boolean?)
		local y0 = math.atan2(dir.Z, dir.X)
		for ring_ = 0, if big then 3 else 1 do
			local r = R * (1 - ring_ * 0.16)
			for i = 0, 7 do
				one(0.42, 0.9, function(lay, t)
					local k = clamp((t - i * 0.018) / 0.06, 0, 1)
					local a0, a1 = y0 - 1.5 + i * 0.375, y0 - 1.5 + (i + 1) * 0.375
					local y = UP * (1 + ring_ * 1.2 + sin(i / 7 * pi) * 1.6)
					lay(at + V(cos(a0), 0, sin(a0)) * r + y, at + V(cos(a1), 0, sin(a1)) * r + y, sin((i + 0.5) / 8 * pi) * (1.6 - ring_ * 0.3), c[1]:Lerp(c[2], ring_ / 3), k * clamp((0.42 - t) / 0.24, 0, 1))
				end)
			end
		end
	end
	-- Saverne: the sea stands up, and falls over
	function BLOW.saverne(at: Vector3, R: number, c: any, _dir: any, big: boolean?)
		for i = 1, if Look.low() then 7 else 14 do
			local a = i / 14 * 2 * pi
			local u = V(cos(a), 0, sin(a))
			one(0.62, 0.8, function(lay, t)
				local k = clamp(t / 0.62, 0, 1)
				local r = R * (0.2 + 0.8 * k)
				local h = sin(k * pi) * R * (if big then 0.7 else 0.42)
				lay(at + u * r + UP * 0.3, at + u * (r + h * 0.35) + UP * max(0.4, h), 1.5 * (1 - k * 0.5), c[1]:Lerp(c[2], (i % 3) / 2), 0.85 * clamp((0.62 - t) / 0.3, 0, 1))
			end)
		end
		Look.round(at + UP * 0.3, R, { life = 0.62, draw = 0.02, grow = true, w = 0.6, color = c[2], tall = 0.3 })
	end
	L.BLOW = BLOW
	function L.blow(d: any)
		local c = L.COLOR[d.king]
		if not c or type(d.at) ~= "table" then
			return
		end
		local at = V(d.at[1], d.at[2], d.at[3])
		local dir = if type(d.dir) == "table" then V(d.dir[1], 0, d.dir[3]) else V(0, 0, -1)
		pcall(BLOW[d.king], at, clamp(tonumber(d.radius) or 12, 4, 34), c, dir, d.big)
		call("CombatFx", "emitAt", "dust", F(at + UP), if Look.low() then 3 else 8, c[1], 5)
	end
	-- one of the four comes because it was called (server/HunterLive/Measure/KingCall): a door of its own color stands
	-- open behind it for a moment, a ring says where the blow will land, and it goes the way it came
	local function door(at: Vector3, dir: Vector3, c: any, life: number)
		local side = dir:Cross(UP)
		local foot = at - dir * 2.4
		local W, H = 5.2, 12
		local pts = {}
		for i = 0, 12 do
			-- (up one side, round the arch, down the other)
			local p = if i <= 3 then V(-W, H * i / 3, 0) elseif i >= 9 then V(W, H * (12 - i) / 3, 0) else V(-cos((i - 3) / 6 * pi) * W, H + sin((i - 3) / 6 * pi) * W, 0)
			table.insert(pts, foot + side * p.X + UP * (p.Y + 0.2))
		end
		for i = 1, #pts - 1 do
			one(life, 0.55, function(lay, t)
				local k = clamp((t - (i - 1) * 0.018) / 0.1, 0, 1)
				lay(pts[i], pts[i]:Lerp(pts[i + 1], max(0.02, k)), 0.3 + 0.35 * clamp((life - t) / life, 0, 1), c[1]:Lerp(c[2], (i % 3) / 2), k * clamp((life - t) / 0.3, 0, 1))
			end)
		end
		-- (and light out of it, thin, as through a door left ajar)
		for k = -2, 2 do
			one(life, 0.5, function(lay, t)
				local open_ = sin(clamp(t / life, 0, 1) * pi)
				local x = side * (k * W * 0.36)
				lay(foot + x + UP * 0.4, foot + x + UP * (H + W * 0.6 * (1 - math.abs(k) / 3)) * max(0.05, open_), 0.7 * open_ + 0.05, c[2], 0.5 * open_)
			end)
		end
	end
	function L.call(d: any)
		local c = L.COLOR[d.king]
		if not c or type(d.at) ~= "table" or type(d.dir) ~= "table" then
			return
		end
		local at, dir = V(d.at[1], d.at[2], d.at[3]), V(d.dir[1], 0, d.dir[3])
		dir = if dir.Magnitude > 0.1 then dir.Unit else V(0, 0, -1)
		local R = clamp(tonumber(d.radius) or 8, 4, 34)
		if d.how == "come" or d.how == "go" then
			door(at, dir, c, if d.how == "come" then 1.1 else 0.7)
			if d.how == "come" then
				pcall(BLOW[d.king], at, 6, c, dir, false)
			end
			dust(at, 6, c[1], 4)
		elseif d.how == "mark" then
			local T = clamp(tonumber(d.time) or 1.4, 0.3, 4)
			-- (its pale color, never a red one: this blow is on your side)
			Look.round(at + UP * 0.3, R, { life = T + 0.1, draw = T * 0.5, color = c[2] })
			Look.round(at + UP * 0.32, R * 0.6, { life = T + 0.1, draw = T * 0.8, color = c[2] })
		else
			pcall(BLOW[d.king], at, R, c, dir, true)
			-- (and once more right behind it, wider in: it only comes once a day)
			task.delay(0.16, function()
				pcall(BLOW[d.king], at + UP * 0.4, R * 0.66, c, dir, true)
			end)
			dust(at, 14, c[1], R * 0.4)
			call("CombatFx", "shake", 0.45)
		end
	end
	-- its great blows, marked in its own color; what lands is one of its own
	local function kingMark(id: string, d: any, at: Vector3)
		local c = L.COLOR[id]
		local T = d.time or 1.2
		local dir = if type(d.dir) == "table" then V(d.dir[1], 0, d.dir[3]).Unit else V(0, 0, 1)
		if d.shape == "circle" then
			local R = d.radius or 9
			Look.round(at + UP * 0.3, R, { life = T, draw = 0.3, color = c[1], tall = 0.8 })
			task.delay(T, BLOW[id], at, R, c, dir, R > 14)
		elseif d.shape == "ring" then
			Look.round(at + UP * 0.3, d.radius or 30, { life = T, draw = T * 0.6, color = c[1] })
			Look.round(at + UP * 0.32, max(3, d.inner or 0), { life = T, draw = 0.2, color = c[2] })
			task.delay(T, BLOW[id], at, d.radius or 30, c, dir, true)
		elseif d.shape == "line" then
			local long = d.length or 40
			Look.ruler(at + UP * 0.3, at + dir * long + UP * 0.3, { life = T, draw = T * 0.5, every = max(6, long / 12), tall = (d.width or 8) * 0.2, color = c[1] })
			task.delay(T, function()
				one(0.35, 1.2, function(lay, t)
					lay(at + UP * 1.4, at + dir * long + UP * 1.4, (d.width or 8) * 0.22 * (1 - t * 2), c[2], clamp((0.35 - t) / 0.25, 0, 1))
				end)
			end)
		else
			MARK.cone({ time = T, radius = d.radius, angle = d.angle, dir = d.dir }, at)
			task.delay(T, BLOW[id], at + dir * (d.radius or 20) * 0.55, (d.radius or 20) * 0.5, c, dir, true)
		end
	end

	function L.boss(): any
		for m, s in bosses do
			if m.Parent then
				return s
			end
		end
		return nil
	end
	local function kingOf(d: any): string?
		local id = type(d.own) == "string" and string.match(d.own, "^king_(%a+)$")
		return if id and L.COLOR[id] then id else nil
	end
	function L.mine(d: any): boolean
		return type(d) == "table" and (d.own == "plumb" or kingOf(d) ~= nil)
	end
	function L.mark(d: any)
		if type(d.at) ~= "table" or not MARK[d.shape] or ((d.shape == "line" or d.shape == "cone") and type(d.dir) ~= "table") then
			return
		end
		local at = V(tonumber(d.at[1]) or 0, tonumber(d.at[2]) or 0, tonumber(d.at[3]) or 0)
		task.defer(function()
			local s = L.boss()
			if s then
				s.does = s.model:GetAttribute("PlumbDoes")
			end
			local id = kingOf(d)
			local ok, why = pcall(if id then function()
				kingMark(id, d, at)
			end else MARK[d.shape], d, at)
			if not ok then
				warn("[KingsLook] " .. tostring(d.shape) .. ": " .. tostring(why))
			end
		end)
	end

	-- ── the Plumb Line, while it hangs ──
	function L.open(m: any)
		if not bosses[m] and m:IsA("Model") then
			bosses[m] = { model = m, does = nil }
		end
	end
	local function letGo(s: any)
		for _, l in s.pin or {} do
			Look.give(l)
		end
		s.pin = nil
	end
	function L.shut(m: any)
		local s = bosses[m]
		bosses[m] = nil
		if s then
			if s.rope then
				Look.give(s.rope)
			end
			letGo(s)
		end
	end
	function L.step(dt: number)
		for m, s in bosses do
			if not m.Parent then
				L.shut(m)
				continue
			end
			local root = m.PrimaryPart
			if not root then
				continue
			end
			-- what it hangs on, up out of the room; in the last tenth it swings, and then there is none
			local does = m:GetAttribute("PlumbDoes")
			s.t = (s.t or 0) + dt
			local rope = does ~= "snapped" and m:GetAttribute("Fallen") ~= true
			if rope and not s.rope then
				s.rope = Look.take()
			elseif not rope and s.rope then
				Look.give(s.rope)
				s.rope = nil
			end
			if s.rope then
				local top = root.CFrame.Position + UP * root.Size.Y * 0.5
				local off = if does == "swing" then V(sin(s.t * 2.6) * 9, 0, 0) else V(0, 0, 0)
				Look.lay(s.rope, top, top + UP * 80 + off, 0.34, CHALK, 0.85)
			end
			-- somebody on a line: it stands through them from the roof to the floor, and goes gold as it is cut
			local at = m:GetAttribute("PlumbPins")
			if typeof(at) == "Vector3" then
				if not s.pin then
					s.pin = {}
					for _ = 1, 13 do
						table.insert(s.pin, Look.take())
					end
					s.pinAt, s.pinSaid = at, nil
				end
				local n = m:GetAttribute("PlumbCut") or 0
				local color = CHALK:Lerp(GOLD, clamp(n / 3, 0, 1))
				for i, l in s.pin do
					if i == 1 then
						Look.lay(l, at + UP * 0.2, at + UP * 70, 0.7 - n * 0.16 + 0.08 * sin(s.t * 22), color, 0.95)
					else
						local a0, a1 = (i - 2) / 12 * 2 * pi + s.t * 0.4, (i - 1.4) / 12 * 2 * pi + s.t * 0.4
						Look.lay(l, at + V(cos(a0), 0, sin(a0)) * 9 + UP * 0.35, at + V(cos(a1), 0, sin(a1)) * 9 + UP * 0.35, 0.3, color, 0.8)
					end
				end
				if s.pinSaid ~= n then
					s.pinSaid = n
					Look.number(at + UP * 9, if n == 0 then "CUT IT" else tostring(3 - n), { life = 1.1, size = 2.6, color = GOLD, top = true })
				end
			elseif s.pin then
				letGo(s)
				Look.round((s.pinAt or root.CFrame.Position) + UP * 0.4, 12, { life = 0.45, draw = 0.02, grow = true, w = 0.5, color = GOLD })
			end
		end
	end
	function L.start()
		Tags:GetInstanceAddedSignal("Plumb"):Connect(function(x: any)
			if x:IsDescendantOf(Workspace) then
				L.open(x)
			end
		end)
		Tags:GetInstanceRemovedSignal("Plumb"):Connect(L.shut)
		for _, x in Tags:GetTagged("Plumb") do
			if x:IsDescendantOf(Workspace) then
				L.open(x)
			end
		end
	end
	return L
end

return KingsLook
