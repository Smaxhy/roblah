--[[
	THE GUILD OVER A HUNTER'S HEAD (BitLeveling, client): the logo and the name of their guild,
	small. A player's sits above the name Roblox writes, from the player's attributes (GuildName,
	GuildLogo: server/HunterLive/Residences sets them, the name already through Roblox's filter).
	A guild's own people (server/HunterLive/GuildFolk) have their name as well: the body carries the
	tag "GuildFolk" and GuildPerson, GuildLine ("Skyforge · B") and GuildLogo.

	WHO IS WITH YOU, at a glance: BLUE is on your side in a guild war, or of the guild you are in; RED is
	against you; everybody else is white. (War and WarSide on the body and on the players at it:
	server/HunterLive/GuildWars; HouseGuild on you: GateAccess.)
	NO NAME OVER ANOTHER: of two that would touch, the nearer stays where it is, the one behind goes up
	over it, and is left out while even that isn't enough (GuildTags.layout).

		GuildTags.start()
		GuildTags.dress(player) -> BillboardGui?      (tests)
		GuildTags.person(model) -> BillboardGui?      (tests)
		GuildTags.layout(list) -> { { up, show } }    (tests)
		GuildTags.colorOf(body or player) -> Color3?  (tests)
]]

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local GuildLogo = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("GuildLogo")) :: any
local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme")) :: any

local GuildTags = {}
local NAME = "GuildTag"
local FOLK = "GuildFolk"

-- every tag that is up: { [its gui] = { head, whose (a body or a player), label, up, base, now, goal, w } }
local tags: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local HIGH = 44 -- pixels one can go up to clear another

local function low(): boolean
	return Players.LocalPlayer ~= nil and Players.LocalPlayer:GetAttribute("Graphics") == "low"
end

function GuildTags.colorOf(whose: any): Color3?
	local me = Players.LocalPlayer
	local war = whose:GetAttribute("War")
	if war ~= nil then
		if not me or me:GetAttribute("War") ~= war then
			return nil -- (somebody else's war)
		end
		return if me:GetAttribute("WarSide") == whose:GetAttribute("WarSide") then Theme.tint.blue else Theme.tint.red
	elseif whose:GetAttribute("Hostile") then
		return Theme.tint.red
	end
	local own = me and me:GetAttribute("HouseGuild")
	return if own ~= nil and whose:GetAttribute("Guild") == own then Theme.tint.blue else nil
end

-- where they go: `list` = { { x, y (its foot, in pixels), w, h, d (how far away), shown? } }, any order
function GuildTags.layout(list: { any }): { any }
	local order = {}
	for i in list do
		order[i] = i
	end
	table.sort(order, function(a, b)
		if list[a].d ~= list[b].d then
			return list[a].d < list[b].d
		end
		return a < b
	end)
	local out, kept = {}, {}
	for _, i in order do
		local t = list[i]
		local up, show = 0, true
		-- (the ones in front of it, from the lowest up: over each it touches)
		for _ = 1, #kept do
			local hit = nil
			for _, k in kept do
				if math.abs(t.x - k.x) < (t.w + k.w) / 2 and t.y - up > k.y - k.h and t.y - up - t.h < k.y then
					hit = k
					break
				end
			end
			if not hit then
				break
			end
			up = t.y - (hit.y - hit.h)
		end
		-- (one that was left out needs a little more room to come back: no flicker at the edge)
		show = up <= (if t.shown == false then HIGH - 8 else HIGH)
		out[i] = { up = if show then up else 0, show = show }
		if show then
			table.insert(kept, { x = t.x, y = t.y - up, w = t.w, h = t.h })
		end
	end
	return out
end

local function widthOf(t: any): number
	local w = 0
	pcall(function()
		w = math.max(if t.person then t.person.TextBounds.X else 0, t.words.TextBounds.X + 25)
	end)
	return math.clamp(w, 40, 180)
end
-- ten times a second: their colours, and where they'd have to be; every frame: on their way there
local function arrange()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local list, who = {}, {}
	for gui, t in tags do
		if not gui.Parent or not t.head.Parent then
			tags[gui] = nil
			continue
		end
		local color = GuildTags.colorOf(t.whose) or Theme.colors.text
		if t.label.TextColor3 ~= color then
			t.label.TextColor3 = color
		end
		local at = t.head.Position + Vector3.new(0, t.up, 0)
		local d = (at - cam.CFrame.Position).Magnitude
		if d < gui.MaxDistance + 4 then
			local p, on = cam:WorldToViewportPoint(at)
			if on then
				table.insert(list, { x = p.X, y = p.Y, w = widthOf(t), h = gui.Size.Y.Offset, d = d, shown = gui.Enabled })
				table.insert(who, { gui = gui, t = t })
			end
		end
	end
	for i, r in GuildTags.layout(list) do
		who[i].t.goal = r.up
		if who[i].gui.Enabled ~= r.show then
			who[i].gui.Enabled = r.show
			who[i].t.now = r.up
		end
	end
end
local function glide(dt: number)
	for gui, t in tags do
		if t.now ~= t.goal then
			t.now += (t.goal - t.now) * math.min(1, dt * 12)
			if math.abs(t.goal - t.now) < 0.5 then
				t.now = t.goal
			end
			gui.SizeOffset = Vector2.new(0, 0.5 + t.now / gui.Size.Y.Offset)
		end
	end
end

-- the sign itself: a name if there is one, and under it the logo and the guild's words, side by side
local function sign(whose: any, head: Instance, logo: any, words: string, name: string?, far: number, up: number): BillboardGui
	local old = head:FindFirstChild(NAME)
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = NAME
	gui.Size = UDim2.fromOffset(180, if name then 40 else 22)
	gui.StudsOffset = Vector3.new(0, up, 0)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.MaxDistance = far
	gui.LightInfluence = 0
	local function text(what: string, value: string, size: number, color: Color3, parent: Instance): TextLabel
		local t = Instance.new("TextLabel")
		t.Name = what
		t.BackgroundTransparency = 1
		t.Text = value
		t.FontFace = Theme.fonts.uiBold
		t.TextSize = size
		t.TextColor3 = color
		t.TextStrokeTransparency = 0.45
		t.Parent = parent
		return t
	end
	local color = GuildTags.colorOf(whose) or Theme.colors.text
	local person = if name then text("Person", name, 14, color, gui) else nil
	if person then
		person.Size = UDim2.new(1, 0, 0, 18)
	end
	-- (the two side by side in the middle: the words as wide as they are)
	local line = Instance.new("Frame")
	line.BackgroundTransparency = 1
	line.Position = UDim2.fromOffset(0, if name then 18 else 0)
	line.Size = UDim2.new(1, 0, 0, 22)
	line.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 5)
	list.Parent = line
	if logo ~= nil then
		GuildLogo.draw(line, logo, { size = if name then 20 else 22, order = 1 })
	end
	local w = text("Name", words, 13, if person then Theme.colors.text else color, line)
	w.AutomaticSize = Enum.AutomaticSize.X
	w.Size = UDim2.fromOffset(0, 22)
	w.LayoutOrder = 2
	gui.Parent = head
	tags[gui] = { head = head, whose = whose, label = person or w, person = person, words = w, up = up, now = 0, goal = 0 }
	return gui
end

function GuildTags.dress(player: Player): BillboardGui?
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head then
		return nil
	end
	local name, logo = player:GetAttribute("GuildName"), player:GetAttribute("GuildLogo")
	if type(name) ~= "string" or name == "" then
		local old = head:FindFirstChild(NAME)
		if old then
			old:Destroy()
		end
		return nil
	end
	return sign(player, head, logo, name, nil, if low() then 30 else 50, 2.7)
end

function GuildTags.person(model: Instance): BillboardGui?
	local head = model:FindFirstChild("Head")
	local line = model:GetAttribute("GuildLine")
	if not head or type(line) ~= "string" then
		return nil
	end
	local name = model:GetAttribute("GuildPerson")
	return sign(model, head, model:GetAttribute("GuildLogo"), line, if type(name) == "string" then name else nil, if low() then 40 else 70, 2.5)
end

local started = false
function GuildTags.start()
	if started then
		return
	end
	started = true
	local me = Players.LocalPlayer
	local since = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt: number)
		since += dt
		if since >= 0.1 then
			since = 0
			arrange()
		end
		glide(dt)
	end)
	local function meet(model: Instance)
		-- (a head can come a moment after its body)
		if model:WaitForChild("Head", 10) then
			GuildTags.person(model)
		end
	end
	CollectionService:GetInstanceAddedSignal(FOLK):Connect(function(model)
		task.spawn(meet, model)
	end)
	for _, model in CollectionService:GetTagged(FOLK) do
		task.spawn(meet, model)
	end
	local function watch(player: Player)
		if player == me then
			return
		end
		local function again()
			task.defer(GuildTags.dress, player)
		end
		for _, key in { "GuildName", "GuildLogo" } do
			player:GetAttributeChangedSignal(key):Connect(again)
		end
		player.CharacterAdded:Connect(function(character)
			-- (a head can come a moment after its body)
			character:WaitForChild("Head", 10)
			GuildTags.dress(player)
		end)
		again()
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
end

return GuildTags
