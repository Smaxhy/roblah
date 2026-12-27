--[[
	PUT IT ON, right where you got it (BitLeveling, client). The owner: "just make it equip on the spot, not
	that you gotta go to life and back". One button for every screen that hands you a piece of gear: the
	Auction House, the Forge, the shops, the plate after a Gate. (A chest's pop-up has a smaller one of its
	own, UI/ChestPop.) The body in the street or the Gate changes with it: server equipGear and wearEquip.

		PutOn.go(it, done)            it = { id, wear? }; done(true) when it is on you. client/App sets it
		PutOn.isWear(id) -> boolean   a piece to wear (anything else is for the hand, or carried)
		PutOn.button(o) -> button     says EQUIP, then ON YOU. o: Kit.button's own, and
		    it = { id, wear? }        what it puts on
		    better = false            what you have on is better: the quiet colour
		    pressed = () -> ()        the moment it's pressed
		    after = (ok) -> ()        when the server has answered
	The button's attribute "On" is true once it's on you.
]]
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)

local PutOn = {}
PutOn.go = nil :: any
PutOn.WORD, PutOn.DONE = "EQUIP", "ON YOU"

function PutOn.isWear(id: any): boolean
	local head = if type(id) == "string" then string.sub(id, 1, 3) else ""
	return head == "wr_" or head == "jr_"
end

function PutOn.button(o: any): any
	local it = { id = o.it.id, wear = o.it.wear or PutOn.isWear(o.it.id) or nil }
	local opts = table.clone(o)
	opts.it, opts.better, opts.pressed, opts.after = nil, nil, nil, nil
	opts.name = o.name or "Equip"
	opts.text = o.text or PutOn.WORD
	opts.style = o.style or (if o.better == false then "secondary" else "primary")
	opts.enabled = o.enabled ~= false and PutOn.go ~= nil
	local b: any, setEnabled: any = nil, nil
	local busy = false
	opts.onClick = function()
		if busy or not PutOn.go then
			return
		end
		busy = true
		setEnabled(false)
		if o.pressed then
			o.pressed()
		end
		PutOn.go(it, function(ok: boolean?)
			busy = false
			if b.Parent then
				if ok then
					b:SetAttribute("On", true)
					b.Text = PutOn.DONE
				else
					setEnabled(true) -- (the server's reason is up as a line of its own)
				end
			end
			if ok then
				Motion.sound("equip")
			end
			if o.after then
				o.after(ok == true)
			end
		end)
	end
	b, setEnabled = Kit.button(opts)
	return b
end

return PutOn
