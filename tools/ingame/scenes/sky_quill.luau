-- The Shattered Sky: Snowquill stands up on Quill Pass (its own film), then flies at an A-rank Hunter who stands behind a fir.
local V = require("@lune/roblox").Vector3
return {
	seconds = 32, warm = 17, seed = 87, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "f", age = 24, rank = 5 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "frost" })
	end },
	camera = { zoom = 28, pitch = -12 },
	timeline = {
		{ t = -0.8, call = function(K)
			K.h.vtask.spawn(function()
				K.h.admin({ op = "shattered", to = "snowquill" })
			end)
		end },
		{ t = 13.4, look = { at = "boss", pitch = -12, pace = 5 } },
		{ t = 14, move = { to = "boss", stop = 14 } },
		{ t = 16, blows = 12, every = 0.4 },
		{ t = 22, call = function(K)
			-- (behind a fir, and it comes flying)
			local Z = K.HL.arcs.sky.guard.of.snowquill
			local m = Z.m
			if m then
				local q = Z.def.posts[2]
				local at = Z.mid + V.new(q[1], 0, q[2])
				local out = V.new(q[1], 0, q[2]).Unit
				local up = V.new(0, m.model.PrimaryPart.Position.Y - Z.mid.Y, 0)
				m.model:PivotTo(m.model:GetPivot().Rotation + (at - out * 34 + up))
				K.me.Character:PivotTo(K.me.Character:GetPivot().Rotation + at + out * 11 + V.new(0, 3, 0))
				for _, id in m.def.sp or {} do
					m.cds[id] = if id == "sk_back" then 0 else K.h.now() + 12
				end
				m.nextSpecial = 0
			end
		end },
		{ t = 22.2, look = { at = "boss", pitch = -14, pace = 9 } },
		{ t = 26.5, move = { to = "boss", stop = 12 } },
		{ t = 27.5, blows = 10, every = 0.4 },
	},
	music = false,
}
