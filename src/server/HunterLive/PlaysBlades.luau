--[[
	PLAYS OF BLADE AND BODY, ON THE SERVER (BitLeveling, ORIGINAL). Hunter/PlaysBlades says what each
	is. Installed by server/HunterLive/Plays: R[play] = (c, ab, form) -> (), with c the cast (its
	header lists what a cast can do: after, run, again, onBlow, onStruck, onDodge, onSwing, onFell,
	onCast, hit, all, mend, say, show) and T the tools (put, go, toward, facing, nearest, picked...).
]]
return function(R: { [string]: (any, any, string) -> () }, T: any)
	local H, flat = T.H, T.flat
	local V = Vector3.new

	-- one end where you stood, the other where you stand when you press
	function R.thread(c, ab, _form)
		local from = c.root.Position
		local over = false
		c.say("fix", { at = from, left = ab.duration, range = ab.range })
		local function pull()
			if over then
				return
			end
			over = true
			c.stopWaiting()
			local here = c.root.Position
			local off = V(here.X - from.X, 0, here.Z - from.Z)
			local len = math.min(off.Magnitude, ab.range)
			local dir = if off.Magnitude > 0.5 then off.Unit else flat(c.root.CFrame.LookVector)
			len = math.max(len, 8)
			c.all(H.along(from - dir * 2, dir, len + 4, ab.width), 1, from)
			c.say("pull", { at = from, to = from + dir * len, dir = dir })
		end
		c.again(ab.duration, "PULL", function()
			pull()
		end)
		c.after(ab.duration, pull)
	end
end
