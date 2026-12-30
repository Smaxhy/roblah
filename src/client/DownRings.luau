--!nocheck
--[[
	THE RING OVER WHOEVER IS DOWN (BitLeveling, client): how many seconds are left to help them up, seen by everybody
	near. It empties round as the time runs out and turns from green over gold to red; while somebody holds the
	button (or an NPC Hunter kneels there) a second ring fills inside it, with their name under it.

	The server puts a part named HelpUp where they lie (server/HunterLive/Downed offer) and writes on it:
		Who, Downed (a player's UserId, or nothing: an NPC), Until and Total (the server's clock, seconds)
		Helper, HelperId, HelpAt, HelpFor     who is at it now, since when, how long it takes

		DownRings.start()                     once
		DownRings.step(dt)                    every frame
		DownRings.shows(userId) -> bool       its ring is on the screen (client/FriendMarks puts its own mark away)
		DownRings.left(who) -> seconds?       a UserId or a name: for the party list
		DownRings.broken()                    a blow broke your hold off: the button lets go
		DownRings.needed() -> bool            somebody near can be helped
]]
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local Tags = game:GetService("CollectionService")
local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme")) :: any

local DownRings = {}
DownRings.FAR = 120 -- studs
DownRings.FOLK = 55 -- one of the street's own people: a whole street of rings says nothing
local BIG = 22 -- (the seconds)
local OUT, IN = 30, 22 -- (how many strokes each ring has)
local T = Theme.tint
local V2 = Vector2.new
local rings: { [any]: any } = {}
DownRings.rings = rings

local function clock(): number
	return Workspace:GetServerTimeNow()
end
-- green while there is time, gold, then red
function DownRings.color(share: number): Color3
	if share > 0.5 then
		return T.gold:Lerp(T.green, math.clamp((share - 0.5) / 0.25, 0, 1))
	end
	return T.blood:Lerp(T.gold, math.clamp((share - 0.18) / 0.27, 0, 1))
end

local function make(class: string, props: any, parent: any): any
	local x = Instance.new(class)
	for k, v in props do
		x[k] = v
	end
	x.Parent = parent
	return x
end
local function circle(parent: any, n: number, radius: number, long: number, thick: number, z: number): { any }
	local out = {}
	for i = 1, n do
		local a = (i - 0.5) / n * math.pi * 2
		local f = make("Frame", {
			Name = "S" .. i, AnchorPoint = V2(0.5, 0.5), Position = UDim2.new(0.5, math.sin(a) * radius, 0.5, -math.cos(a) * radius),
			Size = UDim2.fromOffset(thick, long), Rotation = math.deg(a), BorderSizePixel = 0, ZIndex = z,
		}, parent)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
		out[i] = f
	end
	return out
end
local function words(parent: any, name: string, y: number, size: number, font: any, tall: number): any
	return make("TextLabel", {
		Name = name, AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.new(1, 0, 0, tall), BackgroundTransparency = 1,
		FontFace = font, TextSize = size, TextColor3 = T.text, TextStrokeTransparency = 0.35, TextStrokeColor3 = T.shade, Text = "", TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6,
	}, parent)
end

function DownRings.add(part: any): any
	if rings[part] or not part:IsA("BasePart") then
		return rings[part]
	end
	local gui = make("BillboardGui", {
		Name = "DownRing", Adornee = part, Size = UDim2.fromOffset(170, 108), StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0), AlwaysOnTop = true,
		LightInfluence = 0, MaxDistance = if part:GetAttribute("Folk") then DownRings.FOLK else DownRings.FAR, ResetOnSpawn = false,
	}, nil)
	local dial = make("Frame", { Name = "Dial", AnchorPoint = V2(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(66, 66), BackgroundTransparency = 1 }, gui)
	local ground = make("Frame", { Name = "Ground", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = T.panelLo, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 1 }, dial)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, ground)
	local r: any = {
		part = part, gui = gui, dial = dial, out = circle(dial, OUT, 29, 7, 3.4, 3), inn = circle(dial, IN, 21.5, 4, 3, 4), lit = -1, fill = -1,
		num = words(dial, "Seconds", 19, BIG, Theme.fonts.title, 28), who = words(gui, "Who", 68, 14, Theme.fonts.uiBold, 17), at = words(gui, "At", 86, 13, Theme.fonts.uiMedium, 16),
	}
	for _, f in r.inn do
		f.BackgroundColor3, f.Visible = T.green, false
	end
	r.num.TextStrokeTransparency = 0.7
	r.at.TextColor3 = T.green
	rings[part] = r
	local me = Players.LocalPlayer
	-- (you can't help yourself up: your own button isn't there)
	r.mine = me ~= nil and part:GetAttribute("Downed") == me.UserId
	if r.mine then
		local pp = part:FindFirstChildOfClass("ProximityPrompt")
		if pp then
			pp.Enabled = false
		end
		gui.Enabled = false -- (nor a clock over yourself: the plate says it all, and this lay behind the top of your screen)
	end
	gui.Parent = me and me:FindFirstChildOfClass("PlayerGui") or part
	return r
end
local function drop(part: any)
	local r = rings[part]
	if r then
		rings[part] = nil
		pcall(function()
			r.gui:Destroy()
		end)
	end
end

local function leftOf(part: any): number
	return math.max(0, (tonumber(part:GetAttribute("Until")) or 0) - clock())
end
local function paint(r: any)
	local p = r.part
	local left, total = leftOf(p), math.max(1, tonumber(p:GetAttribute("Total")) or 30)
	local share = math.clamp(left / total, 0, 1)
	local c = DownRings.color(share)
	local lit = math.ceil(share * OUT - 0.001)
	local tone = math.floor(share * 40)
	if lit ~= r.lit or tone ~= r.tone then
		r.lit, r.tone = lit, tone
		for i, f in r.out do
			-- (it empties the way a clock goes)
			local on = i > OUT - lit
			f.BackgroundColor3 = if on then c else T.faint
			f.BackgroundTransparency = if on then 0 else 0.72
		end
		r.num.TextColor3 = c:Lerp(T.white, 0.35)
	end
	local n = tostring(math.ceil(left))
	if n ~= r.said then
		r.said = n
		r.num.Text = n
	end
	-- (the last seconds beat)
	local beat = if left < 8 and left > 0 then 1 + 0.09 * math.max(0, 1 - (1 - left % 1) * 3) else 1
	if beat ~= r.beat then
		r.beat = beat
		r.dial.Size = UDim2.fromOffset(66 * beat, 66 * beat)
		r.num.TextSize = BIG * beat
	end
	local name = tostring(p:GetAttribute("Who") or "")
	local me = Players.LocalPlayer
	local helper = p:GetAttribute("Helper")
	local at, takes = tonumber(p:GetAttribute("HelpAt")), tonumber(p:GetAttribute("HelpFor"))
	local fill = if helper and at and takes then math.clamp((clock() - at) / math.max(0.1, takes), 0, 1) else 0
	local on = math.ceil(fill * IN - 0.001)
	if on ~= r.fill or (helper ~= nil) ~= r.helped then
		r.fill, r.helped = on, helper ~= nil
		for i, f in r.inn do
			f.Visible = helper ~= nil
			f.BackgroundTransparency = if i <= on then 0 else 0.75
		end
	end
	local who = if r.mine then "You" else name
	local by = if not helper then "" elseif me and p:GetAttribute("HelperId") == me.UserId then "Hold on..." else tostring(helper) .. " is helping"
	if who ~= r.whoText or by ~= r.byText then
		r.whoText, r.byText = who, by
		r.who.Text, r.at.Text = who, by
	end
end

local owed = 0
function DownRings.step(dt: number)
	owed += dt
	local slow = owed >= 0.1
	if slow then
		owed = 0
	end
	for part, r in rings do
		if not part.Parent then
			drop(part)
		elseif slow or r.helped or r.beat ~= 1 then
			paint(r)
		end
	end
end

local function mineAt(): Vector3?
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	return root and root.CFrame.Position
end
function DownRings.shows(userId: number): boolean
	local here = mineAt()
	for part in rings do
		if part:GetAttribute("Downed") == userId then
			return here ~= nil and (part.CFrame.Position - here).Magnitude < DownRings.FAR * 0.8
		end
	end
	return false
end
function DownRings.left(who: any): number?
	for part in rings do
		if who ~= nil and (part:GetAttribute("Downed") == who or (type(who) == "string" and part:GetAttribute("Downed") == nil and part:GetAttribute("Who") == who)) then
			return math.ceil(leftOf(part))
		end
	end
	return nil
end
function DownRings.needed(): boolean
	local here = mineAt()
	for part, r in rings do
		if not r.mine and here and (part.CFrame.Position - here).Magnitude < 40 then
			return true
		end
	end
	return false
end
function DownRings.broken()
	for part, r in rings do
		local pp = not r.mine and part:FindFirstChildOfClass("ProximityPrompt")
		if pp and pp.Enabled then
			pp.Enabled = false
			task.delay(0.35, function()
				if part.Parent then
					pp.Enabled = true
				end
			end)
		end
	end
end

local started = false
function DownRings.start()
	if started then
		return
	end
	started = true
	Tags:GetInstanceAddedSignal("DownMark"):Connect(function(p: any)
		-- (its words come with it; the button a moment later on a slow line)
		if p:IsDescendantOf(Workspace) then
			DownRings.add(p)
		end
	end)
	Tags:GetInstanceRemovedSignal("DownMark"):Connect(drop)
	for _, p in Tags:GetTagged("DownMark") do
		if p:IsDescendantOf(Workspace) then
			DownRings.add(p)
		end
	end
end

return DownRings
