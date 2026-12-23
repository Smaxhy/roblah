--[[
	FIXED SLOTS FOR THE WALKING HUD'S SMALL PIECES (BitLeveling, client).

	The play-test: "overall gui spam", an UPGRADE pill sitting on the target's bar. Each small
	piece of the walking HUD was made by its own module and each put itself at the top middle of
	the screen (the crystal count at y 44, the UPGRADE pill at 62, the guild war's score at 64,
	alerts above them all), so they covered each other and the boss's bar.

	This module owns WHERE they go. Each piece keeps deciding WHETHER it shows; this sets its
	place, one slot each, by the size of the screen:

	  a computer or a tablet (700 px wide and more)
	    top middle, under the band kept for the target's and the boss's bar:
	      one row of pills   UPGRADE, CRYSTALS
	      the guild war's score under it
	      alerts under that
	    left, under the party list:   the job tracker
	    right, under the Gate tracker: the city's event card (one at a time: client/LiveEvents);
	    on a tablet the right side is the touch buttons', so it goes under the job tracker
	  a phone (under 700 px)
	    right, under the Gate tracker: one row of short pills
	    left, under your own bars: the city's event card, the job tracker, the war's score
	    (smaller); on a small phone what would reach the touch buttons is put away
	    alerts under the boss's bar

	INSIDE A GATE only the fight's own HUD shows: the pills, the war's score, the job tracker and
	the city's event card are put away (moved off the screen; each still thinks it is showing),
	and come back when you walk out.

		HudSlots.layout(W, H, o) -> { [name] = { x, y, w, h }, alertsTop = y }
		    o: { inGate, touch, has = { upgrade, crystals, war, job, events }, size = { [name] = { w, h } } }
		    (pure: tests/hud_slots_check lays every screen size out and looks for overlaps)
		HudSlots.reserved(W, H, inGate) -> { [name] = { x, y, w, h } }   the fight HUD's own places
		HudSlots.compact() -> boolean          a phone: the pills use short words
		HudSlots.start() / HudSlots.step()     finds the pieces in the PlayerGui and places them
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local HudSlots = {}

HudSlots.COMPACT_UNDER = 700
HudSlots.GAP = 8
-- where the off-screen pieces wait
local AWAY = UDim2.fromOffset(-4000, -4000)

-- the fight HUD's own places (client/UI/CombatHud), as it draws them: kept clear by every slot
function HudSlots.reserved(W: number, H: number, inGate: boolean?, touch: boolean?): { [string]: any }
	local out: { [string]: any } = {}
	if W >= HudSlots.COMPACT_UNDER then
		out.self = { x = 12, y = 68, w = 240, h = 92 }
		out.party = { x = 12, y = 164, w = 170, h = 136 }
		out.bar = { x = W / 2 - 215, y = 68, w = 430, h = 54 } -- the target's or the boss's bar
		out.tracker = { x = W - 252, y = 68, w = 240, h = 118 }
		out.hits = { x = W - 70, y = H * 0.42, w = 58, h = 60 } -- (a string of blows and a combo's name sit under it, in a fight)
		out.moves = { x = W / 2 - 260, y = H - 132, w = 520, h = 124 }
		if touch then
			-- (a tablet: the touch buttons fan out from the bottom right)
			out.moves = { x = W - 350, y = H - 480, w = 342, h = 472 }
		end
	else
		out.self = { x = 8, y = 66, w = 182, h = 92 }
		-- (in the city the tracker carries its buttons and is taller; the target's bar is then
		-- beside it, not across)
		out.tracker = { x = W - 192, y = 66, w = 184, h = if inGate then 118 else 210 }
		out.bar = { x = 8, y = 184, w = if inGate then W - 16 else W - 208, h = 58 }
		out.hits = { x = W - 62, y = 318, w = 54, h = 52 }
		out.moves = { x = W - 262, y = H - 250, w = 254, h = 242 } -- the touch buttons (the thumb's fan)
		out.movesTop = { x = W - 132, y = H - 330, w = 124, h = 80 } -- (its top: LOCK and the potion)
		if inGate then
			out.party = { x = 8, y = 244, w = 156, h = 90 }
		end
	end
	return out
end

local DEFAULT = {
	upgrade = { w = 150, h = 30 },
	crystals = { w = 132, h = 26 },
	war = { w = 320, h = 58 },
	rally = { w = 380, h = 46 },
	defend = { w = 190, h = 36 },
	job = { w = 210, h = 74 },
	events = { w = 284, h = 150 },
}
local DEFAULT_COMPACT = {
	upgrade = { w = 92, h = 28 },
	crystals = { w = 76, h = 26 },
	war = { w = 180, h = 33 },
	rally = { w = 180, h = 46 },
	defend = { w = 180, h = 36 },
	job = { w = 176, h = 70 },
	events = { w = 176, h = 130 },
}

function HudSlots.layout(W: number, H: number, o: any?): { [string]: any }
	local opts = o or {}
	local has = opts.has or {}
	local size = opts.size or {}
	local inGate = opts.inGate == true
	local compact = W < HudSlots.COMPACT_UNDER
	local defaults = if compact then DEFAULT_COMPACT else DEFAULT
	local function sz(name: string): (number, number)
		local s = size[name] or defaults[name]
		return math.max(1, s.w), math.max(1, s.h)
	end
	local G = HudSlots.GAP
	local out: { [string]: any } = {}
	local R = HudSlots.reserved(W, H, inGate, opts.touch == true)
	local function show(name: string): boolean
		return has[name] == true and not inGate
	end
	if not compact then
		local y = R.bar.y + R.bar.h + G
		-- one row of pills, in the middle
		local pills = {}
		for _, name in { "upgrade", "crystals" } do
			if show(name) then
				table.insert(pills, name)
			end
		end
		if #pills > 0 then
			local total, tall = -G, 0
			for _, name in pills do
				local w, h = sz(name)
				total += w + G
				tall = math.max(tall, h)
			end
			local x = W / 2 - total / 2
			for _, name in pills do
				local w, h = sz(name)
				out[name] = { x = x, y = y + (tall - h) / 2, w = w, h = h }
				x += w + G
			end
			y += tall + G
		end
		-- (a battle that is on now: its one prompt, client/WarDesk or client/CrownFront)
		for _, name in { "war", "rally", "defend" } do
			if show(name) then
				local w, h = sz(name)
				out[name] = { x = W / 2 - w / 2, y = y, w = w, h = h }
				y += h + G
			end
		end
		out.alertsTop = y
		local ly = R.party.y + R.party.h + G
		if show("job") then
			local w, h = sz("job")
			out.job = { x = 12, y = ly, w = w, h = h }
			ly += h + G
		end
		if show("events") then
			local w, h = sz("events")
			if opts.touch then
				-- (a tablet: the right side is the touch buttons', so it goes under the job tracker)
				out.events = { x = 12, y = ly, w = w, h = h }
			else
				-- (left of the hit count, which sits at the right edge)
				out.events = { x = R.hits.x - G - w, y = R.tracker.y + R.tracker.h + 50, w = w, h = h }
			end
		end
	else
		-- (a small phone has no room for everything: what would reach the touch buttons is put away)
		local function fits(r: any): boolean
			return not HudSlots.overlap(r, R.moves) and not HudSlots.overlap(r, R.movesTop) and not HudSlots.overlap(r, R.hits)
		end
		-- one row of short pills, on the right, under the Gate tracker
		local y = math.max(R.bar.y + R.bar.h, R.tracker.y + R.tracker.h) + G
		local ly = R.bar.y + R.bar.h + G
		local pills, total, tall = {}, -G, 0
		for _, name in { "upgrade", "crystals" } do
			if show(name) then
				local w, h = sz(name)
				table.insert(pills, name)
				total += w + G
				tall = math.max(tall, h)
			end
		end
		if #pills > 0 then
			local x = W - 8 - total
			-- (a small phone: no room on the right, so the row leads the left column)
			if fits({ x = x, y = y, w = total, h = tall }) then
				for _, name in pills do
					local w, h = sz(name)
					out[name] = { x = x, y = y, w = w, h = h }
					x += w + G
				end
			else
				for _, name in pills do
					local w, h = sz(name)
					out[name] = { x = 8, y = ly, w = w, h = h }
					ly += h + 6
				end
			end
		end
		out.alertsTop = R.bar.y + R.bar.h + G
		-- the left column: the city's event card, the job tracker, the war's score
		local roomW = W - 8 - 198 -- (clear of the right column)
		for _, name in { "rally", "defend", "events", "job", "war" } do
			if show(name) then
				local w, h = sz(name)
				local r = { x = 8, y = ly, w = math.min(w, roomW), h = h }
				if fits(r) then
					out[name] = r
					ly += h + G
				end
			end
		end
	end
	return out
end

-- two boxes overlap (tests)
function HudSlots.overlap(a: any, b: any): boolean
	return a.x < b.x + b.w - 0.5 and b.x < a.x + a.w - 0.5 and a.y < b.y + b.h - 0.5 and b.y < a.y + a.h - 0.5
end

-- ── the live part: find the pieces, place them ─────────────────────────────────────────
-- (the offline screenshots stand a character in: tools/ui/states)
HudSlots.characterHook = nil :: (() -> any)?
local st = { started = false, pieces = {} :: { [string]: any }, last = nil :: any }

local function viewport(): Vector2
	local ok, v = pcall(function()
		return (Workspace.CurrentCamera :: Camera).ViewportSize
	end)
	return if ok and typeof(v) == "Vector2" and v.X > 50 then v else Vector2.new(1280, 720)
end
function HudSlots.compact(): boolean
	return viewport().X < HudSlots.COMPACT_UNDER
end

-- where each piece lives in the PlayerGui: { the ScreenGui's name (nil: any), the piece's name }
HudSlots.PIECES = {
	upgrade = { "MovementGui", "UpgradePrompt" },
	crystals = { "WorkBoardsGui", "CrystalChip" },
	job = { "WorkBoardsGui", "JobTracker" },
	war = { nil, "GuildWarHud" },
	rally = { "HunterLiveGui", "Rally" },
	defend = { "HunterLiveGui", "DefendCity" },
	events = { "LiveEvents", "Panel" },
}
local function find(pg: Instance, spec: any): GuiObject?
	local guiName, name = spec[1], spec[2]
	if guiName then
		local g = pg:FindFirstChild(guiName)
		local p = g and g:FindFirstChild(name)
		return if p and p:IsA("GuiObject") then p else nil
	end
	for _, g in pg:GetChildren() do
		local p = g:FindFirstChild(name)
		if p and p:IsA("GuiObject") then
			return p
		end
	end
	return nil
end
-- (a ScreenGui that keeps Roblox's top bar inset draws its children that much lower)
local function insetOf(piece: GuiObject): number
	local g = piece:FindFirstAncestorOfClass("ScreenGui")
	if g and not g.IgnoreGuiInset then
		local ok, top = pcall(function()
			local inset = game:GetService("GuiService"):GetGuiInset()
			return inset.Y
		end)
		return if ok and type(top) == "number" then top else 0
	end
	return 0
end

function HudSlots.step()
	local lp = Players.LocalPlayer
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	local ch: any = if HudSlots.characterHook then HudSlots.characterHook() else lp.Character
	local walking = ch ~= nil and ch:GetAttribute("HunterLive") == true
	local inGate = ch ~= nil and ch:GetAttribute("Dungeon") ~= nil
	local vp = viewport()
	local compact = vp.X < HudSlots.COMPACT_UNDER
	local has, size, found = {}, {}, {}
	for name, spec in HudSlots.PIECES do
		local piece = find(pg, spec)
		if piece then
			found[name] = piece
			has[name] = piece.Visible and walking
			local abs = piece.AbsoluteSize
			local scale = piece:FindFirstChildOfClass("UIScale")
			if abs.X > 1 and abs.Y > 1 then
				size[name] = { w = abs.X, h = abs.Y }
			end
			-- (the war's score is drawn smaller on a phone)
			if name == "war" then
				local want = if compact then 0.56 else 1
				if not scale then
					scale = Instance.new("UIScale")
					scale.Parent = piece
				end
				if math.abs(scale.Scale - want) > 0.01 then
					scale.Scale = want
				end
				size[name] = { w = 320 * want, h = 58 * want }
			end
		end
	end
	local touch = false
	pcall(function()
		local UIS = game:GetService("UserInputService")
		touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	end)
	local L = HudSlots.layout(vp.X, vp.Y, { inGate = inGate, has = has, size = size, touch = touch })
	for name, piece in found do
		local r = L[name]
		if r then
			local dy = insetOf(piece)
			if name == "rally" and size[name] and size[name].w > r.w + 1 then
				piece.Size = UDim2.fromOffset(r.w, r.h) -- (a phone's left column is narrower)
			end
			piece.AnchorPoint = Vector2.new(0, 0)
			piece.Position = UDim2.fromOffset(math.floor(r.x + 0.5), math.floor(r.y - dy + 0.5))
		elseif piece.Visible then
			-- put away (inside a Gate, or no room for it): it comes back by itself
			piece.Position = AWAY
		end
	end
	-- alerts start under whatever is at the top middle
	if walking then
		pcall(function()
			local A = require(script.Parent:WaitForChild("UI"):WaitForChild("Alerts")) :: any
			if A.setTop then
				A.setTop(L.alertsTop)
			end
		end)
	else
		pcall(function()
			local A = require(script.Parent:WaitForChild("UI"):WaitForChild("Alerts")) :: any
			if A.setTop then
				A.setTop(nil)
			end
		end)
	end
	st.last = { layout = L, inGate = inGate, walking = walking, found = found }
end
function HudSlots.last(): any
	return st.last
end

function HudSlots.start()
	if st.started then
		return
	end
	st.started = true
	task.spawn(function()
		while true do
			local ok, err = pcall(HudSlots.step)
			if not ok then
				warn("[HudSlots] " .. tostring(err))
			end
			task.wait(0.2)
		end
	end)
end

return HudSlots
