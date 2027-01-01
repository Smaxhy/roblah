--[[
	WHOM THE SYSTEM CHOSE (BitLeveling, client; server/HunterLive/Authority and AuthorityArts decide everything). The one
	key of the Authority, its slot on the fight screen and what the server tells an heir. For nobody else a thing of this is there.

		Heir.wire({ call, toast, hud = fn })     once (client/HunterLive)
		Heir.on(d)            { ev = "view" | "opened" | "grown" | "read" | "lent" | "back", ... }
		Heir.key(down, aim)   the key (Hunter/Controls "heir"), LT + R3, or the thumb's button: a tap uses the ability the
		                      key means, held it goes on to the next one in your hands. aim: fn -> { x, y, z }?
		Heir.set(view)        a newer view from a window (UI/AuthorityPage)
		Heir.hands() -> { n }   which of the five are in this life's hands now
		Heir.state            { view, lent, cools = { [n] = { till, of } }, holdTill }

	What THE SYSTEM itself says to an heir comes in its own hand (client/Beneath/Panel), in the heir's colors.
]]
local RunService = game:GetService("RunService")
local Hunter = (game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim"):WaitForChild("Hunter")
local Data = require(Hunter:WaitForChild("Authority")) :: any

local Heir: any = { HOLD = 0.34, EVERY = 0.6, ROW = 2.2 } -- seconds: a press this long is a hold; then the next one; the row stays
local state: any = { view = nil, lent = nil, cools = {}, holdTill = 0 }
Heir.state = state
local env: any = {}
local ROMAN = { "I", "II", "III" }

local mods: { [string]: any } = {}
local function mod(name: string): any
	local m = mods[name]
	if m == nil then
		local ok, got = pcall(function()
			local from: any = script.Parent
			for _, w in string.split(name, "/") do
				from = from:FindFirstChild(w)
			end
			return require(from) :: any
		end)
		m = if ok then got else false
		mods[name] = m
	end
	return m or nil
end
local function hudOf(): any
	return if env.hud then env.hud() else nil
end

function Heir.hands(): { number }
	local v = state.view
	local out = {}
	if v and v.awake then
		for n = 1, math.min(v.step, v.back) do
			table.insert(out, n)
		end
	end
	return out
end
-- the one the key means: in a trial the one it lends
local function current(): number?
	if state.lent then
		return state.lent
	end
	local hands = Heir.hands()
	local pick = state.view and state.view.pick
	return if pick and table.find(hands, pick) then pick else hands[#hands]
end
Heir.current = current

-- ── THE SYSTEM's own hand ── (not over a film, and not over the page a Gate ends with: it waits for those)
local function hex(t: any): string
	return string.format("%02x%02x%02x", t[1], t[2], t[3])
end
function Heir.write(title: string, hint: string?)
	task.spawn(function()
		local patience = os.clock() + 90
		while os.clock() < patience do
			local hud, cine = hudOf(), mod("Cinematics")
			local busy = (hud and hud.s and hud.s.summary ~= nil) or (cine and cine.blocking and cine.blocking())
			if not busy then
				break
			end
			task.wait(0.3)
		end
		local Panel = mod("Beneath/Panel")
		if Panel then
			local H = Data.HAND
			Panel.say(title, { hint = hint, look = { text = Color3.fromRGB(H.text[1], H.text[2], H.text[3]), wrong = hex(H.wrong), line = Color3.fromRGB(H.line[1], H.line[2], H.line[3]) } })
		end
	end)
end

-- ── the slot ──
local slot: any, slotIn: any = nil, nil
local rowTill = 0
local ticking: any = nil
local pressed: any = nil
local nextPaint = 0
local function gone()
	if slot then
		slot:destroy()
		slot, slotIn = nil, nil
	end
end
local function place(hud: any): any
	local home = hud.bar
	if slot and slot.button.Parent and slotIn == home then
		return slot
	end
	gone()
	local S = mod("UI/HeirSlot")
	if not S then
		return nil
	end
	local o: any = { touch = hud.touch == true, press = function(down: boolean)
		hud:act("heir", { on = down })
	end, pick = function(n: number)
		Heir.pick(n)
	end }
	if hud.touch then
		local spec = mod("UI/CombatHud").TOUCH.heir
		local pos, size = hud.spot(spec)
		o.position, o.size, o.anchor = pos, math.max(44, size), Vector2.new(0.5, 0.5)
		local short = hud.screen.Y < 520
		o.row = if short then "left" else "up"
		-- (held upright: the row begins at the left edge, or its end lay over LOCK)
		o.from = if short then nil else 8 - (hud.screen.X + pos.X.Offset)
	else
		o.position, o.anchor, o.size = UDim2.new(0, -12, 1, -54), Vector2.new(1, 0), 48
		-- (beside it, where nothing is; a narrow window: over the line of keys)
		o.row, o.over = if hud.w >= 1060 then "left" else "up", 46
	end
	slot, slotIn = S.new(home, o), home
	return slot
end
function Heir.paint()
	local hud = hudOf()
	local n = current()
	if not n or not hud or not hud.bar or not hud.bar.Parent then
		gone()
		return
	end
	local s = place(hud)
	if not s then
		return
	end
	local now = os.clock()
	local c = state.cools[n]
	local Binds = mod("Binds")
	local word = nil
	if n == 2 and state.holdTill > now then
		word = "THROW"
	end
	s:paint({ n = n, left = if c then math.max(0, c.till - now) else 0, of = c and c.of, word = word, key = if hud.touch then nil elseif hud.input == "pad" then "LT R3" else (Binds and Binds.label("heir") or "4") })
	s:row(if now < rowTill and not state.lent then Heir.hands() else nil, n)
end

-- ── the key ──
function Heir.pick(n: number)
	if not table.find(Heir.hands(), n) then
		return
	end
	state.view.pick = n
	rowTill = os.clock() + Heir.ROW
	Heir.paint()
	-- (told once the choosing is over: the key goes past some on its way)
	state.told = (state.told or 0) + 1
	local mine = state.told
	task.delay(0.5, function()
		if mine == state.told and env.call then
			env.call("hwHeir", { op = "pick", n = n })
		end
	end)
end
local function nextOne()
	local hands = Heir.hands()
	local i = table.find(hands, current() or 0) or 0
	Heir.pick(hands[i % #hands + 1])
	local Sfx = mod("WorldSfx")
	if Sfx then
		pcall(Sfx.play, "bell.chime", nil, { volume = 0.25, pitch = 1.7 })
	end
end
local function cooled(res: any)
	if type(res.cools) == "table" then
		local now = os.clock()
		for n = 1, Data.STEPS do
			local left = tonumber(res.cools[tostring(n)])
			local had = state.cools[n]
			state.cools[n] = if left and left > 0 then { till = now + left, of = if had and had.till > now then math.max(had.of, left) else left } else nil
		end
	end
end
function Heir.use(aim: (() -> any)?)
	local n = current()
	if not n or state.asking or not env.call then
		return
	end
	local now = os.clock()
	local throws = n == 2 and state.holdTill > now
	local c = state.cools[n]
	local hud = hudOf()
	if c and c.till > now and not throws then
		if hud and hud.setNote then
			hud:setNote(string.format("%s: %d s", Data.ABILITIES[n].name, math.ceil(c.till - now)), 1.2)
		end
		return
	end
	state.asking = true
	local ok, at = pcall(function()
		return aim and aim()
	end)
	-- (your hand goes up with the press; what it does comes with the server's word)
	local me = (game:GetService("Players") :: any).LocalPlayer
	local anim = mod("PlayerAnim")
	if anim and me and me.Character and n ~= 4 then
		pcall(anim.cast, me.Character, if n == 5 then "R" else "Q")
	end
	local good, res = pcall(env.call, "hwHeir", { op = "use", n = if state.lent then nil else n, aim = if ok then at else nil })
	state.asking = false
	if not good or type(res) ~= "table" then
		return
	end
	cooled(res)
	state.holdTill = if res.ok and res.hold then os.clock() + res.hold elseif res.thrown or (throws and not res.ok) then 0 else state.holdTill
	if res.ok then
		if state.view and not state.lent and not res.thrown then
			local a = state.view.abilities[n]
			if a then
				a.use += 1
			end
		end
	elseif type(res.error) == "string" and hud and hud.setNote then
		hud:setNote(res.error, 2.2)
	end
	Heir.paint()
end
function Heir.key(down: boolean, aim: (() -> any)?)
	if not down then
		local p = pressed
		pressed = nil
		if p and not p.spent then
			Heir.use(aim)
		end
		return
	end
	if not current() or pressed then
		return
	end
	-- (one in your hands, or one in the air already: nothing to hold for, so it goes with the press itself)
	if state.lent or #Heir.hands() < 2 or state.holdTill > os.clock() then
		pressed = { spent = true }
		Heir.use(aim)
		return
	end
	local p = { spent = false }
	pressed = p
	task.delay(Heir.HOLD, function()
		while pressed == p do
			p.spent = true
			nextOne()
			task.wait(Heir.EVERY)
		end
	end)
end

-- ── what the server says ──
local function watch()
	local on = current() ~= nil
	if on and not ticking then
		ticking = RunService.Heartbeat:Connect(function()
			local now = os.clock()
			if now >= nextPaint then
				nextPaint = now + 0.1
				Heir.paint()
			end
		end)
	elseif not on then
		if ticking then
			ticking:Disconnect()
			ticking = nil
		end
		gone()
	end
end
function Heir.set(view: any)
	state.view = if type(view) == "table" then view else nil
	watch()
	nextPaint = 0
end
function Heir.on(d: any)
	if type(d) ~= "table" then
		return
	end
	if d.view then
		Heir.set(d.view)
	end
	if type(d.cools) == "table" then
		cooled(d)
	end
	local a = Data.ABILITIES[d.n or 0]
	if d.ev == "read" then
		local Fx = mod("HeirFx")
		if Fx then
			Fx.read(d.foes or {}, d.again == true)
		end
	elseif d.ev == "lent" then
		state.lent = if a then d.n else nil
		state.cools, state.holdTill = {}, 0
		watch()
	elseif d.ev == "opened" and a then
		Heir.write(string.upper(a.name), a.say)
		if d.n == 2 then
			task.delay(6, function()
				local hud = hudOf()
				if hud and hud.setNote then
					hud:setNote(if hud.touch then "Hold its button for the next one." else "Tap to use it. Hold for the next one.", 6)
				end
			end)
		end
	elseif d.ev == "grown" and a then
		Heir.write(string.upper(a.name) .. " " .. (ROMAN[d.form or 2] or ""), a.grows[d.form or 2])
	elseif d.ev == "gone" then
		state.view, state.lent = nil, nil
		watch()
	end
end
function Heir.wire(o: any)
	env = o
end

return Heir
