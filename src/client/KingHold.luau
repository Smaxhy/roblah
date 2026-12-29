--[[
	HELD INSTEAD OF PRESSED (BitLeveling, client): the form's key and its slot call one of the four Monarchs when they are
	held, once a day, for whoever let them go (server/HunterLive/Measure/KingCall; whose turn it is: KingCall on the body).
	No button of its own. For everybody else, and once today's call is spent, a press is answered at once, as ever.

		local H = KingHold.new({ who = fn -> string?, slot = fn -> FormSlot?, press = fn, call = fn })
		H.key(down) -> bool            a key or a controller's button: true: it waits for the release (short: o.press)
		H.button(down, spent) -> bool  a finger on the slot: its short press stays the button's own (UI/FormSlot);
		                               spent(): it was held to the end, and is no press
		H.line(boss) -> string?        what stands beside the slot: only while there's a boss to call them for
]]
local KingHold = {}
KingHold.TIME = 0.5

function KingHold.new(o: any): any
	local H: any = {}
	local busy = false
	local function hold(down: () -> boolean, full: (() -> ())?, short: (() -> ())?): boolean
		if busy then
			return true
		elseif o.who() == nil then
			return false
		end
		busy = true
		task.spawn(function()
			local t0 = os.clock()
			local done = false
			while not done and down() do
				local slot = o.slot()
				local k = (os.clock() - t0) / KingHold.TIME
				if slot then
					slot:held(math.clamp(k, 0.01, 1))
				end
				done = k >= 1
				if not done then
					task.wait()
				end
			end
			local slot = o.slot()
			if slot then
				slot:held(0)
			end
			busy = false
			if done then
				if full then
					full()
				end
				o.call()
			elseif short then
				short()
			end
		end)
		return true
	end
	function H.key(down: () -> boolean): boolean
		return hold(down, nil, o.press)
	end
	function H.button(down: () -> boolean, spent: () -> ()): boolean
		return hold(down, spent, nil)
	end
	function H.line(boss: boolean): string?
		local who = o.who()
		return if boss and who then "Hold: call " .. who else nil
	end
	return H
end

return KingHold
