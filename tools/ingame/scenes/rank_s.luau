-- YOUR RANK RISES TO S, before the Hunter HQ: a stair out of black water, and your stone at the top of it.
-- out on the street, and whatever the way here set off (a rank, a crown, a power to pick) is over and forgotten
local function quiet(K: any)
	K.h.admin({ op = "spot", id = "hq_entrance" })
	local C = K.h.require(K.h.clientRoot.Cinematics)
	for _ = 1, 40 do
		K.h.wait(0.5)
		if not C.showing() and not C.returning() then
			break
		end
	end
	-- (in front of its doors, looking at them)
	local V3, CF = K.h.roblox.Vector3, K.h.roblox.CFrame
	local p = K.me.Character:GetPivot().Position + V3.new(0, 0, -52)
	local hit = K.h.Loader.globals.TestRaycast(p + V3.new(0, 30, 0), V3.new(0, -60, 0), nil)
	p = (if hit then hit.Position else p) + V3.new(0, 3.2, 0)
	K.me.Character:PivotTo(CF.lookAt(p, p + V3.new(0, 0, 1)))
	-- (and what it told you has gone from the screen)
	for i = 1, 10 do
		K.h.wait(1.5)
		K.h.call("hwPower", { pick = (i - 1) % 3 + 1 })
	end
	K.h.wait(4)
	C.forget()
end
return {
	quiet = quiet,
	seconds = 9.5, warm = 1, seed = 77,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, preset = "typicalA" },
	place = { setup = quiet },
	timeline = {
		{ t = 0, move = { ahead = 1 }, long = 0.9 },
		{ t = 1, admin = { op = "rank", rank = 6 } },
	},
	-- (the game plays no music of its own here)
	music = false,
	camera = { zoom = 15, pitch = -8, yaw = 180 },
}
