--[[
	ASKING ROBLOX FOR AN EDITABLE MESH OR PICTURE, AND ASKING AGAIN (BitLeveling, client).

	Bodies, clothes, weapons, monsters, the city and the effects' pictures all share one small
	memory budget for editable meshes and images. While a player joins they all ask at once, and
	for a moment there's none left: AssetService gives nil. That's no reason to leave a weapon as
	blocks, or somebody without an arm, for the rest of the visit: a moment later there's room.

		local em, why, msg = MeshTry.make(function() return assets:CreateEditableMesh() end, opts)
		why: "short" (no room, after every try), "refused" (this game or device isn't allowed; msg)
		opts.wait    fn() yields a frame (task.wait)
		opts.tries   how often it asks (TRIES)
		opts.front   true: you, and what the opening shows. While one of these waits for room nobody else
		             takes any (at the start everything asks at once, and the giant hand was left a plain shape)
		opts.worked  true: it has worked here before, so an error is one to try again after

		MeshTry.both(part) -> part    a model made here is drawn from both sides. Every maker of a MeshPart calls it:
		in December 2026 the ones made while the game runs lost their near sides on some computers when the camera came
		close (you looked into a sleeve at the bare arm, and through a house's front at the inside of its back wall),
		though their faces are turned as Roblox's own page asks. Drawn from both sides there is no side to lose.
]]
local MeshTry = {}
MeshTry.TRIES = 9 -- (about four seconds in all)
MeshTry.FRONT_TRIES, MeshTry.YIELD = 60, 15 -- (one in front asks every few frames; the rest stands aside this many seconds at most)
MeshTry.need = 0 -- (how many in front are waiting for room now)
-- a small phone really has no more room: after this many in a row got nothing at all, the next ones ask only FEW times
-- for DRY seconds (each waited four seconds, one after the other, and the opening was never ready). One that gets
-- through ends it.
MeshTry.ROW, MeshTry.DRY, MeshTry.FEW = 2, 10, 3
local row, dryUntil = 0, 0
MeshTry.short = 0 -- (how often there was no room: the mod menu and the checks read it)

function MeshTry.make(create: () -> any, opts: any?): (any, string?, string?)
	local wait = opts and opts.wait or task.wait
	local front = opts ~= nil and opts.front == true
	local tries = if front then math.max(opts.tries or 0, MeshTry.FRONT_TRIES) else opts and opts.tries or MeshTry.TRIES
	if os.clock() < dryUntil then
		tries = math.min(tries, if front then 1 else MeshTry.FEW) -- (an opening has a hundred shapes: once each)
	end
	local why, msg = "short", nil
	local waits = false
	local function done(...: any): ...any
		if waits then
			waits = false
			MeshTry.need -= 1
		end
		return ...
	end
	for i = 1, tries do
		if not front and MeshTry.need > 0 then
			local by = os.clock() + MeshTry.YIELD
			while MeshTry.need > 0 and os.clock() < by do
				wait()
			end
		end
		local ok, made = pcall(create)
		if ok and made ~= nil then
			row, dryUntil = 0, 0
			return done(made, nil, nil)
		end
		if ok then
			why, msg = "short", nil
			MeshTry.short += 1
			if front and not waits then
				waits = true
				MeshTry.need += 1
			end
		else
			why, msg = "refused", tostring(made)
			if not (opts and opts.worked) then
				return done(nil, why, msg)
			end
		end
		if i < tries then
			for _ = 1, if front then 4 else math.min(6 * i, 45) do
				wait()
			end
		end
	end
	if why == "short" then
		row += 1
		if row >= MeshTry.ROW then
			dryUntil = os.clock() + MeshTry.DRY
		end
	end
	return done(nil, why, msg)
end

function MeshTry.both(part: any): any
	if part then
		pcall(function()
			part.DoubleSided = true
		end)
	end
	return part
end

return MeshTry
