--[[
	SOMEBODY IN THE STREET HAS SOMETHING TO SAY (BitLeveling: server/HunterLive/LifePeople). The
	next person of the life's main story, met where they stand: their name, their words, and the
	answers a card would have, as buttons. Then what came of it, and one way on.

		TalkBox.show(gui, call, toast, { key, name, title, text, face?, choices = { { i, label, hint, go, shut } }, again?, shut? })
			face = { look = a Hunter/Looks look } | { appearance = a relation's }: who is talking, beside
			their words (what they wear out here is what they wear in the picture)
		TalkBox.tell(gui, title, text)      what came of a story whose card came up out here (client/App)
		TalkBox.close()        TalkBox.isOpen()

	Kit.window, like every panel. LATER closes it: they stay where they are for the year.
]]

local Kit = require(script.Parent:WaitForChild("Kit"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Format = require(script.Parent:WaitForChild("Format"))
local AvatarView = require(script.Parent:WaitForChild("AvatarView")) :: any
local C, F = Theme.colors, Theme.fonts

local TalkBox = {}
local open: any = nil

function TalkBox.isOpen(): boolean
	return open ~= nil
end
function TalkBox.close()
	local w = open
	open = nil
	if w then
		w.close()
	end
end

local function window(gui: Instance, title: any): any
	TalkBox.close()
	local w
	w = Kit.window({ parent = gui, name = "TalkBox", title = Format.escape(tostring(title or "")), size = Vector2.new(460, 460), fit = true, zIndex = 90, onClose = function()
		if open == w then
			open = nil
		end
	end })
	open = w
	return w
end

function TalkBox.tell(gui: Instance, title: string, text: string)
	local w = window(gui, title)
	local z = w.body.ZIndex + 1
	local words = Kit.text({ Name = "Words", Text = Format.escape(text), FontFace = F.serif, TextSize = 17, LineHeight = 1.15, TextColor3 = C.text, LayoutOrder = 1, ZIndex = z, Parent = w.body })
	Kit.padding(0, 0, 6, 0).Parent = words
	Kit.button({ name = "Answer1", text = "Go on", plain = true, textSize = 14, style = "primary", size = UDim2.new(1, 0, 0, 48), order = 2, zIndex = z, parent = w.body, onClick = TalkBox.close })
end

-- their face, with its ring; nil when there's nobody to draw (then the words have the whole width)
local FACE = Vector2.new(84, 98)
local function faceOf(parent: Instance, who: any, z: number): Frame?
	local ap = type(who) == "table" and (if type(who.look) == "table" then { r6 = who.look, age = who.age or 30 } else who.appearance) or nil
	if type(ap) ~= "table" then
		return nil
	end
	local holder = Kit.new("Frame", { Name = "Face", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.fromOffset(FACE.X, FACE.Y), ClipsDescendants = true, ZIndex = z, Parent = parent }, { Kit.corner(8), Kit.stroke(C.strokeHi, 1, 0.55) })
	local ok = pcall(function()
		local view = AvatarView.new(nil, { size = UDim2.fromScale(1, 1), framing = "portrait", zIndex = z, background = C.panelLo })
		view.frame.Parent = holder
		view:set(ap)
	end)
	if not ok then
		holder:Destroy()
		return nil
	end
	return holder
end

function TalkBox.show(gui: Instance, call: any, toast: any, d: any)
	-- (shut: that talk is over, whoever ended it. Asked again while it is still up: it stays as it is)
	local same = open ~= nil and d.key ~= nil and open.talk == d.key
	if d.shut then
		if same then
			TalkBox.close()
		end
		return
	elseif same and d.again then
		return
	end
	local w = window(gui, d.name)
	w.talk = d.key
	local list = w.body
	local z = list.ZIndex + 1
	local function say(text: string, order: number)
		local row = Kit.new("Frame", { Name = "Says", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = z, Parent = list })
		local x = if faceOf(row, d.face, z) then FACE.X + 14 else 0
		local words = Kit.text({ Name = "Words", Text = Format.escape(text), FontFace = F.serif, TextSize = 17, LineHeight = 1.15, TextColor3 = C.text, Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x, 0, 0), ZIndex = z, Parent = row })
		Kit.padding(0, 0, 6, 0).Parent = words
	end
	-- (an answer grows with its words: on a phone one with a hint is three lines)
	local function button(text: string, order: number, style: string, fn: any)
		Kit.button({ name = "Answer" .. order, text = text, plain = true, textSize = 14, style = style, size = UDim2.new(1, 0, 0, 48), autoSize = Enum.AutomaticSize.Y, padding = 8, order = order, zIndex = z, parent = list, onClick = fn })
	end
	local busy = false
	local function answer(c: any)
		if busy or open ~= w then
			return
		end
		busy = true
		-- (a film comes of this one: the way is clear before it starts)
		if c.shut then
			TalkBox.close()
		end
		local r = call("lifeTalk", { key = d.key, n = c.i })
		busy = false
		if open ~= w then
			if c.shut and type(r) == "table" and not r.ok and r.error then
				toast(r.error, C.crimsonHi)
			end
			return
		end
		if type(r) ~= "table" or not r.ok then
			TalkBox.close()
			toast((r and r.error) or "They've gone.", C.crimsonHi)
			return
		end
		if r.went or type(r.text) ~= "string" then
			TalkBox.close()
			return
		end
		w.clear()
		say(r.text, 1)
		button("Go on", 2, "primary", TalkBox.close)
	end
	say(tostring(d.text or ""), 1)
	for n, c in d.choices or {} do
		local label = Format.escape(tostring(c.label))
		if c.hint then
			label ..= "\n" .. Format.color(Format.escape(tostring(c.hint)), if c.go then C.onAccent else C.sub)
		end
		button(label, 1 + n, if c.go then "primary" else "secondary", function()
			answer(c)
		end)
	end
	button("Later", 90, "ghost", TalkBox.close)
end

return TalkBox
