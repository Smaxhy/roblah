--[[
	A WEAPON THAT CHANGES WHILE YOU FIGHT (BitLeveling, client only; Hunter/WeaponsGate TRAITS `shift`). The
	server says how far on the character (server/HunterLive/GateGear) and everybody's screen moves the weapon's
	own parts by their joints ("<Name>Float", Hunter/WeaponKit's pivots); nothing is built and nothing is sent.

		GearOpen  0 or 1      a pair of shears stands open, or snaps shut; jaws, wings, a drawbridge (how far:
		                      Hunter/WeaponsGate OPEN)
		GearGrow  0 to 6      a book's pages: one more mark sticks out of it for each
		none of them there    (a menu, a rack) the weapon is as it was drawn

		WeaponShift.start()          every player's character
		WeaponShift.step(ch, dt)     one of them (tests, a picture)
]]
local WeaponShift = {}
local Gate = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("WeaponsGate")) :: any

WeaponShift.RATE = 30
WeaponShift.OPEN = 20 -- (degrees each blade)
local rad = math.rad

-- the joints of what they hold: read again when the weapon is another one
local held: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local function jointsOf(ch: any): any
	local id = tostring(ch:GetAttribute("WeaponBase"))
	local h = held[ch]
	if h and h.id == id and h.first and h.first.Parent then
		return h
	end
	h = { id = id, open = {}, grow = {}, first = nil, at = h and h.at or 0, shown = -1 }
	held[ch] = h
	for _, d in ch:GetDescendants() do
		if d:IsA("Motor6D") then
			local n = string.match(d.Name, "^Grow(%d)Float$")
			if d.Name == "ShiftAFloat" or d.Name == "ShiftBFloat" then
				table.insert(h.open, { j = d, way = if d.Name == "ShiftAFloat" then 1 else -1 })
				h.first = h.first or d
			elseif n and d.Part1 then
				h.grow[tonumber(n) :: number] = h.grow[tonumber(n) :: number] or {}
				table.insert(h.grow[tonumber(n) :: number], { pivot = d.Part1, parts = {} })
				h.first = h.first or d
			end
		end
	end
	if next(h.grow) then
		-- (what is fixed to each pivot)
		for _, d in ch:GetDescendants() do
			if d:IsA("WeldConstraint") or d:IsA("Weld") then
				for _, list in h.grow do
					for _, g in list do
						if d.Part0 == g.pivot and d.Part1 then
							table.insert(g.parts, d.Part1)
						elseif d.Part1 == g.pivot and d.Part0 then
							table.insert(g.parts, d.Part0)
						end
					end
				end
			end
		end
	end
	return h
end

function WeaponShift.step(ch: any, dt: number)
	local open, grow = ch:GetAttribute("GearOpen"), ch:GetAttribute("GearGrow")
	if open == nil and grow == nil and not held[ch] then
		return
	end
	local h = jointsOf(ch)
	if #h.open > 0 then
		local want = if open == 1 then 1 else 0
		if math.abs(h.at - want) > 0.004 then
			-- (they open as they are drawn, and shut in a blink)
			h.at += (want - h.at) * math.clamp(dt * (if want == 1 then 12 else 34), 0, 1)
			if math.abs(h.at - want) <= 0.004 then
				h.at = want
			end
			for _, o in h.open do
				o.j.C1 = CFrame.Angles(rad((Gate.OPEN[h.id] or WeaponShift.OPEN) * o.way * h.at), 0, 0):Inverse()
			end
		elseif want == 1 and Gate.BEAT[h.id] then
			-- (wings: they beat for as long as they are open)
			local a = Gate.OPEN[h.id] + Gate.BEAT[h.id] * math.sin(os.clock() * 26)
			for _, o in h.open do
				o.j.C1 = CFrame.Angles(rad(a * o.way), 0, 0):Inverse()
			end
		end
	end
	local n = if type(grow) == "number" then grow else 99
	if next(h.grow) and h.shown ~= n then
		h.shown = n
		for i, list in h.grow do
			for _, g in list do
				for _, p in g.parts do
					p.LocalTransparencyModifier = if i <= n then 0 else 1
				end
			end
		end
	end
end

local started = false
function WeaponShift.start()
	if started then
		return
	end
	started = true
	local Players = game:GetService("Players")
	local last = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt: number)
		last += dt
		if last < 1 / WeaponShift.RATE then
			return
		end
		for _, p in Players:GetPlayers() do
			local ch = p.Character
			if ch then
				local ok, err = pcall(WeaponShift.step, ch, last)
				if not ok and not WeaponShift.said then
					WeaponShift.said = true
					warn("[WeaponShift] " .. tostring(err))
				end
			end
		end
		last = 0
	end)
end

return WeaponShift
