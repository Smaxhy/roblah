--[[
	WHAT THE SYSTEM WRITES (client/Beneath/Panel), over the real fight and its HUD.
		RIG_REAL=1 lune run tools/ingame/play beneath_panel OUTDIR
]]
local process = require("@lune/process")
return {
	seconds = tonumber(process.env.SECS) or 14, warm = 1, seed = 23, far = 900,
	hunter = { first = "Rowan", class = process.env.CLASS or "mage", age = 27, rank = 6, form = "hunter_s" },
	place = { setup = function(K)
		K.h.admin({ op = "beneath", to = "ready" })
		local r = K.h.admin({ op = "beneath", to = "boss" })
		print("  down: " .. tostring(r and (r.error or r.toast or r.ok)))
		K.h.wait(3)
	end },
	camera = { zoom = 16, pitch = -12 },
	timeline = (function()
		local function say(t: number, d: (any) -> any): any
			return { t = t, call = function(K)
				local hum = K.me.Character and K.me.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					hum.Health = hum.MaxHealth -- (here it is only what is written that counts)
				end
				K.h.require(K.h.clientRoot.Beneath.Panel).on(d(K.h.require(K.h.sharedRoot.Beneath.Words)))
			end }
		end
		return {
			say(0.5, function(W)
				return { cue = "sysPower", title = W.POWERS.replicate[1], line = W.POWERS.replicate[2] }
			end),
			say(4.5, function(W)
				return { cue = "sysLearned", line = string.format(W.LEARNED, "STRIKES FROM FAR OFF") }
			end),
			say(7.6, function(_)
				return { cue = "sysFailure" }
			end),
			say(8, function(_)
				return { cue = "sysHush", on = true }
			end),
		}
	end)(),
	music = false,
}
