--[[
	THE CAMERA INSIDE A HOME, A GUILD HOUSE OR A SHOP (BitLeveling). Roblox's camera looks through glass and lets
	the picture's edge cut into a wall: with your back to one you saw the street outside, the roof from below and the
	city's underside. In a room every frame ends here:

		RoomCamera.fit(focus, pos, ray, look) -> pos     where the camera may stand, looking at `focus` (your head) from `pos`
			ray(from, dir) -> how far, the face's normal, the part: the first thing that stops a body, a window's pane with it

	  - the line from your head to the camera goes through nothing, and ends CLEAR of what it meets, measured square off
	    its face (the picture's corners stand that far before the eye)
	  - there it is pushed off whatever is beside it, over it and under it
	  - and a floor is under it: where there is none it is not in the room, and it comes nearer till there is
]]
local RoomCamera = {}
RoomCamera.CLEAR = 1.15 -- the picture's corners: half a stud ahead, and as far aside as a wide screen shows
RoomCamera.DROP = 18 -- the floor under the camera is no deeper below your head than this (past a parapet it is)

local V = Vector3.new
local WAYS = { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1), V(0, -1, 0), V(0, 1, 0), V(0.707, 0, 0.707), V(-0.707, 0, 0.707), V(0.707, 0, -0.707), V(-0.707, 0, -0.707) }

type Ray = (from: Vector3, dir: Vector3) -> (number?, Vector3?, any?)

-- off everything nearer than CLEAR
local function off(p: Vector3, ray: Ray, clear: number): Vector3
	for _ = 1, 2 do
		local moved = false
		for _, way in WAYS do
			local far, normal = ray(p, way * clear)
			if far and normal then
				-- (square off the face; between two near walls: half way)
				local gap = far * math.abs(way:Dot(normal))
				if gap < clear - 0.01 then
					local push = clear - gap
					local back = ray(p, normal * (push + clear))
					if back then
						push = math.min(push, math.max(0, (back - gap) / 2))
					end
					if push > 0.01 then
						p += normal * push
						moved = true
					end
				end
			end
		end
		if not moved then
			break
		end
	end
	return p
end
RoomCamera.off = off

-- along a line till CLEAR before the first thing on it
local function along(from: Vector3, to: Vector3, ray: Ray, clear: number): Vector3
	local d = to - from
	local far = d.Magnitude
	if far < 0.05 then
		return from
	end
	local way = d / far
	local hit, normal = ray(from, way * (far + clear * 2))
	if not hit then
		return to
	end
	local face = if normal then math.abs(way:Dot(normal)) else 1
	local free = hit - clear / math.max(face, 0.25)
	return from + way * math.clamp(free, 0, far)
end

-- does the picture's edge stand in something? (the picture half a stud before the eye, out to its corners)
local function cut(p: Vector3, look: CFrame?, ray: Ray): boolean
	if look then
		for _, c in { V(-0.84, 0.36, -0.5), V(0.84, 0.36, -0.5), V(-0.84, -0.36, -0.5), V(0.84, -0.36, -0.5) } do
			if ray(p, look:VectorToWorldSpace(c)) then
				return true
			end
		end
	end
	return false
end

-- the room's own floor is under it (what the windows show, RoomShell.view, has floors too: it is not in the room there)
local function indoors(p: Vector3, focus: Vector3, ray: Ray): boolean
	local far, _, part = ray(p, V(0, -math.max(6, p.Y - focus.Y + RoomCamera.DROP), 0))
	return far ~= nil and not (part ~= nil and string.sub(part.Name, 1, 4) == "View")
end

function RoomCamera.fit(focus: Vector3, pos: Vector3, ray: Ray, look: CFrame?): Vector3
	local clear = RoomCamera.CLEAR
	-- (your head itself may be against a wall: the line starts clear of it)
	local from = off(focus, ray, clear)
	local at = from
	local want = pos
	for try = 1, 6 do
		at = off(along(from, want, ray, clear), ray, clear)
		-- (pushed aside it may have gone behind a corner)
		local d = at - from
		if d.Magnitude > 0.1 then
			local hit = ray(from, d)
			if hit then
				at = from + d.Unit * math.max(0, hit - clear)
			end
		end
		if indoors(at, focus, ray) and not ray(focus, at - focus) and not cut(at, look, ray) then
			return at
		end
		want = from + (at - from) * 0.7
	end
	return if ray(focus, from - focus) then focus else from
end

return RoomCamera
