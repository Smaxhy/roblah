--[[
	HOW FIGHTING FEELS, WHAT CAN BE MEASURED OF IT (Hunter/WeaponFeel, client/WeaponMoves, PlayerAnim,
	HitFeel, AttackBuffer, BlowFx, SignatureFx), on the effects' offline clock (tools/vfx/fx_harness):
		lune run tests/feel_check
	  - a heavier weapon's blow takes longer and hits as much harder: the damage over time is the same;
	    every blow lands inside its own time, and a heavier one later
	  - every family has a heavy attack of its own with poses, and each lands when the server says
	  - the feet: through every blow of every stance, no sole is under the floor or off it
	  - every blow tells the effects once when it starts to come and once when it lands, in that order
	  - a press too soon is kept and goes off the moment the last blow is over; an old one is dropped
	  - your blow waits a moment for the server's word when something is in reach, never when nothing is
	  - a hit draws, holds both bodies, and everything it borrowed goes back; a miss draws no hit
	  - all of it on a phone, and with no pictures on the device, without an error
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local H = require("../tools/vfx/fx_harness")
local V = roblox.Vector3.new

local fails = 0
local clockBase = 0 -- (each mode's presses later than the last one's)
local function check(ok: any, what: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		fails += 1
	end
end

for _, mode in { "high", "low", "bare" } do
	print("== " .. mode)
	local h = H.new({ tier = if mode == "low" then "low" else "high", noImages = mode == "bare" })
	local warned = {}
	h.onWarn = function(t)
		if not string.find(t, "FxTextures", 1, true) then
			table.insert(warned, t)
		end
	end
	h.onError = function(e)
		table.insert(warned, tostring(e))
	end
	local PA, HF = h.optional("PlayerAnim"), h.optional("HitFeel")
	local Buffer = h.optional("AttackBuffer")
	local Moves = h.optional("WeaponMoves")
	local feel, grips = Loader.require(h.shared.Hunter.WeaponFeel), Loader.require(h.shared.Hunter.WeaponGrips)
	PA.useGrips(grips)
	PA.useFeel(feel)
	local Strings = Loader.require(h.shared.Hunter.ComboStrings)
	PA.useStrings(Strings)
	h.optional("PurposeFx").use({ ComboStrings = Strings, WeaponGrips = grips })
	HF.use({ feel = feel, grips = grips, strings = Strings })
	HF.init({ me = 1, root = h.wrap(h.fxRoot) })
	HF.wire(PA)
	local Weapons = Loader.require(h.shared.Hunter.Weapons)

	if mode == "high" then
		-- ── the numbers ──
		local base = feel.blow("sword", 1, 1)
		local bad = {}
		for _, f in grips.FAMILY_LIST do
			local spent, dealt = 0, 0
			for i, m in { 1, 1.1, 1.3, 1.8 } do
				local b = feel.blow(f, i, 1)
				spent += b.wait
				dealt += m * b.mult
				if not (b.contact > 0.05 and b.contact < b.dur and b.dur <= b.wait + 1e-6) then
					table.insert(bad, f .. " " .. i)
				end
			end
			local dps = dealt / spent
			if math.abs(dps - 5.2 / 1.94) > 0.02 then
				table.insert(bad, string.format("%s %.2f", f, dps))
			end
		end
		check(#bad == 0, string.format("%d families: heavier is slower and as much harder (the same damage over time), and each blow lands inside its time", #grips.FAMILY_LIST), table.concat(bad, "; "))
		check(feel.blow("daggers", 1, 1).contact < base.contact and base.contact < feel.blow("axe", 1, 1).contact and feel.blow("axe", 1, 1).contact < feel.blow("greatsword", 1, 1).contact, "knives land first, then swords, axes, greatswords")
		bad = {}
		for _, f in grips.FAMILY_LIST do
			local hv = feel.heavy(f, nil, 1)
			local clip = Moves.signature(hv.id)
			if not clip then
				table.insert(bad, f .. ": no poses for " .. tostring(hv.id))
			elseif math.abs(clip.hit - hv.hit) > 1e-3 or math.abs(clip.total - hv.total) > 1e-3 then
				table.insert(bad, string.format("%s %s: poses land at %.3f of %.3f, the server at %.3f of %.3f", f, hv.id, clip.hit, clip.total, hv.hit, hv.total))
			end
			local share = 0
			for _, x in hv.hits do
				share += x[2]
			end
			if math.abs(share - 1) > 1e-6 then
				table.insert(bad, f .. ": shares " .. share)
			end
		end
		check(#bad == 0, "every family's heavy attack has its poses, and they land when the server lands it", table.concat(bad, "; "))
		local want = { { "daggers", "rift_fangs", "crossSlash" }, { "rapier", "night_needle", "needleThrust" }, { "scepter", "dawnbloom", "bloomRings" }, { "mirror", "seraph_book", "pageSweep" }, { "staff", "orbit_staff", "starBolt" }, { "orb", "eclipse_orb", "orbThrow" }, { "greatsword", "kiln", "floorSlam" }, { "katana", "sunder", "risingCut" }, { "towershield", "bastion", "shieldBash" }, { "hammer", "iron_vow", "groundStrike" }, { "gauntlets", "aegis", "jabPair" }, { "longbow", "redline_bow", "redlineShot" }, { "shield", "aegis_wall", "shieldBash" } }
		bad = {}
		for _, w in want do
			local id = feel.signatureOf(w[1], w[2])
			if id ~= w[3] then
				table.insert(bad, w[2] .. " -> " .. id)
			end
		end
		check(#bad == 0, "each of the Raid Kit's weapons has its own attack", table.concat(bad, "; "))
	end

	-- ── a rig that swings ──
	local PICK = { "shadowglass", "plain_katana", "dragonkin_fang", "hunter_spear", "riot_shield", "forge_warhammer", "brawler_wraps", "yew_longbow", "mana_staff", "focus_orb", "medic_scepter", "hunting_whip", "reaper_crescent" }
	local order, under, floats, orderBad, drew = {}, {}, {}, {}, {}
	local events = {}
	for _, ev in { "strike", "contact" } do
		local f = PA.events[ev]
		PA.events[ev] = function(m, info)
			table.insert(events, ev .. (if info.second and ev == "strike" then "2" else ""))
			local ok, err = pcall(f, m, info)
			if not ok then
				table.insert(warned, ev .. ": " .. tostring(err))
			end
		end
	end
	for _, id in PICK do
		h.reset()
		local model = h.rig(id, V(0, 3, 0), 2)
		h.casterModel = model
		h.player = { Character = model, UserId = 1 }
		local fam = Weapons.byId[id].family
		local t = PA.attach(model)
		t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
		local real = h.unwrap(model)
		local rj, rh, lh = real:FindFirstChild("RootJoint", true), real:FindFirstChild("Right Hip", true), real:FindFirstChild("Left Hip", true)
		local rest = nil
		local function soles(): number
			local torso = rj.C0 * rj.C1:Inverse()
			local lo = math.huge
			for _, j in { rh, lh } do
				lo = math.min(lo, (torso * j.C0 * j.C1:Inverse() * V(0, -1, 0)).Y)
			end
			return lo
		end
		local function run(seconds: number, look: boolean?)
			local stop = h.now() + seconds
			while h.now() < stop - 1e-6 do
				h.advance(h.now() + 1 / 60)
				t.combatUntil = PA.clock() + 5
				PA.step(1 / 60)
				if look and rest then
					-- (a tilted leg stands on its front corner: its middle may be up to a third of a stud higher)
					local d = soles() - rest
					if d < -0.1 then
						under[id] = math.min(under[id] or 0, d)
						if table.find(process.args, "--feet") then
							local sw = t.swing
							print(string.format("      %s %s %.2f", id, tostring(sw and (sw.info.move or sw.info.step or sw.info.id)), d))
						end
					elseif d > 0.42 then
						floats[id] = math.max(floats[id] or 0, d)
					end
				end
			end
		end
		rest = soles()
		run(0.6)
		for _, blow in { 1, 2, 3, 4, "H", "LH", "LLH", "LLLH", "HH", "D", "C", "CL", "CH" } :: { any } do
			table.clear(events)
			local node = if type(blow) == "string" and blow ~= "H" then blow else nil
			local move = node and Strings.at(fam, node, 1, id)
			local step = if type(blow) == "number" then blow else nil
			PA.swing(model, { node = node, combo = step, heavy = blow == "H", element = "fire" })
			local clip = t.swing.clip
			run(clip.hit + 0.001, true)
			local before = h.pieces()
			HF.landed({ node = node, move = move and move.id, closing = true, at = { 0, 3, -4 }, dir = { 0, 0, -1 }, targets = { { 0, 3, -6 }, { 2, 3, -6 } }, ids = { 0, 0 }, marks = { "crit", "kill" }, combo = step, heavy = blow == "H", hit = true, element = "fire", power = 1, player = 1 })
			h.advance(h.now() + 0.05)
			run(0.05, true)
			if h.pieces() <= 0 then
				drew[#drew + 1] = id .. " " .. tostring(blow) .. " (" .. before .. ")"
			end
			run(clip.total, true)
			local got = table.concat(events, " ")
			local wantEv = if move and #move.hits > 1 and move.id ~= "rainShot" then string.rep("strike2 contact ", #move.hits):gsub("strike2", "strike", 1):sub(1, -2) elseif blow == "H" and feel.signatureOf(fam, id) == "jabPair" then "strike contact strike2 contact" else "strike contact"
			if got ~= wantEv then
				table.insert(orderBad, id .. " " .. tostring(blow) .. ": " .. got)
			end
		end
		PA.release(model)
		order[id] = true
	end
	local function list(t: any): string
		local out = {}
		for k, v in t do
			table.insert(out, if type(v) == "number" then string.format("%s %.2f", k, v) else tostring(v))
		end
		return table.concat(out, "; ")
	end
	check(next(under) == nil, "through every blow no foot goes through the floor", list(under))
	check(next(floats) == nil, "and none leaves it", list(floats))
	check(#orderBad == 0, "each blow says once that it is coming and once that it lands, in that order", table.concat(orderBad, "; "))
	check(#drew == 0, "every hit draws something", table.concat(drew, "; "))
	h.reset()
	local left = h.live()
	check(left.pooledParts == 0 and (left.sprites or 0) == 0 and (left.planes or 0) == 0 and left.lightsOn == 0, "and everything it borrowed goes back", string.format("%s parts, %s sprites, %s planes, %s lights", tostring(left.pooledParts), tostring(left.sprites), tostring(left.planes), tostring(left.lightsOn)))

	-- ── a miss ──
	do
		h.reset()
		local model = h.rig("plain_katana", V(0, 3, 0), 2)
		h.player = { Character = model, UserId = 1 }
		local before = h.pieces()
		HF.landed({ at = { 0, 3, -4 }, dir = { 0, 0, -1 }, targets = {}, combo = 1, hit = false, player = 1 })
		h.advance(h.now() + 0.04)
		check(h.pieces() == before, "a miss draws no hit")

		-- ── the wait for the server's word ──
		local t = PA.attach(model)
		PA.setLocal(model)
		clockBase += 1000
		local now = clockBase
		PA._now = function()
			return now
		end
		local function timed(near: boolean, told: boolean): number
			PA.inReach = function()
				return near
			end
			now += 5
			PA.predictSwing(model, false)
			local sw = t.swing
			local frames = 0
			while t.swing == sw and PA.clock() - sw.at < sw.clip.hit + 0.05 and frames < 200 do
				PA.step(1 / 60)
				frames += 1
				if told and PA.clock() - sw.at >= sw.clip.hit then
					PA.told(model)
				end
			end
			return frames / 60
		end
		local clean, held, told = timed(false, false), timed(true, false), timed(true, true)
		check(held > clean + 0.05 and held < clean + PA.WAIT_MAX + 0.06, string.format("with a foe in reach the blow hangs on it for the server's word (%.2f s, %.2f with nothing there)", held, clean))
		check(told < held, string.format("and goes on the moment the word is here (%.2f s)", told))

		-- ── the kept press ──
		if Buffer then
			local clockB = 0
			Buffer._now = function()
				return clockB
			end
			local fired, wait = 0, 0.2
			local o = { action = "attack", ready = function()
				return wait
			end, fire = function()
				fired += 1
			end }
			local went = Buffer.press(o)
			clockB, wait = 0.15, 0.05
			Buffer.step()
			local early = fired
			clockB, wait = 0.2, 0
			Buffer.step()
			Buffer.step()
			check(went == false and early == 0 and fired == 1, "a press too soon is kept and goes off once, when the last blow is over", fired)
			wait = 5
			Buffer.press(o)
			clockB = 1
			Buffer.step()
			wait = 0
			Buffer.step()
			check(fired == 1, "one kept too long is dropped", fired)
		end
		PA.setLocal(nil)
		PA.release(model)
	end
	check(#warned == 0, "no errors", if warned[1] then string.sub(warned[1], 1, 400) else nil)
end

if fails > 0 then
	print(string.format("\nfeel_check: %d failed", fails))
	process.exit(1)
end
print("\nfeel_check: every blow stands on the floor, lands when it says, waits for its word and cleans up after itself")
