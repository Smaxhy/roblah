-- THE OPENING (client/OpeningSeven), as the game plays it: your own Hunter on the bridge, seven seconds by the clock, the name, and
-- what stands behind it coming up under the dark. CLASS=mage ... another weapon; NEW=1: nobody yet, the Hunter of our own.
local process = require("@lune/process")
local class = process.env.CLASS or "fighter"
return {
	seconds = tonumber(process.env.SECS) or 8.6, warm = 6, seed = 12, far = 2600, farFx = 2600,
	hunter = { first = "Rowan", class = class, age = 24, rank = 5 },
	camera = { zoom = 13, pitch = -6 },
	timeline = {
		{ t = -5.8, call = function(K)
			local OS = K.h.require(K.h.clientRoot.OpeningSeven)
			local OC = K.h.require(K.h.clientRoot.OpeningCutscene)
			local life = K.life or K.S.sessions[K.me].profile.Data.life
			K.prep = OS.prepare(if process.env.NEW then nil else OC.mine(life))
			K.t0 = K.h.now()
			K.h.vtask.spawn(function()
				while not K.prep.whole() do
					K.h.vtask.wait(0.05)
				end
				print(string.format("  ready after %.1f s%s", K.h.now() - K.t0, if K.prep.why then ": " .. K.prep.why else ""))
			end)
		end },
		{ t = 0.2, call = function(K)
			local OS = K.h.require(K.h.clientRoot.OpeningSeven)
			K.h.vtask.spawn(function()
				local t = K.h.now()
				local good = OS.play({ prep = K.prep })
				print(string.format("  played: %s, %.2f s from the first picture to the menu", tostring(good), K.h.now() - t))
			end)
		end },
	},
	music = false,
}
