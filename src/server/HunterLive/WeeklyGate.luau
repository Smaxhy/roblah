-- A public run of the week's challenge. The Crown trials remain for
-- Monarchs. Both calendars turn at midnight on Monday, UTC.
local Weekly = {}
local rules = {
	swift = "Faster enemies", dry = "No potions", pack = "Double guards",
	shell = "More enemy health", thin = "Less enemy health",
	heavy = "Harder enemy hits", calm = "Softer enemy hits",
}
local weeks = {
	{ "Fleet Watch", "swift", "thin" },
	{ "Iron Garden", "shell", "calm" },
	{ "Dry Season", "dry", "thin" },
	{ "Second Shift", "pack", "calm" },
	{ "Glass Hammer", "heavy", "thin" },
	{ "Long Chase", "swift", "shell", "calm" },
	{ "Crowded Bridge", "pack", "thin", "swift" },
	{ "Cold Stores", "dry", "calm", "shell" },
	{ "Red Weather", "heavy", "swift" },
	{ "Empty Wells", "pack", "dry", "thin" },
	{ "Rush Hour", "swift", "calm" },
	{ "Last Ration", "dry", "heavy", "thin" },
}
function Weekly.of(week)
	local index = 1 + week % #weeks
	local spec = weeks[index]
	local def = { name = spec[1], week = week, index = index }
	local lines = {}
	for i = 2, #spec do
		def[spec[i]] = true
		table.insert(lines, rules[spec[i]])
	end
	def.line = table.concat(lines, " · ")
	return def
end

function Weekly.view(boards, data)
	local def = Weekly.of(boards.weekNumber())
	local bests = data.bests or {}
	local time = if bests.gateWeek == def.week then bests.gateTime else nil
	return { name = def.name, rules = def.line, best = if time then boards.clock(time) else nil }
end

function Weekly.plan(plan, def)
	plan.weekly, plan.rule, plan.dry = def, def.line, def.dry
	plan.title = (if plan.drill then "Practice · " else "") .. def.name
	plan.stages[1].name = plan.title
	plan.seed = 42000 + def.index
	plan.limit = 300
	return plan
end

function Weekly.tune(def, m)
	local hp = m.hum.MaxHealth * (if def.thin then 0.75 elseif def.shell then 1.25 else 1)
	m.hum.MaxHealth = hp
	m.hum.Health = hp
	m.def = table.clone(m.def)
	m.def.dmg *= if def.heavy then 1.25 elseif def.calm then 0.75 else 1
	m.def.aggro = math.max(180, m.def.aggro or 0)
	if def.swift then
		m.baseSpeed = (m.baseSpeed or m.hum.WalkSpeed) * 1.4
		m.hum.WalkSpeed = m.baseSpeed
	end
end

function Weekly.finish(S, p, life, t, elapsed)
	local boards = S.Leaderboards
	if boards.weekNumber() ~= t.weekly.week then return "The week changed. Try the new Gate." end
	local time = math.max(1, math.floor(elapsed * 100 + 0.5))
	local label = boards.clock(time)
	if t.unranked or t.drill or life.tested then return "Practice · " .. label end
	local data = S.sessions[p].profile.Data
	data.bests = data.bests or {}
	local bests = data.bests
	local first = bests.gateWeek ~= t.weekly.week
	if not first and (bests.gateTime or math.huge) <= time then return label .. " · Best " .. boards.clock(bests.gateTime) end
	-- Mark before sending anything. A second clear, or another life on the
	-- same profile, can improve the time but cannot pay the same week twice.
	bests.gateWeek, bests.gateTime = t.weekly.week, time
	if first then
		life.mats = life.mats or {}
		life.mats.crystals = (life.mats.crystals or 0) + 3
	end
	boards.submit("weeklyGate", p.UserId, time, { name = p.DisplayName, life = life.first, detail = t.weekly.name })
	return label .. (if first then " · +3 crystals" else " · New best!")
end

return Weekly
