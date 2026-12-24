--[[
	EVERY PERSON A SCENE BUILDS IS THE PLAIN R6 ONE: keeps each figure Hunter/R6Rig builds while a
	test plays a scene (the opening, the title, the walked city), then holds it to tests/r6_contract.
		local watch = require("./r6_watch")(R6Rig)
		... play the scene, calling watch.look() while it runs ...
		watch.done(check, "the opening's people", least)
]]
local contract = require("./r6_contract")
return function(R6Rig: any): any
	local build = R6Rig.build
	local all, faults, looks = {}, {}, 0
	R6Rig.build = function(...)
		local m = build(...)
		table.insert(all, m)
		return m
	end
	local w = {}
	-- everyone standing now, as the scene has them (mid-move, some held still)
	function w.look()
		for i, m in all do
			local alive = pcall(function() return m.Name end)
			if alive and m.Parent ~= nil then
				looks += 1
				-- (client/Actors' people are puppets of a film: no Humanoid, a child is the body made smaller)
				local puppet = m:GetAttribute("Actor") == true
				for _, f in contract(m, { posed = true, anchored = true, unseen = true, scale = m:GetAttribute("ActorScale") }) do
					if not (puppet and f == "no Humanoid") then
						faults[m.Name .. ": " .. f] = true
					end
				end
			end
		end
	end
	function w.done(check: any, what: string, least: number?)
		R6Rig.build = build
		local t = {}
		for f in faults do table.insert(t, f) end
		table.sort(t)
		check(#all >= (least or 1) and looks > 0 and #t == 0, string.format("%s are plain R6 characters, whatever they wear (%d of them, looked at %d times)", what, #all, looks) .. (if #t > 0 then ": " .. table.concat(t, "; ", 1, math.min(5, #t)) else ""))
	end
	return w
end
