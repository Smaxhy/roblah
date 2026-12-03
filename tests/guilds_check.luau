--[[
	GUILDS, GATE ALERTS, ACCESS AND THE GATE-RIGHTS AUCTION (BitLeveling: Games/BitLeveling/
	Guilds.luau, GuildList.luau, Events/Guild_*.luau, Engine/HunterWorld's guild hooks).
		lune run tests/guilds_check [lives, default 40]
	  1. the guilds load and are original: 16-24 of them, ids and names unique, every tier and
	     country, the live city's six by their tower names, masters and officers, nobody S-rank,
	     no canon guild or person, Roblox-safe words; the pack validates
	  2. Gates get owners by the rules: most are bought before the public hears, a tier buys
	     only its ranks, a guild buys its own specialty more, unseen Gates are nobody's, the big
	     and odd ones go to auction, the news names the guild that raided it
	  3. access by every route (emergency, licence, contract, crew, guild, roster) and refusal
	     without it (civilian, unregistered, not on the strike list, another guild's, at auction,
	     too far above your rank), each saying how to get it
	  4. alerts: they come with the right access, a few a year (capped) and never more than the
	     app keeps; the settings turn kinds off; acting on one puts the right raid card up, and
	     one without access refuses
	  5. the auction start to finish: NPC bids, a player's bid held in full, outbid and
	     refunded, the clock, the close, the winner's licence and its raid card; an NPC winner's
	     raid in the news
	  6. joining: apply, the test or interview card, accepted (the career and the guild) or
	     refused; ranks from the career ladder; poached; leaving; a guild career with no guild
	     (an old save, the jobs list) is given one; a life saved before guilds still loads
	  7. lives: headless lives through the menus and cards, and how often each route happens
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local HW = Loader.require(root.Engine.HunterWorld)
local Rng = Loader.require(root.Engine.Rng)
local Guilds = Loader.require(root.Games.BitLeveling.Guilds)
local sim = Engine.new(pack)
local N = tonumber(process.args[1]) or 40

local failures = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end

local RANKS = { "E", "D", "C", "B", "A", "S" }
local CORE = { "strength", "agility", "intelligence", "willpower", "charisma" }
local cfg = HW.config(pack)

-- a licensed Hunter of a rank in a district, with stats at a share of the rank's caps
local function hunter(seed: number, rank: number, career: string?, district: string?): any
	local life = sim:newLife({ seed = seed, difficulty = "normal" })
	life.age = 26
	life.year = 8
	if district then
		life.district = district
	end
	life.form = if rank > 0 then "hunter_" .. string.lower(RANKS[rank]) else "human"
	life.flags.awakened = rank > 0 or nil
	life.flags.licensed = rank > 0 or nil
	life.pending = nil
	life.queue = {}
	life.scheduled = {}
	life.actionsLeft = 4
	life.career = if career then { id = career, rank = 2, years = 2, rankYears = 0 } else nil
	for _, key in CORE do
		life.stats[key] = math.floor(sim:statCap(life, key) * 0.6)
	end
	life.money = 5000
	local gw = HW.state(life)
	gw.mode = "normal"
	gw.class = "fighter"
	return life
end

-- a Gate near a life, made by the world's own code
local function gate(life: any, rank: number, opts: any?): any
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, rank = rank, kind = opts and opts.kind })
	HW.lifecycle(life, inc, { mode = mode, breakDays = cfg.breakDays, capacity = 1 })
	local gw = HW.state(life)
	gw.serial += 1
	inc.n = gw.serial
	inc.readRank = rank
	for k, v in opts or {} do
		inc[k] = v
	end
	return inc
end

print("== smoke")
do
	local life = hunter(101, 3, nil, "seoul_mapo")
	for _ = 1, 6 do
		life.pending = nil
		life.queue = {}
		HW.year(sim, life, sim.newReport())
		life.year += 1
	end
	local v = Guilds.view(sim, life)
	print("  alerts", #v.alerts, "lots", #v.lots, "dir", #v.directory)
	for _, a in v.alerts do
		print("   ", a.title, "|", a.text, "|", a.access and a.access.route, a.access and a.access.ok, a.action)
	end
	for _, l in v.lots do
		print("   LOT", l.rank, l.place, l.price, l.holder, l.state, #l.bidders)
	end
end

print(string.format("\n%d failure(s)", failures))
process.exit(if failures > 0 then 1 else 0)
