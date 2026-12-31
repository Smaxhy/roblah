-- The Shattered Sky: Breakwater gets up on the Sluice (its own film), and fights a C-rank Hunter who keeps the well between them.
local V = require("@lune/roblox").Vector3
return {
	seconds = 34, warm = 8, seed = 83, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "f", age = 17, rank = 3 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "reef" })
	end },
	camera = { zoom = 30, pitch = -14 },
	timeline = {
		{ t = -0.8, call = function(K)
			K.h.vtask.spawn(function()
				K.h.admin({ op = "shattered", to = "breakwater" })
			end)
		end },
		{ t = 13.6, look = { at = "boss", pitch = -13, pace = 5 } },
		{ t = 14, move = { to = "boss", stop = 14 } },
		{ t = 16, blows = 14, every = 0.4 },
		{ t = 22, call = function(K)
			-- (behind the well, and it rushes)
			local X = K.HL.arcs.sky
			local Z = X.guard.of.breakwater
			local m = Z.m
			if m then
				local at = m.model.PrimaryPart.Position
				local d = (Z.mid - at) * V.new(1, 0, 1)
				K.me.Character:PivotTo(K.me.Character:GetPivot().Rotation + Z.mid + d.Unit * 30 + V.new(0, 3, 0))
				for _, id in m.def.sp or {} do
					m.cds[id] = if id == "sk_sluice" then 0 else K.h.now() + 12
				end
				m.nextSpecial = 0
			end
		end },
		{ t = 30, blows = 10, every = 0.4 },
	},
	music = false,
}
