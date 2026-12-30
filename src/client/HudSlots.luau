--[[
	FIXED SLOTS FOR THE WALKING HUD'S SMALL PIECES (BitLeveling, client).

	The play-test: "overall gui spam", an UPGRADE pill sitting on the target's bar. Each small
	piece of the walking HUD was made by its own module and each put itself at the top middle of
	the screen (the crystal count at y 44, the UPGRADE pill at 62, the guild war's score at 64,
	alerts above them all), so they covered each other and the boss's bar.

	This module owns WHERE they go. Each piece keeps deciding WHETHER it shows; this sets its
	place, one slot each, by the size of the screen:

	  on the left     nothing but your own bars, and your party when you are in one
	  top middle      (a computer or a tablet) under the band kept for the target's and the boss's
	                  bar: one row of pills, UPGRADE and CRYSTALS; alerts under them
	  top right       under the Gate's card (or at the top when there is no card): THE ONE LINE. A
	                  battle's own line, a guild war's score, the job you took, the city's event:
	                  one of them at a time. A new event has the line for its first seconds, then
	                  the job you took has it back.
	                  On a phone the pills are under that line.
	  a small phone   what has no room there is put away: it never moves to the left

	IN A FIGHT, wherever it is, the pills wait: UPGRADE stood across an island boss. While a scene has the camera
	nothing of this shows at all.

	INSIDE A GATE only the fight's own HUD shows: the pills and the one line are put away (moved off the screen; each still thinks it is showing),
	and come back when you walk out.

		HudSlots.layout(W, H, o) -> { [name] = { x, y, w, h }, alertsTop = y }
		    o: { inGate, touch, has = { upgrade, crystals, rally, defend, war, job, events }, size = { [name] = { w, h } },
		         fresh = the event is new, notice = the message that is up { w, h }, card = the Gate's card as it is now { x, y, w, h } (h 0: hidden) }
		HudSlots.pick(has, fresh) -> name?      which of them has the line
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
		out.self = { x = 12, y = 68, w = 292, h = 94 }
		out.party = { x = 12, y = 170, w = 186, h = 66 }
		out.bar = { x = W / 2 - 215, y = 68, w = 430, h = 62 } -- the target's or the boss's bar
		out.tracker = { x = W - 280, y = 68, w = 268, h = 124 }
		out.hits = { x = W - 70, y = H * 0.42, w = 58, h = 60 } -- (a string of blows and a combo's name sit under it, in a fight)
		out.moves = { x = W / 2 - 310, y = H - 140, w = 620, h = 132 }
		if touch then
			-- (a tablet: the touch buttons fan out from the bottom right)
			out.moves = { x = W - 350, y = H - 480, w = 342, h = 472 }
		end
	else
		-- (drawn a little smaller on a narrower phone: CombatHud's own scale)
		local k = math.clamp(W / 390, 0.78, 1)
		out.self = { x = 8, y = 66, w = 182 * k, h = 92 }
		-- (in the city the tracker carries its buttons and is taller; the target's bar is then
		-- beside it, not across)
		out.tracker = { x = W - 8 - 184 * k, y = 66, w = 184 * k, h = if inGate then 118 else 210 }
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
	war = { w = 268, h = 36 },
	rally = { w = 268, h = 46 },
	defend = { w = 268, h = 36 },
	job = { w = 268, h = 36 },
	events = { w = 268, h = 36 },
}
local DEFAULT_COMPACT = {
	upgrade = { w = 92, h = 28 },
	crystals = { w = 76, h = 26 },
	war = { w = 184, h = 36 },
	rally = { w = 184, h = 46 },
	defend = { w = 184, h = 36 },
	job = { w = 184, h = 36 },
	events = { w = 184, h = 36 },
}
-- what may have the one line, the first of them first
HudSlots.LINES = { "rally", "defend", "war", "job", "events" }
HudSlots.FRESH = 12 -- (seconds a new event has the line before the job you took)

function HudSlots.pick(has: any, fresh: boolean?): string?
	if fresh and has.events and not (has.rally or has.defend or has.war) then
		return "events"
	end
	for _, name in HudSlots.LINES do
		if has[name] then
			return name
		end
	end
	return nil
end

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
	local pills, total, tall = {}, -G, 0
	for _, name in { "upgrade", "crystals" } do
		if has[name] == true and not inGate and not opts.fight and not opts.film then
			local w, h = sz(name)
			table.insert(pills, name)
			total += w + G
			tall = math.max(tall, h)
		end
	end
	local function row(x: number, y: number)
		for _, name in pills do
			local w, h = sz(name)
			out[name] = { x = x, y = y + (tall - h) / 2, w = w, h = h }
			x += w + G
		end
	end
	out.alertsTop = R.bar.y + R.bar.h + G
	if not compact and #pills > 0 then
		row(W / 2 - total / 2, out.alertsTop)
		out.alertsTop += tall + G
	end
	-- the one line, under the Gate's card as tall as it is now
	local card = opts.card or R.tracker
	local y = if card.h > 0 then card.y + card.h + G else R.tracker.y
	local line = if inGate or opts.film then nil else HudSlots.pick(has, opts.fresh)
	if line then
		local h = select(2, sz(line))
		local want = (if compact then DEFAULT_COMPACT else DEFAULT)[line]
		local w = if compact then math.min(want.w, card.w) else want.w
		local r = { x = card.x + card.w - w, y = y, w = w, h = h }
		-- (a phone beside a Gate: its card is open with RESPOND and leaves no room; the line waits)
		if not (compact and (HudSlots.overlap({ x = r.x, y = r.y, w = r.w, h = math.min(h, want.h) }, R.hits) or HudSlots.overlap(r, R.movesTop))) then
			out[line] = r
			y += math.min(h, want.h) + G
		end
	end
	if compact and #pills > 0 then
		-- (a small phone has no room for everything: what would reach the touch buttons is put away)
		local r = { x = W - 8 - total, y = y, w = total, h = tall }
		if not HudSlots.overlap(r, R.moves) and not HudSlots.overlap(r, R.movesTop) and not HudSlots.overlap(r, R.hits) then
			row(r.x, y)
			y += tall + G
		end
	end
	-- (a phone: a message is as wide as the screen. Under the card, the line and the pills when there's room for it over
	-- the touch buttons, so it covers none of them. The count of your blows stands there only while you fight)
	if compact and y > out.alertsTop then
		local r = { x = 8, y = y, w = W - 16, h = 76 }
		if not HudSlots.overlap(r, R.moves) and not HudSlots.overlap(r, R.movesTop) and not (opts.fight and HudSlots.overlap(r, R.hits)) then
			out.alertsTop = y
		end
	end
	-- (a message that is up and has no room under them, a short phone beside an open Gate's card: the line and the
	-- pills wait till it is gone, or it lies across their words)
	local up = opts.notice
	if up then
		local wide = math.min(up.w or W, W - 16)
		local at = { x = (W - wide) / 2, y = out.alertsTop, w = wide, h = up.h or 76 }
		for _, name in { line or "", "upgrade", "crystals" } do
			local r = out[name]
			if r and HudSlots.overlap(r, at) then
				out[name] = nil
			end
		end
	end
	return out
end

-- WHAT A CHEST HELD, IN A FIGHT (client/UI/ChestPop): one small line high on the screen, on none of the
-- fight's own places and never over its one line. o: { inGate, city, touch, line = the fight's line is up,
-- equip = it has a button, party = your party's bars are up }
function HudSlots.prize(W: number, H: number, o: any): any
	if W >= HudSlots.COMPACT_UNDER then
		-- (in the free strip over the target's bar, between Roblox's buttons and yours)
		local w = math.clamp(W - 2 * 290, 240, 460)
		return { x = math.floor((W - w) / 2), y = 8, w = w, h = 54, narrow = false, line = o.line == true }
	end
	local h = if o.equip then 74 else 50
	local R = HudSlots.reserved(W, H, o.inGate == true, true)
	-- (the fight's one line on a phone: CombatHud's Moment)
	local mid = 58 + (H - 58) * 0.4 -- (its screen starts under Roblox's own bar)
	local line = { x = 8, y = mid - 28, w = W - 16, h = 56 }
	local under = math.max(math.ceil(mid + 32), 335) -- (under it, and under your party)
	for _, at in {
		-- beside your party's corner, or under the target's bar in the street
		if o.inGate then { x = 170, y = 243, w = W - 178, h = h } else { x = 8, y = 246, w = W - 208, h = h },
		{ x = 170, y = 243, w = W - 178 - 58, h = h },
		{ x = 8, y = under, w = W - 16, h = h },
		{ x = 8, y = under, w = W - 78, h = h },
		{ x = 8, y = under, w = W - 146, h = h },
	} do
		local clear = at.w >= 150 and not (o.line and HudSlots.overlap(at, line))
		for name, r in R do
			if o.city ~= false and not (name == "party" and o.party == false) and HudSlots.overlap(at, r) then
				clear = false
			end
		end
		if clear then
			at.narrow, at.line = true, o.line == true
			return at
		end
	end
	if o.equip then
		-- (no room for the button on a phone this short: the thing is in your bag all the same)
		local bare = table.clone(o)
		bare.equip = false
		local at = HudSlots.prize(W, H, bare)
		at.bare = true
		return at
	end
	return { x = 8, y = under, w = W - 146, h = h, narrow = true, line = o.line == true }
end

-- two boxes overlap (tests)
function HudSlots.overlap(a: any, b: any): boolean
	return a.x < b.x + b.w - 0.5 and b.x < a.x + a.w - 0.5 and a.y < b.y + b.h - 0.5 and b.y < a.y + a.h - 0.5
end

-- ── the live part: find the pieces, place them ─────────────────────────────────────────
-- (the offline screenshots stand a character in: tools/ui/states)
HudSlots.characterHook = nil :: (() -> any)?
local st: any = { started = false, last = nil }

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
-- (Roblox counts AbsolutePosition from under its own top bar, whatever the layer: this many pixels further up is
-- the screen's very top, where the slots count from)
local function bar(): number
	local ok, top = pcall(function()
		return game:GetService("GuiService"):GetGuiInset().Y
	end)
	return if ok and type(top) == "number" then top else 0
end
-- (a ScreenGui that keeps Roblox's top bar inset draws its children that much lower)
local function insetOf(piece: GuiObject): number
	local g = piece:FindFirstAncestorOfClass("ScreenGui")
	if g then
		local ok, top = pcall(function()
			if g.IgnoreGuiInset then
				return 0
			end
			return game:GetService("GuiService"):GetGuiInset().Y
		end)
		return if ok and type(top) == "number" then top else 0
	end
	return 0
end

-- (a scene has the camera: client/Cinematics)
local function filmed(): boolean
	local ok, yes = pcall(function()
		return (require(script.Parent:WaitForChild("Cinematics")) :: any).active()
	end)
	return ok and yes == true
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
			if abs.X > 1 and abs.Y > 1 then
				size[name] = { w = abs.X, h = abs.Y }
			end
		end
	end
	-- (a new event: another one than the last time it had something to say)
	local now = os.clock()
	if has.events ~= st.hadEvents then
		st.hadEvents = has.events
		st.eventsAt = if has.events then now else nil
	end
	local fresh = st.eventsAt ~= nil and now - st.eventsAt < HudSlots.FRESH
	-- the Gate's card, where it is and as tall as it is now (client/UI/CombatHud builds it anew
	-- with the screen's size)
	local gate = st.gate
	if not gate or not gate:IsDescendantOf(pg) then
		local g = pg:FindFirstChild("HunterCombatHud")
		gate = g and g:FindFirstChild("Tracker", true)
		st.gate = gate
	end
	local card: any = nil
	if gate and gate:IsA("GuiObject") then
		local p, s = gate.AbsolutePosition, gate.AbsoluteSize
		-- (up, and not laid out yet: its height is 0 for a moment. As tall as it mostly is, or the small pieces would jump
		-- onto it)
		local tall = if s.Y > 20 then s.Y else 150
		card = { x = p.X, y = p.Y + bar(), w = s.X, h = if gate.Visible then tall else 0 }
	end
	local touch = false
	pcall(function()
		local UIS = game:GetService("UserInputService")
		touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	end)
	local notice: any = nil
	pcall(function()
		notice = (require(script.Parent:WaitForChild("UI"):WaitForChild("Alerts")) :: any).box()
	end)
	local L = HudSlots.layout(vp.X, vp.Y, { inGate = inGate, notice = notice, has = has, size = size, touch = touch, fresh = fresh, card = card, film = filmed(), fight = ((ch and ch:GetAttribute("CombatUntil")) or 0) > workspace:GetServerTimeNow() })
	for name, piece in found do
		local r = L[name]
		if r then
			local dy = insetOf(piece)
			if name ~= "upgrade" and name ~= "crystals" and name ~= "events" and math.abs(piece.AbsoluteSize.X - r.w) > 1 then
				piece.Size = UDim2.fromOffset(r.w, r.h) -- (every line is as wide as the Gate's card)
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
