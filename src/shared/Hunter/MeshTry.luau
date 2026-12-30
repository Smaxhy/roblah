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
		opts.worked  true: it has worked here before, so an error is one to try again after

		MeshTry.both(part) -> part    a model made here is drawn from both sides. Every maker of a MeshPart calls it:
		in December 2026 the ones made while the game runs lost their near sides on some computers when the camera came
		close (you looked into a sleeve at the bare arm, and through a house's front at the inside of its back wall),
		though their faces are turned as Roblox's own page asks. Drawn from both sides there is no side to lose.
]]
local MeshTry = {}
MeshTry.TRIES = 9 -- (about four seconds in all)
MeshTry.short = 0 -- (how often there was no room: the mod menu and the checks read it)

function MeshTry.make(create: () -> any, opts: any?): (any, string?, string?)
	local wait = opts and opts.wait or task.wait
	local tries = opts and opts.tries or MeshTry.TRIES
	local why, msg = "short", nil
	for i = 1, tries do
		local ok, made = pcall(create)
		if ok and made ~= nil then
			return made, nil, nil
		end
		if ok then
			why, msg = "short", nil
			MeshTry.short += 1
		else
			why, msg = "refused", tostring(made)
			if not (opts and opts.worked) then
				return nil, why, msg
			end
		end
		if i < tries then
			for _ = 1, math.min(6 * i, 45) do
				wait()
			end
		end
	end
	return nil, why, msg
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
