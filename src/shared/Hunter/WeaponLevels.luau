--[[
	WEAPON LEVELS (BitLeveling). ORIGINAL to this game.

	A weapon grows with use: every blow that lands, every monster it finishes, every Gate it
	clears and every raid it comes home from gives it XP, and XP makes levels (1 to WL.MAX). A
	level is a real gain: +3% weapon power for each level past the first (+57% at level 20), on top of
	its stars, its shine and its enchants, which all stay as they are.

	The XP is the life's, kept by the weapon's own id (life.weaponXp[gearId]): two copies of a
	sword in one life are two ids ("w_x_1" and "w_x_2"), so each has its own. When the Forge turns
	a weapon into another id (a star, an enchant), its XP goes with it (Forge.replace calls
	WL.move); a weapon sold or traded away leaves its XP behind.

		WL.need(lv)              XP from level lv to lv + 1
		WL.levelOf(xp)           -> level, xp into it, xp it needs (0 at the top)
		WL.xp(life, id)          the weapon's XP
		WL.level(life, id)       its level
		WL.add(life, id, n)      -> new level if it went up (else nil), the level before
		WL.mult(life, id)        what its level does to its damage (1.0 at level 1)
		WL.move(life, old, new)  the XP follows a weapon that became another id
		WL.view(life, id)        { level, xp, into, need, max, bonus } for a screen
		WL.GAIN                  what each thing is worth
]]

-- (THE SYSTEM's six came finished: they are at the top from the first day, whoever's life they turn up in)
local DONE = (require(script.Parent:WaitForChild("Measure"):WaitForChild("Arms")) :: any).DONE

local WL = {}

WL.MAX = 20
-- each level past the first: this much more damage
WL.PER_LEVEL = 0.03
-- what each use is worth (a kill, a clear and a raid also scale with the rank: x rank)
WL.GAIN = {
	hit = 1, -- a blow that lands on a monster (each monster a sweep lands on)
	kill = 3, -- a monster finished (x its rank)
	elite = 10, -- an elite or a mid-boss finished (x its rank)
	boss = 30, -- a Gate's boss finished (x its rank)
	clear = 25, -- a walked Gate cleared, for the weapon in hand (x the Gate's rank)
	raid = 20, -- a raid in the life sim, won (x its rank)
}

-- XP from level lv to the next
function WL.need(lv: number): number
	return math.floor(30 * math.max(1, lv) ^ 1.6 + 0.5)
end

function WL.levelOf(xp: number?): (number, number, number)
	local left = math.max(0, math.floor(tonumber(xp) or 0))
	local lv = 1
	while lv < WL.MAX do
		local need = WL.need(lv)
		if left < need then
			return lv, left, need
		end
		left -= need
		lv += 1
	end
	return WL.MAX, 0, 0
end

local function book(life: any): { [string]: number }
	local b = life.weaponXp
	if type(b) ~= "table" then
		b = {}
		life.weaponXp = b
	end
	return b
end

local function isWeapon(id: any): boolean
	return type(id) == "string" and string.sub(id, 1, 2) == "w_"
end

local top = 0 -- (all the XP there is to have)
for lv = 1, WL.MAX - 1 do
	top += WL.need(lv)
end
WL.TOP = top
function WL.done(id: any): boolean
	return isWeapon(id) and DONE[string.match(id, "^w_(.-)_%d") or ""] == true
end

function WL.xp(life: any, id: any): number
	if WL.done(id) then
		return top
	end
	if type(life) ~= "table" or not isWeapon(id) or type(life.weaponXp) ~= "table" then
		return 0
	end
	return math.max(0, math.floor(tonumber(life.weaponXp[id]) or 0))
end

function WL.level(life: any, id: any): number
	return (WL.levelOf(WL.xp(life, id)))
end

-- XP for a weapon: the new level when it went up (nil when it didn't), and the level before
function WL.add(life: any, id: any, n: number?): (number?, number)
	if type(life) ~= "table" or not isWeapon(id) then
		return nil, 1
	end
	local gain = math.floor(tonumber(n) or 0)
	local before = WL.xp(life, id)
	local lv0 = WL.levelOf(before)
	if gain <= 0 or lv0 >= WL.MAX then
		return nil, lv0
	end
	book(life)[id] = before + gain
	local lv1 = WL.levelOf(before + gain)
	return if lv1 > lv0 then lv1 else nil, lv0
end

function WL.mult(life: any, id: any): number
	return 1 + WL.PER_LEVEL * (WL.level(life, id) - 1)
end

-- the weapon became another id (the Forge): its XP goes with it
function WL.move(life: any, old: any, new: any)
	if type(life) ~= "table" or not isWeapon(old) or not isWeapon(new) or old == new or type(life.weaponXp) ~= "table" then
		return
	end
	local xp = life.weaponXp[old]
	if xp then
		life.weaponXp[new] = math.max(tonumber(life.weaponXp[new]) or 0, tonumber(xp) or 0)
		life.weaponXp[old] = nil
	end
end

function WL.view(life: any, id: any): any?
	if not isWeapon(id) then
		return nil
	end
	local xp = WL.xp(life, id)
	local lv, into, need = WL.levelOf(xp)
	return {
		level = lv,
		xp = xp,
		into = into,
		need = need,
		max = WL.MAX,
		-- the weapon power its level adds, in whole percent
		bonus = math.floor(WL.PER_LEVEL * (lv - 1) * 100 + 0.5),
	}
end

-- "Lv 4 (+3% weapon power)" (added to its grade and stars: Hunter/Scaling GEAR)
function WL.label(v: any?): string
	if not v then
		return ""
	end
	if v.level >= (v.max or WL.MAX) then
		return string.format("Lv %d (max, +%d%% weapon power)", v.level, v.bonus)
	end
	return string.format("Lv %d (+%d%% weapon power)", v.level, v.bonus)
end

return WL
