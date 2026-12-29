--[[
	THE GRAVECALLER'S MOVES AS THE LIVE SERVER DOES THEM, for tools/vfx/play_sheet: foes in front, some of the
	raised beside, one move, and what the client is told.
		lune run tools/vfx/grave_takes FILE [pattern]
		LIFESIM_BEATS=FILE lune run tools/vfx/play_sheet NAME
	(Each take also carries where the raised stand: `own`, drawn dark with lit eyes.)
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local FILE, ONLY = process.args[1], process.args[2]
local R = require("../../tests/sub_rig").new()
local V3, CF = R.V3, R.CF
local env, A = R.env, R.A
local FOES = { { 0, -20 }, { 6, -24 }, { -6, -22 }, { 2, -30 } }
local NEAR = { { -7, -6 }, { 7, -5 }, { -10, 0 }, { 10, 1 } }
-- (row: move, key, shots, words, foes, eye, look, press again at)
local LIST = {
	{ "sc_gravecaller_bone_splinter", "Q", { 0.12, 0.35, 0.9 }, eye = { 14, 9, 8 }, look = { 0, 3, -13 } },
	{ "sc_gravecaller_trade_places", "Q", { 0.05, 0.16, 0.3 }, eye = { 16, 10, 12 }, look = { 0, 3, -8 } },
	{ "sc_gravecaller_bone_wall", "E", { 0.3, 0.9, 1.45 }, press = 1.2 },
	{ "sc_gravecaller_cold_hands", "E", { 0.35, 1.3, 2.6 }, eye = { 13, 13, -2 }, look = { 0, 1, -20 } },
	{ "sc_gravecaller_bone_coat", "E", { 0.3, 0.9, 2 }, eye = { 9, 7, 11 }, look = { 0, 3, -1 }, foes = { { 0, -6 }, { 4, -8 } } },
	{ "sc_gravecaller_open_graves", "R", { 0.35, 0.62, 1.1 }, eye = { 24, 20, 22 }, look = { 0, 2, -4 }, foes = { { 0, -14 }, { 10, -10 }, { -10, -8 }, { 4, 12 } } },
	{ "sc_gravecaller_burst_bones", "R", { 0.4, 0.75, 1.05 } },
	{ "sc_gravecaller_last_breath", "R", { 0.25, 0.7, 2.2 }, eye = { 16, 13, 16 }, look = { 0, 2, -2 } },
	{ "sc_gravecaller_rib_cage", "E", { 0.4, 1.6, 2.25 }, eye = { 26, 17, 12 }, look = { 0, 3, -19 }, press = 1.95 },
	{ "sc_gravecaller_buried_hand", "G", { 0.5, 1.2, 1.85 }, eye = { 30, 20, 24 }, look = { 0, 9, -18 }, press = 1.5 },
	{ "sc_gravecaller_point_the_way", "Q", { 0.25, 0.6, 1 } },
	{ "sc_gravecaller_gate_of_bones", "G", { 0.75, 1.4, 2.4 }, eye = { 24, 13, -34 }, look = { 0, 7, 0 } },
	{ "sc_gravecaller_nobody_stays_down", "G", { 0.45, 0.8, 1.6 }, eye = { 30, 24, 28 }, look = { 0, 3, -6 }, foes = { { 0, -14 }, { 12, -10 }, { -12, -8 }, { 4, 14 } } },
}
R.be("gravecaller", 2, 6)
local takes = {}
for _, s in LIST do
	local id = s[1]
	if ONLY and not string.find("," .. ONLY .. ",", "," .. string.sub(id, 16) .. ",", 1, true) then
		continue
	end
	R.clear()
	R.PW.risen.clear(R.player)
	R.root.CFrame = CF.new(R.HOME)
	-- (four that fell, and were raised)
	for _, at in NEAR do
		R.kill(R.foe(V3.new(at[1], 0, at[2]), { hp = 10 }))
	end
	R.tick(0.3)
	R.PW.risen.raise(R.player)
	R.tick(2.5)
	local foes = {}
	for i, at in s.foes or FOES do
		foes[i] = R.foe(V3.new(at[1], 0, at[2]))
	end
	R.root.CFrame = CF.new(R.HOME)
	local ab = A.byId[id]
	local from = #env.serverLog.all + 1
	local st = R.PW.risen.of(R.player)
	local track, beats = {}, {}
	local function spot(m: any): any
		local p = m.model and m.model.PrimaryPart
		return if p and m.hum.Health > 0 then { p.Position.X - R.HOME.X, p.Position.Z - R.HOME.Z, 0 } else false
	end
	local own = table.clone(st.list)
	local function mark(t: number)
		local cf = R.root.CFrame
		local row = { t = t, me = { cf.Position.X - R.HOME.X, cf.Position.Z - R.HOME.Z, 0, -1, 0 }, foes = {}, own = {} }
		for i, m in foes do
			row.foes[i] = spot(m)
		end
		for i, m in own do
			row.own[i] = spot(m)
		end
		for i = from, #env.serverLog.all do
			local e = env.serverLog.all[i]
			if (e.fx == "play" or e.fx == "ability") and (e.id == id or e.ability == id) then
				table.insert(beats, { t = t, d = e })
			end
		end
		from = #env.serverLog.all + 1
		table.insert(track, row)
	end
	mark(0)
	local aim = R.HOME + V3.new((s.foes or FOES)[1][1], 0, (s.foes or FOES)[1][2])
	s[2] = ab.slot
	R.press(ab.slot, id, aim)
	mark(0)
	for k = 1, 40 do
		if s.press and math.abs(k * 0.1 - s.press) < 0.05 then
			env.serverLog.onServer(R.player, "skill", { slot = s[2], aim = { aim.X, aim.Y, aim.Z } })
		end
		R.tick(0.1)
		mark(k * 0.1)
	end
	-- (the rig's floor is a stud up: tools/vfx/play_sheet takes 3000 and a stud off again)
	table.insert(takes, { name = ab.name, class = "mage", play = ab.play, form = ab.form, row = { id = id }, whose = id, beats = beats, track = track, shots = s[3], words = s.words, eye = s.eye, look = s.look })
	print(id, #beats, "beats")
end
fs.writeFile(FILE, serde.encode("json", takes))
