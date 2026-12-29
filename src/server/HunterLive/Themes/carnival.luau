--[[
	THE NIGHT CARNIVAL (E to S): a show that only opens at night, and has never once let anybody out before the
	end. Its halls come in the order the show does (names.inOrder), each a room of its own:

	  1 The Late Entrance        ticket booths under patched awnings, lantern posts that lean, slips all over
	  2 Wardrobe for a Thousand  coats on rails, hats over them, numbered hooks and brass safes
	  3 The Dry Canal            organ carts, loading bays and a bent wheel, a dead carousel over an empty bed
	  4 Chapel of Spare Faces    a wax choir in its stalls, masks on hooks, puppets on their strings
	  and The Last House         a clear ring under a rotten tent, three tall footlights, one empty chair

	What stands out on the floor of each: server/HunterLive/DungeonStands KIND.carnival, by the same numbers.
	The rare night when the host himself sits down in that chair is the same place (Themes/lastshow).
]]
return function(K, last: boolean?)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local F, A, pi = CFrame.new, CFrame.Angles, math.pi
	local UP, ACROSS = A(0, 0, pi / 2), A(0, pi / 2, 0) -- (a cylinder stood on its end; one that points into the room)
	local PLUM, INK, BONE, BRASS, RED = rgb(82, 52, 108), rgb(38, 32, 54), rgb(206, 180, 140), rgb(186, 128, 58), rgb(166, 46, 54)
	local TEAL, WINE, WOOD, IRON, BULB = rgb(38, 112, 108), rgb(116, 40, 70), rgb(92, 62, 50), rgb(62, 58, 74), rgb(255, 200, 118)
	local PALE, CYAN, ROSE = rgb(236, 214, 178), rgb(91, 240, 250), rgb(255, 96, 128)
	local COATS = { WINE, rgb(58, 74, 96), rgb(150, 112, 66), PLUM, rgb(70, 96, 74), rgb(142, 58, 48), rgb(98, 88, 104) }
	local HOUSE = if last then rgb(255, 176, 120) else BULB

	-- all of it is joined to what it stands on: `at` is where, x along the wall, y up, z out of it (less is further out)
	local function kit(b: any)
		local c: any = {}
		function c.box(at: CFrame, x: number, y: number, z: number, color: Color3, mat: Enum.Material?, name: string, o: any?): any
			local q = o or {}
			q.name, q.role = name, q.role or false
			return b:deco(V3(x, y, z), at, color, mat or M.WoodPlanks, q)
		end
		function c.wall(at: CFrame, x: number, y: number, z: number, color: Color3, mat: Enum.Material?, name: string): any
			return b:solid(V3(x, y, z), at, color, mat or M.WoodPlanks, { name = name, role = false })
		end
		-- a round thing: `long` along the way it points
		function c.rod(at: CFrame, long: number, across: number, color: Color3, mat: Enum.Material?, name: string, o: any?): any
			local q = o or {}
			q.name, q.role, q.shape = name, q.role or false, CYL
			return b:deco(V3(long, across, across), at, color, mat or M.Metal, q)
		end
		function c.ball(at: CFrame, x: number, y: number, z: number, color: Color3, mat: Enum.Material?, name: string): any
			local p = b:deco(V3(x, y, z), at, color, mat or M.SmoothPlastic, { name = name, role = false, shape = if x == y and y == z then BALL else nil })
			if not (x == y and y == z) then
				local s = Instance.new("SpecialMesh")
				s.MeshType = Enum.MeshType.Sphere
				s.Parent = p
			end
			return p
		end
		function c.lamp(at: CFrame, size: number, color: Color3, range: number, bright: number?)
			b:glow(at.Position, size, color, range, bright or 1.7, BALL, "glow_bloom")
		end
		return c
	end
	-- ── 1. the late entrance ──
	local function booth(b: any, c: any, base: CFrame, i: number, rich: boolean)
		local col = if i % 2 == 0 then WINE else TEAL
		local at = base * F(0, 0, -3.2) * A(0, 0, if i % 3 == 0 then 0.03 else -0.02)
		c.wall(at * F(0, 4.9, 0), 10, 10.4, 5, col, M.WoodPlanks, "Booth")
		c.box(at * F(0, 6.6, -2.42), 6.4, 3.4, 0.4, INK, M.SmoothPlastic, "BoothWindow")
		c.box(at * F(0, 7.7, -2.6), 6.6, 1.7, 0.5, BRASS, M.CorrodedMetal, "Shutter")
		c.box(at * F(0, 4.5, -3), 11, 0.7, 2.2, WOOD, M.WoodPlanks, "Counter", { shadow = true })
		-- (its awning, and the patches in it)
		local roof = at * F(0, 10.6, -3.4) * A(-0.34, 0, 0)
		c.box(roof, 12.4, 0.5, 6.4, BONE, M.Fabric, "Awning", { shadow = true })
		for s = -1, 1, 2 do
			c.box(roof * F(s * 4.1, 0.05, 0), 2.6, 0.52, 6.5, RED, M.Fabric, "Awning")
		end
		if rich then
			c.box(roof * F(1.2, 0.3, 0.6) * A(0, 0.5, 0), 2.6, 0.14, 2, PLUM, M.Fabric, "Patch")
			for k = -1, 1 do
				c.ball(at * F(k * 3.6, 12.2, -2.2), 1, 1, 1, HOUSE, M.Neon, "Bulb")
			end
		end
		c.box(at * F(0, 11.4, -1.9), 9.6, 1.8, 0.6, BRASS, M.WoodPlanks, "BoothSign")
	end
	local function lantern(b: any, c: any, base: CFrame, i: number)
		local at = base * F(0, 0, -5) * A(0.04, 0, if i % 2 == 0 then 0.13 else -0.1)
		c.rod(at * F(0, 0.5, 0) * UP, 1.2, 2.6, IRON, M.Metal, "LanternFoot")
		local post = b:solid(V3(13.4, 0.9, 0.9), at * F(0, 6.6, 0) * UP, IRON, M.Metal, { name = "LanternPost", shape = CYL, role = false })
		local _ = post
		c.rod(at * F(0, 12.6, -1.5) * ACROSS, 4, 0.6, IRON, M.Metal, "LanternArm")
		c.rod(at * F(0, 11.6, -3.1) * UP, 1.8, 0.3, IRON, M.Metal, "LanternHook")
		c.rod(at * F(0, 10.6, -3.1) * UP, 0.5, 2.2, BRASS, M.Metal, "LanternCap")
		c.lamp(at * F(0, 9.6, -3.1), 1.7, HOUSE, 38)
		c.rod(at * F(0, 8.6, -3.1) * UP, 0.4, 1.8, BRASS, M.Metal, "LanternCap")
	end
	local function posters(b: any, c: any, base: CFrame, i: number, rich: boolean)
		c.box(base * F(0, 7.4, -0.5), 13, 9.6, 0.9, WOOD, M.WoodPlanks, "PosterBoard", { shadow = true })
		for k = -1, 1 do
			local at = base * F(k * 4.1, 7.6 + (k + i) % 2 * 0.5, -1.02) * A(0, 0, (k * 7 + i) % 3 * 0.05 - 0.05)
			c.box(at, 3.5, 6.2, 0.14, if (k + i) % 2 == 0 then PALE else BONE, M.Fabric, "Poster")
			c.rod(at * F(0, 0.9, -0.08) * ACROSS, 0.12, 2.5, if (k + i) % 3 == 0 then RED elseif (k + i) % 3 == 1 then TEAL else PLUM, M.SmoothPlastic, "PosterMoon")
			if rich then
				c.box(at * F(0, -1.9, -0.1), 2.6, 0.7, 0.1, INK, M.SmoothPlastic, "PosterWords")
			end
		end
	end
	local function tickets(b: any, c: any, base: CFrame, i: number)
		-- a roll of tickets as high as a man, run out over the floor
		local at = base * F(0, 0, -4.4) * A(0, if i % 2 == 0 then 0.4 else -0.5, 0)
		b:solid(V3(3.4, 6.4, 6.4), at * F(0, 3.2, 0), PALE, M.Fabric, { name = "TicketRoll", shape = CYL, role = false })
		c.rod(at * F(0, 3.2, 0), 3.7, 2.4, RED, M.SmoothPlastic, "RollCore")
		c.rod(at * F(0, 3.2, 0), 3.5, 5, BONE, M.Fabric, "RollRing")
		c.box(at * F(0, 0.12, -4.4), 3.1, 0.12, 6.4, PALE, M.Fabric, "TicketStrip")
		c.box(at * F(0, 0.2, -4.4), 1.9, 0.1, 5.4, RED, M.Fabric, "TicketStrip")
	end
	-- ── 2. the wardrobe ──
	local function rail(b: any, c: any, base: CFrame, i: number, rich: boolean)
		local w = 13
		for s = -1, 1, 2 do
			b:solid(V3(9.6, 0.8, 0.8), base * F(s * w / 2, 4.8, -3) * UP, BRASS, M.Metal, { name = "RailPost", shape = CYL, role = false })
			c.box(base * F(s * w / 2, 0.3, -3), 1, 0.6, 5, BRASS, M.Metal, "RailFoot")
		end
		c.rod(base * F(0, 8.9, -3), w + 1, 0.6, BRASS, M.Metal, "Rail")
		local n = if rich then 7 else 5
		for k = 1, n do
			local h = 5.2 + (k * 5 + i) % 3 * 0.7
			local col = COATS[(k * 3 + i) % #COATS + 1]
			-- (a coat from the side: shoulders over the rail's hanger, the skirt a little wider)
			local at = base * F((k - (n + 1) / 2) * (w - 1.4) / n, 8.5 - h / 2, -3) * A(0, 0, ((k + i) % 3 - 1) * 0.03)
			c.box(at, (w - 2.4) / n, h, 3.4, col, M.Fabric, "Coat", { shadow = true })
			if not rich then
				c.box(at * F(0, -h / 2 + 0.9, 0), (w - 2) / n, 1.8, 4, dark(col, 0.12), M.Fabric, "CoatHem")
			end
		end
		c.box(base * F(0, 10.6, -2.6), w + 1.6, 0.6, 4.4, WOOD, M.WoodPlanks, "HatShelf", { shadow = true })
		for s = -1, if rich then 1 else -1, 2 do
			local at = base * F(s * 3.6, 10.9, -2.6)
			c.rod(at * F(0, 0.15, 0) * UP, 0.3, 3.2, INK, M.Fabric, "HatBrim")
			c.rod(at * F(0, 1.3, 0) * UP, 2.2, 2, INK, M.Fabric, "Hat")
			c.rod(at * F(0, 0.7, 0) * UP, 0.6, 2.06, if (i + s) % 2 == 0 then RED else TEAL, M.Fabric, "HatBand")
		end
	end
	local function hooks(b: any, c: any, base: CFrame, i: number, rich: boolean)
		c.box(base * F(0, 8, -0.5), 13, 4.6, 0.9, WOOD, M.WoodPlanks, "HookBoard", { shadow = true })
		c.box(base * F(0, 3, -0.4), 13, 5.6, 0.7, dark(PLUM, 0.2), M.WoodPlanks, "Panel")
		for k = -1, 1 do
			local at = base * F(k * 4.2, 8, -1)
			c.rod(at * F(0, -0.6, -0.7) * ACROSS, 1.5, 0.5, BRASS, M.Metal, "Hook")
			c.rod(at * F(0, 1.2, -0.05) * ACROSS, 0.2, 1.5, BRASS, M.Metal, "HookNumber")
			if (k + i) % 3 ~= 0 then
				-- (a cape the moths have had: it hangs from its hook, and ends in rags)
				local col = COATS[(k + i) % #COATS + 1]
				c.box(at * F(0, -3.2, -1), 3.2, 5.2, 0.7, col, M.Fabric, "Cape", { shadow = true })
				c.box(at * F(-0.8, -6.2, -1), 1.2, 1.4, 0.6, col, M.Fabric, "CapeRag")
				if rich then
					c.box(at * F(0.9, -6, -1), 1, 1, 0.6, col, M.Fabric, "CapeRag")
				end
			end
		end
	end
	local function safe(b: any, c: any, base: CFrame, i: number, rich: boolean)
		local at = base * F(0, 0, -3.4) * A(0, if i % 2 == 0 then 0.12 else -0.16, 0)
		c.wall(at * F(0, 4.6, 0), 7, 8.4, 5.4, dark(BRASS, 0.35), M.Metal, "Safe")
		c.box(at * F(0, 0.4, 0), 7.6, 0.8, 6, IRON, M.Metal, "SafeFoot")
		c.box(at * F(0, 4.8, -2.8), 5.6, 6.8, 0.6, BRASS, M.Metal, "SafeDoor")
		c.rod(at * F(0, 5, -3.3) * ACROSS, 0.8, 2.6, IRON, M.Metal, "SafeWheel")
		c.rod(at * F(0, 5, -3.6) * ACROSS, 0.8, 0.9, BRASS, M.Metal, "SafeHub")
		if rich then
			for s = -1, 1, 2 do
				c.rod(at * F(-3, 4.8 + s * 2.2, -3) * UP, 1.3, 0.7, IRON, M.Metal, "SafeHinge")
			end
		end
		c.rod(at * F(1.6, 9.2, 0) * UP, 0.9, 2.2, BRASS, M.Metal, "Bell")
	end
	-- ── 3. the dry canal ──
	local function organ(b: any, c: any, base: CFrame, i: number, rich: boolean)
		local at = base * F(0, 0, -3.6)
		c.wall(at * F(0, 4.9, 0), 10, 5.4, 4.8, if i % 2 == 0 then TEAL else WINE, M.WoodPlanks, "OrganCart")
		c.box(at * F(0, 7.8, 0), 10.8, 0.6, 5.4, BRASS, M.WoodPlanks, "OrganTrim", { shadow = true })
		c.box(at * F(0, 5, -2.5), 7.6, 3.2, 0.3, BONE, M.SmoothPlastic, "OrganFront")
		for s = -1, 1, 2 do
			c.rod(at * F(s * 3.6, 2, -2.7) * ACROSS, 0.8, 4, WOOD, M.WoodPlanks, "CartWheel")
			c.rod(at * F(s * 3.6, 2, -3.1) * ACROSS, 0.5, 1.2, BRASS, M.Metal, "WheelHub")
		end
		local n = if rich then 5 else 3
		for k = 1, n do
			local h = 3.4 + math.abs(k - (n + 1) / 2) * 1.5
			c.rod(at * F((k - (n + 1) / 2) * 8 / n, 8.1 + h / 2, 0.6) * UP, h, 1.3, BRASS, M.Metal, "OrganPipe")
		end
	end
	local function bay(b: any, c: any, base: CFrame, _i: number, rich: boolean)
		-- a loading bay: a dark way in the wall that goes nowhere, a rail stop across it
		c.box(base * F(0, 5.6, -0.3), 11, 11.2, 0.5, rgb(18, 16, 28), M.SmoothPlastic, "BayDark")
		for s = -1, 1, 2 do
			c.wall(base * F(s * 6.2, 6, -1.4), 1.6, 12, 2.8, WOOD, M.Wood, "BayPost")
		end
		c.box(base * F(0, 12.4, -1.4), 14.6, 1.4, 3.2, WOOD, M.Wood, "BayBeam", { shadow = true })
		c.wall(base * F(0, 3.2, -4), 9, 1.4, 1.2, RED, M.WoodPlanks, "RailStop")
		for s = -1, 1, 2 do
			c.box(base * F(s * 3, 1.6, -3.7), 1, 3.2, 1.2, IRON, M.Metal, "StopPost")
			if rich then
				c.rod(base * F(s * 3, 3.2, -4.8) * ACROSS, 0.9, 1.8, IRON, M.Metal, "Buffer")
			end
		end
		c.lamp(base * F(0, 10.4, -2.4), 1.1, CYAN, 26, 1.2)
	end
	local function wheel(b: any, c: any, base: CFrame, i: number, rich: boolean)
		-- the rim of a sky wheel, bent, leant on the wall where it came to rest
		local r, n = 8, 9
		local hub = base * F(0, 5.4, -3.4) * A(-0.2, 0, if i % 2 == 0 then 0.2 else -0.3)
		for k = 0, n - 1 do
			local a = -0.32 + k / (n - 1) * (pi + 0.64)
			local out = r + (if k == 6 then -0.7 elseif k == 7 then -0.4 else 0)
			c.box(hub * A(0, 0, a) * F(out, 0, 0), 1, 2 * r * math.sin((pi + 0.64) / (n - 1) / 2) + 0.9, 1.4, RED, M.Metal, "WheelRim", { shadow = k % 2 == 0 })
			if k % 2 == 0 then
				c.box(hub * A(0, 0, a) * F(out / 2, 0, 0), out, 0.5, 0.5, BRASS, M.Metal, "Spoke")
				if rich then
					c.ball(hub * A(0, 0, a) * F(out, 0, -0.9), 1.1, 1.1, 1.1, if k == 4 then HOUSE else rgb(120, 104, 92), if k == 4 then M.Neon else M.SmoothPlastic, "Bulb")
				end
			end
		end
		c.rod(hub * ACROSS, 2, 2.4, BRASS, M.Metal, "WheelHub")
		b:solid(V3(17, 2.2, 4), base * F(0, 1, -2.6), WOOD, M.WoodPlanks, { name = "Chocks", role = false })
	end
	local function poles(b: any, c: any, base: CFrame, i: number, rich: boolean)
		-- ride poles snapped off short, one with its horse still on
		b:solid(V3(1.4, 10, 10), base * F(0, 0.7, -5.4) * UP, TEAL, M.WoodPlanks, { name = "Turntable", shape = CYL, role = false })
		c.rod(base * F(0, 1.5, -5.4) * UP, 0.4, 8, BONE, M.WoodPlanks, "Turntable")
		for k = -1, 1 do
			local h = if k == 0 then 12 else 6 + (k + i) % 3 * 1.6
			local at = base * F(k * 3, 1.2, -5.4 + math.abs(k) * 1.4) * A(k * 0.05, 0, -k * 0.1)
			c.rod(at * F(0, h / 2, 0) * UP, h, 0.7, BRASS, M.Metal, "RidePole")
			if k == 0 then
				local horse = at * F(0, 6, 0) * A(0.1, if i % 2 == 0 then 1.2 else -1.2, 0)
				c.ball(horse, 2.4, 2.8, 5.6, PALE, M.SmoothPlastic, "Horse")
				c.box(horse * F(0, 1.9, -2.6) * A(0.5, 0, 0), 1.3, 3.8, 1.6, PALE, M.SmoothPlastic, "Horse")
				c.box(horse * F(0, 3.5, -3.7) * A(-0.3, 0, 0), 1.2, 1.3, 2.6, PALE, M.SmoothPlastic, "Horse")
				c.box(horse * F(0, 1.1, 0.2), 2.5, 0.9, 2.2, RED, M.Fabric, "Saddle")
				if rich then
					for s = -1, 1, 2 do
						c.box(horse * F(s * 0.7, -1.9, s * 1.7) * A(s * 0.4, 0, 0), 0.7, 2.6, 0.8, PALE, M.SmoothPlastic, "Horse")
					end
				end
			end
		end
	end
	-- ── 4. the chapel of spare faces ──
	local function choir(b: any, c: any, base: CFrame, i: number, rich: boolean)
		c.wall(base * F(0, 1.4, -4), 13, 2.8, 4.4, WOOD, M.WoodPlanks, "Stall")
		c.wall(base * F(0, 4.6, -1), 13, 9.2, 2, dark(WOOD, 0.15), M.WoodPlanks, "StallBack")
		c.box(base * F(0, 9.4, -1.3), 14, 0.8, 3, BRASS, M.WoodPlanks, "StallTop", { shadow = true })
		for k = -1, 1 do
			-- a singer of wax: a robe, a head run down over it, a wick alight
			local h = 4.6 + (k * 2 + i) % 3 * 0.6
			local at = base * F(k * 4, 2.8, -3.8)
			c.rod(at * F(0, h / 2, 0) * UP, h, 2.4, PALE, M.SmoothPlastic, "Singer")
			c.rod(at * F(0, h * 0.22, 0) * UP, h * 0.44, 3, pale(PALE, 0.15), M.SmoothPlastic, "SingerWax")
			c.ball(at * F(0, h + 0.7, 0), 2, 2, 2, PALE, M.SmoothPlastic, "SingerHead")
			if rich then
				c.ball(at * F(0, h + 0.4, -0.84), 0.8, 1, 0.6, INK, M.SmoothPlastic, "SingerMouth")
			end
			c.rod(at * F(0, h + 1.9, 0) * UP, 0.8, 0.24, INK, M.SmoothPlastic, "Wick")
			if (k + i) % 3 ~= 1 then
				c.lamp(at * F(0, h + 2.7, 0), 0.9, rgb(255, 178, 92), 20, 1.1)
			end
		end
	end
	local function masks(b: any, c: any, base: CFrame, i: number, rich: boolean)
		c.box(base * F(0, 8.4, -0.5), 14, 8.4, 0.9, dark(PLUM, 0.15), M.WoodPlanks, "MaskBoard", { shadow = true })
		for k = 0, if rich then 3 else 2 do
			local x, y = (k % 3 - 1) * 4.4 + (if k > 2 then 4.4 else 0), if k > 2 then 6 else 10
			local at = base * F(x, y, -1.2) * A(0, 0, ((k + i) % 3 - 1) * 0.14)
			local col = if (k + i) % 4 == 0 then BRASS elseif (k + i) % 4 == 2 then rgb(196, 120, 128) else PALE
			c.ball(at, 2.9, 3.7, 1.2, col, M.SmoothPlastic, "Mask")
			for s = -1, 1, 2 do
				c.box(at * F(s * 0.64, 0.42, -0.5) * A(0, 0, s * 0.3), 0.8, 0.36, 0.3, INK, M.SmoothPlastic, "MaskEye")
			end
			c.box(at * F(0, -0.9, -0.44), if (k + i) % 2 == 0 then 1.3 else 0.7, 0.3, 0.3, INK, M.SmoothPlastic, "MaskMouth")
		end
	end
	local function puppet(b: any, c: any, base: CFrame, i: number, rich: boolean)
		-- a practice puppet on a stand of its own: a crossbar over it, and strings down to its hands
		local at = base * F(0, 0, -4)
		c.box(at * F(0, 0.4, 0), 6, 0.8, 5, WOOD, M.WoodPlanks, "PuppetFoot")
		b:solid(V3(13.4, 0.8, 0.8), at * F(0, 6.8, 1.8) * UP, WOOD, M.Wood, { name = "PuppetPost", shape = CYL, role = false })
		c.box(at * F(0, 13.2, 0.4), 0.8, 0.7, 4.2, WOOD, M.Wood, "PuppetArm")
		c.box(at * F(0, 12.8, -1), 6.4, 0.6, 0.8, BRASS, M.Wood, "Crossbar")
		local lean = if i % 2 == 0 then 0.16 else -0.12
		local me = at * F(0, 7.2, -1) * A(0, 0, lean)
		c.rod(me * UP, 3.4, 2.2, COATS[i % #COATS + 1], M.Fabric, "PuppetBody")
		c.ball(me * F(0, 2.7, 0), 2.2, 2.2, 2.2, PALE, M.SmoothPlastic, "PuppetHead")
		c.box(me * F(0, 2.5, -1.04), 1, 0.3, 0.2, INK, M.SmoothPlastic, "PuppetMouth")
		c.rod(at * F(0, 11.6, -1) * UP, 2.2, 0.14, BONE, M.Fabric, "String")
		for s = -1, 1, 2 do
			c.box(me * F(s * 1.7, 0.7, 0) * A(0, 0, s * 0.9), 0.7, 2.8, 0.7, PALE, M.Wood, "PuppetArm")
			if rich then
				c.rod(at * F(s * 2.8, 10.6, -1) * UP, 4.2, 0.12, BONE, M.Fabric, "String")
			end
			c.box(me * F(s * 0.6, -2.9, 0), 0.8, 2.8, 0.8, INK, M.Wood, "PuppetLeg")
		end
	end
	local function flats(b: any, c: any, base: CFrame, i: number, rich: boolean)
		-- a painted night, propped up: sky, moon, hills
		local at = base * F(0, 0, -2.4) * A(0.1, 0, 0)
		c.wall(at * F(0, 6, 0), 13, 12, 0.7, rgb(44, 52, 92), M.WoodPlanks, "Scenery")
		c.rod(at * F(if i % 2 == 0 then 3 else -3, 8.6, -0.42) * ACROSS, 0.2, 3.6, PALE, M.SmoothPlastic, "PaintedMoon")
		c.rod(at * F(if i % 2 == 0 then -3 else 3, 0.2, -0.46) * ACROSS, 0.24, 7, rgb(38, 74, 70), M.SmoothPlastic, "PaintedHill")
		c.box(at * F(0, 0.8, -0.5), 13, 1.6, 0.4, rgb(30, 60, 58), M.SmoothPlastic, "PaintedHill")
		if rich then
			for k = 0, 3 do
				c.box(at * F(-5 + k * 3.2, 9.4 - (k % 2) * 2.2, -0.42) * A(0, 0, pi / 4), 0.6, 0.6, 0.16, BULB, M.SmoothPlastic, "PaintedStar")
			end
		end
	end

	-- each room: what stands along its long walls, what at its ends, and what hangs over the middle of it
	local ROOM = {
		{ { booth, lantern, posters, tickets }, { posters, booth } },
		{ { rail, hooks, rail, safe }, { hooks, rail } },
		{ { organ, bay, wheel, poles }, { bay, organ } },
		{ { choir, masks, puppet, flats }, { flats, masks } },
	}
	-- a board on a post beside the way on, with a few words on it (the way out of the last ring, said early)
	local function board(b: any, c: any, at: CFrame, text: string)
		c.rod(at * F(0, 4, 0) * UP, 8, 0.8, BRASS, M.Metal, "BoardPost")
		c.rod(at * F(0, 0.3, 0) * UP, 0.6, 3, IRON, M.Metal, "BoardFoot")
		c.box(at * F(0, 9.4, 0.1), 10.6, 5, 0.6, BRASS, M.WoodPlanks, "BoardFrame", { shadow = true })
		local face = c.box(at * F(0, 9.4, -0.3), 9.6, 4, 0.4, INK, M.SmoothPlastic, "Board")
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Words"
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0.2
		gui.Parent = face
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size, t.Position = UDim2.fromScale(0.9, 0.84), UDim2.fromScale(0.05, 0.08)
		t.Font = Enum.Font.GothamBold
		t.TextScaled = true
		t.TextColor3 = PALE
		t.Text = text
		t.Parent = gui
	end
	-- strings of little flags from wall to wall, sagging between their nails
	local function bunting(b: any, c: any, room: any, z: number, y: number, k0: number, rich: boolean)
		local n = 6
		local w = room.W - 2
		local function at(k: number): Vector3
			local u = k / n * 2 - 1
			return room:at(u * w / 2, y - (1 - u * u) * 4.6, z)
		end
		for k = 0, n - 1 do
			local a, d = at(k), at(k + 1)
			local mid = (a + d) / 2
			local dir = CFrame.lookAt(mid, d)
			c.box(dir, 0.2, 0.2, (d - a).Magnitude + 0.2, BONE, M.Fabric, "Bunting")
			local flag = dir * F(0, -1.3, 0)
			b:deco(V3(0.2, 2.6, 1.7), flag * A(pi, 0, 0), ({ RED, BONE, TEAL, PLUM })[(k + k0) % 4 + 1], M.Fabric, { name = "Flag", role = false, wedge = true })
			b:deco(V3(0.2, 2.6, 1.7), flag * F(0, 0, 1.7) * A(pi, pi, 0), ({ RED, BONE, TEAL, PLUM })[(k + k0) % 4 + 1], M.Fabric, { name = "Flag", role = false, wedge = true })
		end
	end
	-- the carousel that hangs over the dry canal: nobody took it down, the floor under it just went
	local function carousel(b: any, c: any, room: any)
		local at = room:cf(0, 0, room.D / 2)
		local y = math.max(20, room.H - 13)
		if room.H < 32 then
			return
		end
		c.rod(at * F(0, (y + 5 + room.H) / 2, 0) * UP, room.H - y - 5, 1.4, IRON, M.Metal, "CarouselChain")
		c.rod(at * F(0, y + 4.4, 0) * UP, 1.6, 9, BRASS, M.WoodPlanks, "CarouselCrown")
		c.rod(at * F(0, y + 3, 0) * UP, 1.8, 20, RED, M.Fabric, "CarouselRoof", { shadow = true })
		c.rod(at * F(0, y + 1.6, 0) * UP, 1.4, 26, BONE, M.Fabric, "CarouselRoof")
		c.rod(at * F(0, y + 0.8, 0) * UP, 0.6, 24, dark(WOOD, 0.3), M.WoodPlanks, "CarouselRoof")
		for k = 0, 3 do
			local p = at * A(0, k * pi / 2 + 0.5, 0) * F(0, 0, -9.4)
			local low = if k == 2 then 1.6 else 0
			c.rod(p * F(0, y - 2.4 + low / 2, 0) * UP, 6 - low, 0.5, BRASS, M.Metal, "RidePole")
			if k ~= 2 then
				local horse = p * F(0, y - 3.4, 0) * A(0, pi / 2, 0)
				c.ball(horse, 2, 2.4, 4.8, if k == 1 then rgb(86, 70, 84) else PALE, M.SmoothPlastic, "Horse")
				c.box(horse * F(0, 1.6, -2.3) * A(0.5, 0, 0), 1.1, 3.2, 1.4, if k == 1 then rgb(86, 70, 84) else PALE, M.SmoothPlastic, "Horse")
				c.box(horse * F(0, 2.9, -3.2) * A(-0.3, 0, 0), 1, 1.1, 2.2, if k == 1 then rgb(86, 70, 84) else PALE, M.SmoothPlastic, "Horse")
				c.box(horse * F(0, 0.9, 0.2), 2.1, 0.8, 1.9, if k == 0 then TEAL else RED, M.Fabric, "Saddle")
			end
		end
	end

	-- the canvas all round: a broad stripe of the hall's own color every other width, from the ground to the roof,
	-- and a scalloped edge hung under the roof (doorways stay free: Builder:along)
	local STRIPE = if last then { rgb(150, 116, 100), rgb(124, 84, 88), rgb(150, 116, 100), rgb(108, 70, 84) } else { rgb(132, 44, 60), rgb(38, 96, 100), rgb(58, 70, 122), rgb(132, 94, 56) }
	local function canvas(b: any, c: any, room: any, nth: number, rich: boolean)
		-- (a hall has only so many parts to spend: wide stripes, one scallop to each; the last room gets two)
		local two = rich and room.kind == "boss"
		local every = if two then 26 else 36
		local col = STRIPE[(nth - 1) % #STRIPE + 1]
		local w = every / 2 * (room.spread or 1)
		local function one(base: CFrame, i: number)
			c.box(base * F(0, room.H / 2 - 1, -0.12), w, room.H - 2.2, 0.24, col, M.Fabric, "CanvasStripe")
			for s = if two then -1 else 0, if two then 1 else 0, 2 do
				c.rod(base * F(s * w / 2, room.H - 2.6, -0.42) * ACROSS, 0.3, w * (if two then 0.98 else 1.5), if (s > 0) == (i % 2 == 0) then BONE else col:Lerp(INK, 0.35), M.Fabric, "Scallop")
			end
		end
		b:sides(room, every, one)
		b:ends(room, every, one)
	end

	local T: any = {
		names = { halls = { "The Late Entrance", "Wardrobe for a Thousand", "The Dry Canal", "Chapel of Spare Faces" }, boss = if last then "The Last House" else "The Rotten Tent", ["break"] = "The Night Parade", inOrder = true },
		floor = { if last then rgb(84, 58, 60) else rgb(96, 72, 66), M.WoodPlanks },
		wall = { if last then rgb(92, 40, 62) else rgb(74, 50, 92), M.Fabric },
		roof = { rgb(36, 30, 56), M.Fabric },
		trim = { BRASS, M.WoodPlanks },
		bands = { { 5, 1, WINE, M.Fabric }, { -7, 1.4, BONE, M.Fabric } },
		light = if last then rgb(255, 184, 132) else rgb(255, 196, 132),
		bright = 2.2,
		door = "slab", doorColor = WINE, doorMaterial = M.WoodPlanks,
		arch = "arch_stone",
		hazard = { id = "wax", name = "Hot wax", shape = "circle", status = "burn", color = rgb(255, 170, 84) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a tent pole: rope round it, a lit collar, a brass foot
				local p = b:post(at, room.H, 2.4, WOOD, M.Wood, { name = "TentPole", role = false })
				for k = 0, 2 do
					b:deco(V3(0.8, 3, 3), F(at + V3(0, 5 + k * 1.3, 0)) * UP, BONE, M.Fabric, { shape = CYL, name = "PoleRope", role = false })
				end
				b:deco(V3(1.4, 4.4, 4.4), F(at + V3(0, 0.7, 0)) * UP, BRASS, M.Metal, { shape = CYL, name = "PoleFoot", role = false })
				b:deco(V3(1, 3.4, 3.4), F(at + V3(0, 13, 0)) * UP, BRASS, M.Metal, { shape = CYL, name = "PoleCollar", role = false })
				b:glow(at + V3(0, 14.3, 0), 1.6, HOUSE, 34, 1.5, BALL, "glow_bloom")
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				local c = kit(b)
				if (room.nth or 1) == 2 then
					-- a trunk of costumes, its lid thrown back
					local p = b:solid(V3(8, 3.8, 4.4), cf * F(0, 1.9, 0), WINE, M.WoodPlanks, { name = "Trunk", role = false })
					c.box(cf * F(0, 5.4, 2.4) * A(0.25, 0, 0), 8, 3.4, 0.8, WINE, M.WoodPlanks, "TrunkLid", { shadow = true })
					for s = -1, 1, 2 do
						c.box(cf * F(s * 2.6, 1.95, 0), 0.7, 4, 4.7, BRASS, M.Metal, "TrunkStrap")
					end
					c.ball(cf * F(-1, 3.8, 0), 5.4, 1.9, 3.4, COATS[2], M.Fabric, "TrunkCloth")
					return p
				end
				-- a sweet cart: a red box on two wheels under a striped cover
				local p = b:solid(V3(7, 3.4, 4.2), cf * F(0, 2.7, 0), RED, M.WoodPlanks, { name = "Cart", role = false })
				for s = -1, 1, 2 do
					c.rod(cf * F(s * 2.5, 1.6, -2.2) * ACROSS, 0.6, 3.2, WOOD, M.WoodPlanks, "CartWheel")
					c.rod(cf * F(s * 3.2, 6.6, 0) * UP, 4.6, 0.4, BRASS, M.Metal, "CartPole")
				end
				c.box(cf * F(0, 9, 0), 8.4, 0.7, 5.6, BONE, M.Fabric, "CartRoof", { shadow = true })
				c.box(cf * F(0, 9.05, 0), 2.8, 0.8, 5.7, RED, M.Fabric, "CartRoof")
				c.ball(cf * F(0, 4.6, 0), 5.8, 1.8, 3.2, rgb(240, 196, 120), M.SmoothPlastic, "Sweets")
				return p
			end,
		},
		dress = function(b: any, room: any)
			local c = kit(b)
			local rich = (room.rank or 1) >= 4
			local nth = (room.nth or 1)
			local set = ROOM[(nth - 1) % #ROOM + 1]
			local n = if room.kind == "break" then 54 elseif rich then 50 else 40
			b:sides(room, n, function(base, i, _n, side)
				local list = set[1]
				list[(i + (if side == "left" then 0 else 2) - 1) % #list + 1](b, c, base, i + (if side == "left" then 0 else 1), rich)
			end)
			b:ends(room, 30, function(base, i)
				local list = set[2]
				list[(i - 1) % #list + 1](b, c, base, i, rich)
			end)
			canvas(b, c, room, nth, rich)
			-- the ground: a worn way down the middle; in the canal the bed itself, its planks along the sides and two rails
			if nth % 4 == 3 then
				b:flat(room, 0, room.D / 2, 24, room.D - 12, rgb(70, 66, 74), M.Mud)
				for s = -1, 1, 2 do
					b:flat(room, s * 12.6, room.D / 2, 1.6, room.D - 12, rgb(120, 92, 66), M.WoodPlanks)
					b:flat(room, s * 4, room.D / 2, 0.7, room.D - 12, IRON, M.Metal)
				end
				carousel(b, c, room)
			else
				b:runner(room, 12, room.D - 14, if nth % 4 == 2 then PLUM elseif nth % 4 == 0 then INK else WINE)
				local rows = if room.kind == "break" then 1 elseif rich then 2 else math.clamp(math.floor(room.D / 64), 2, 3)
				for k = 1, rows do
					bunting(b, c, room, k * room.D / (rows + 1), room.H - 3, k, rich)
				end
			end
			if last and nth % 4 ~= 2 and room.kind == "halls" then
				local text = if nth % 4 == 1 then "A QUIET HOUSE LETS THE GUEST GO" elseif nth % 4 == 3 then "PLEASE DO NOT CLAP" else "HANDS DOWN WHEN THE HOST BOWS"
				board(b, c, room:cf(17, 0, room.D - 5) * A(0, pi - 0.2, 0), text)
			end
			if nth % 4 == 1 then
				-- stamped slips, all over
				for k = 1, if room.kind == "break" then 3 elseif rich then 6 else 5 do
					b:flat(room, b.rand(-room.W / 2 + 14, room.W / 2 - 14), b.rand(16, room.D - 16), 2.2, 1.2, if k % 3 == 0 then RED else PALE, M.Fabric, nil, b.rand(0, 3))
				end
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			local top = room.floorY + room.H
			b:deco(V3(0.4, top - at.Y, 0.4), F(at.X, (top + at.Y) / 2, at.Z), rgb(54, 46, 58), M.Metal, { name = "Wire", role = "chain" })
			b:deco(V3(1.4, 4.6, 4.6), F(at + V3(0, 1.9, 0)) * UP, WINE, M.Metal, { shape = CYL, name = "Shade", role = false })
			b:deco(V3(0.8, 2.6, 2.6), F(at + V3(0, 2.9, 0)) * UP, BRASS, M.Metal, { shape = CYL, name = "Shade", role = false })
			return b:deco(V3(3, 3, 3), F(at), HOUSE, M.Neon, { shape = BALL, name = "Lamp", role = "glow_bloom" })
		end,
		bossGrow = 1.3,
		boss = function(b: any, room: any)
			local c = kit(b)
			local D, W, H = room.D, room.W, room.H
			-- the end of the tent: canvas in stripes from the roof to the ground, drawn aside round a black way out
			for k = -4, 4 do
				local x = k * 9.4
				local h = H - 3
				c.box(room:cf(x, h / 2, D - 1.4 - (math.abs(k) % 2) * 0.5), 9.6, h, 0.8, if k % 2 == 0 then WINE else rgb(168, 142, 116), M.Fabric, "TentWall")
			end
			-- three hooded footlights on the north edge, as tall as the host: one goes dark for each bow
			for k = -1, 1 do
				local at = room:cf(k * 21, 0, D - 9) * A(0, pi, 0)
				c.rod(at * F(0, 0.8, 0) * UP, 1.6, 6, BRASS, M.Metal, "FootlightBase")
				b:solid(V3(15, 1.2, 1.2), at * F(0, 8.4, 0) * UP, IRON, M.Metal, { name = "FootlightPost", shape = CYL, role = false })
				c.rod(at * F(0, 16.4, -0.4) * A(0.35, 0, 0) * ACROSS, 4.6, 5.4, INK, M.Metal, "FootlightHood", { shadow = true })
				c.rod(at * F(0, 16.4, -0.4) * A(0.35, 0, 0) * F(0, 0, -2) * ACROSS, 0.8, 5.8, BRASS, M.Metal, "FootlightRim")
				local lens = c.rod(at * F(0, 16.4, -0.4) * A(0.35, 0, 0) * F(0, 0, -2.5) * ACROSS, 0.5, 4.4, HOUSE, M.Neon, "Footlight")
				lens:SetAttribute("Footlight", k + 2)
				b:light(lens, HOUSE, 46, 1.8)
				-- its sign on the floor in front of it: one ring, two, three
				for ring = 1, k + 2 do
					local mark = b:deco(V3(0.1, 8.4 - ring * 2.2, 8.4 - ring * 2.2), at * F(0, 0.07 + ring * 0.014, -11) * UP, if ring % 2 == 1 then BRASS else INK, M.SmoothPlastic, { name = "FloorMark", role = false, shape = CYL })
					mark:SetAttribute("FootlightMark", k + 2)
				end
			end
			-- one folding chair, facing the way in
			local chair = room:cf(0, 0, D - 13) * A(0, pi, 0)
			if not last then
				local red = c.box(chair * F(0, 4, 0), 5, 0.5, 4.4, RED, M.Fabric, "ChairSeat", { shadow = true })
				red:SetAttribute("Chair", true)
				c.box(chair * F(0, 7.4, 2.2) * A(-0.14, 0, 0), 5, 2.6, 0.5, RED, M.Fabric, "ChairBack")
				for s = -1, 1, 2 do
					c.box(chair * F(s * 2.6, 4.4, 1.2) * A(-0.3, 0, 0), 0.5, 9.4, 0.5, WOOD, M.Wood, "ChairLeg")
					c.box(chair * F(s * 2.6, 2.1, 0) * A(0.7, 0, 0), 0.5, 5.4, 0.5, WOOD, M.Wood, "ChairLeg")
				end
			end
			-- the ticket window, closed; and the house, seated either side and very quiet
			local w = room:cf(-34, 0, D) * A(0, pi, 0)
			c.wall(w * F(0, 6, -3), 9, 12, 5, TEAL, M.WoodPlanks, "TicketWindow")
			c.box(w * F(0, 7, -5.5), 5.6, 4, 0.5, BRASS, M.CorrodedMetal, "Shutter")
			c.box(w * F(0, 4.6, -5.8), 7, 0.6, 1.8, WOOD, M.WoodPlanks, "Counter")
			c.box(w * F(0, 12.6, -3.2), 10.4, 1.2, 6.4, WINE, M.Fabric, "BoothRoof", { shadow = true })
			local p = room:cf(34, 0, D) * A(0, pi, 0)
			posters(b, c, p, 1, true)
			K.bossRing(b, room)
			local _ = W
		end,
	}
	-- a boss's room is dressed by itself: the crowd in its seats down both sides, clear of the ring
	local halls = T.dress
	T.dress = function(b: any, room: any)
		if room.kind ~= "boss" then
			halls(b, room)
			return
		end
		local c = kit(b)
		local rich = (room.rank or 1) >= 4
		b:sides(room, if rich then 36 else 28, function(base, i)
			if i % 3 == 0 then
				lantern(b, c, base, i)
				return
			end
			-- two rows of seats and who sits in them: puppets as big as people, bigger in a big tent, hands in their laps
			local k0 = if rich then 1.7 else 1.2
			c.wall(base * F(0, 1.7 * k0, -1.8 * k0), 15 * k0, 3.4 * k0, 3.6 * k0, WOOD, M.WoodPlanks, "Bench")
			c.wall(base * F(0, 0.8 * k0, -5.2 * k0), 15 * k0, 1.6 * k0, 3.2 * k0, dark(WOOD, 0.12), M.WoodPlanks, "Bench")
			for k = 0, 3 do
				local back = k % 2 == 0
				local at = base * F((k - 1.5) * 3.6 * k0, (if back then 3.4 else 1.6) * k0, (if back then -1.8 else -5.2) * k0)
				local col = COATS[(k * 2 + i) % #COATS + 1]
				c.rod(at * F(0, 1.5 * k0, 0) * UP, 3 * k0, 2 * k0, col, M.Fabric, "Audience")
				c.ball(at * F(0, 3.8 * k0, 0) * A(0, 0, ((k + i) % 3 - 1) * 0.2), 1.9 * k0, 1.9 * k0, 1.9 * k0, PALE, M.SmoothPlastic, "AudienceHead")
				c.box(at * F(0, 3.8 * k0, -0.88 * k0), k0, 0.26 * k0, 0.2 * k0, INK, M.SmoothPlastic, "AudienceEyes")
				c.box(at * F(0, 1.1 * k0, -k0), 1.6 * k0, 0.6 * k0, 0.9 * k0, PALE, M.SmoothPlastic, "AudienceHands")
			end
		end)
		b:ends(room, 30, function(base, i)
			posters(b, c, base, i, rich)
		end)
		canvas(b, c, room, 1, rich)
		-- the tent over it: canvas from the middle pole's ring down to the walls, a tear in it here and there
		local mid, n = room:cf(0, room.H - 1.2, room.D / 2), if rich then 12 else 8
		local r = math.min(room.W, room.D) / 2 - 4
		for k = 0, n - 1 do
			if k % 5 ~= 3 then
				c.box(mid * A(0, k / n * pi * 2, 0) * F(0, -2.2, -r / 2) * A(-0.09, 0, 0), 2 * r * math.tan(pi / n) * 0.62, 0.4, r, if k % 2 == 0 then WINE else rgb(168, 142, 116), M.Fabric, "TentRoof")
			end
		end
		c.rod(mid * F(0, -1.6, 0) * UP, 2.4, 8, BRASS, M.Metal, "TentRing")
		bunting(b, c, room, room.D * 0.3, room.H - 6, 0, rich)
		bunting(b, c, room, room.D * 0.55, room.H - 6, 1, rich)
	end
	return T
end
