--[[
	THE NIGHT CARNIVAL'S ATTACKS AS THEY PLAY (client/CarnivalAnim, client/CarnivalFx through client/MonsterAnim):
	the creature itself, its mark at four fifths of the warning, and what lands, 0.06 and 0.24 s after.
		lune run tools/vfx/carnival_sheet.luau <name> <kinds or attack ids,..> [--low|--base] [--plain]
		python3 tools/vfx/render_fx.py <name> --out=PATH
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("./fx_harness")
local V, CF = roblox.Vector3.new, roblox.CFrame
local list, opt = {}, {}
for _, a in process.args do
	if string.sub(a, 1, 2) == "--" then
		opt[string.sub(a, 3)] = true
	else
		table.insert(list, a)
	end
end
local name = list[1] or "carnival"
local h = H.new({ tier = if opt.low then "low" elseif opt.base then "base" else "high", step = 1 / 60, noImages = opt.plain })
h.onWarn = function(t)
	print("warn: " .. string.sub(t, 1, 400))
end
local Loader = require("../../tests/loader")
local Attacks = Loader.require(h.shared.Hunter.CarnivalAttacks)
local Monsters = Loader.require(h.shared.Hunter.Monsters)
local MA = h.optional("MonsterAnim")
local ids = {}
for _, k in string.split(list[2] or "stubbit", ",") do
	if Attacks.LIST[k] then
		table.insert(ids, k)
	else
		for _, id in Attacks.of(k) do
			table.insert(ids, id)
		end
	end
end
local function P(v)
	return { v.X, v.Y, v.Z }
end
local out = { scenes = {}, bursts = {}, texmap = {}, layout = { cols = 6, w = 380, h = 230, pad = 1 } }
h.capture = true
for _, id in ids do
	local a = Attacks.LIST[id]
	h.reset()
	h.bursts = {}
	local def = Monsters.DEFS[a.by]
	local model, hum = Monsters.build(a.by)
	local root = model.PrimaryPart
	local up = hum.HipHeight + root.Size.Y / 2
	root.CFrame = CF.new(0, up, 0)
	local r = MA.rig(model)
	r.seed = 7
	local parts = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p ~= root then
			table.insert(parts, p)
		end
	end
	model.Parent = h.workspace
	local fxHome = roblox.Instance.new("Folder")
	fxHome.Parent = h.workspace
	MA.fxParent = h.wrap(fxHome)
	local far = if a.shape == "circle" then math.min(a.range or 20, a.r + def.size * 3 + 6) else 0
	local at = V(0, 0, -far)
	local wide = math.max(a.r or 0, a.len or 0, def.size * 3 + far * 0.6)
	local mid = V(0, def.size * 1.2, if a.len then -a.len * 0.45 else -far * 0.55)
	local EYE = mid + V(wide * 1.05 + 4, wide * 0.85 + 5, -wide * 0.75 + 2)
	h.camera.CFrame = h.lookAt(EYE, mid)
	local function run(secs: number, speed: number?)
		local stop = h.now() + secs
		while h.now() < stop - 1e-6 do
			local dt = math.min(1 / 60, stop - h.now())
			h.advance(h.now() + dt)
			if speed then
				root.CFrame *= CF.new(0, 0, -speed * dt)
			end
			MA.animate(r, dt, h.now())
			MA.stepFx(dt)
		end
		MA.applyOffline(model, r)
	end
	local function shoot(tag: string)
		local d = h.dump(tag)
		d.cam = { P(EYE), P(mid) }
		d.world = true
		table.insert(out.scenes, d)
		for _, b in h.bursts do
			local c = table.clone(b)
			c.scene = #out.scenes
			table.insert(out.bursts, c)
		end
	end
	run(0.3)
	model:SetAttribute("Charging", id)
	MA.fx({ what = "cv_tele", key = 1, id = id, at = P(at), dir = { 0, 0, -1 }, t = a.t, by = { 0, 0, 0 }, size = def.size })
	run(a.t * 0.8)
	shoot(a.name .. " (" .. a.by .. ", " .. a.shape .. ")")
	run(a.t * 0.2)
	model:SetAttribute("Charging", nil)
	model:SetAttribute("Special", 1)
	if a.go == "leap" or a.go == "stamp" then
		root.CFrame = CF.new(0, up, -far + a.r * 0.35)
	end
	MA.fx({ what = "cv_hit", key = 1, id = id, n = 1, at = P(at), dir = { 0, 0, -1 }, by = { 0, 0, 0 }, size = def.size })
	local go = Attacks.runFor(a)
	run(0.07, if go > 0 then a.len / go else nil)
	shoot("+0.07")
	run(0.17, if go > 0 then a.len / go else nil)
	shoot("+0.24")
	run(2)
	model:Destroy()
	fxHome:Destroy()
end
local dir = "tools/vfx/shots"
if not fs.isDir(dir) then
	fs.writeDir(dir)
end
fs.writeFile(dir .. "/" .. name .. "_dump.json", serde.encode("json", out))
print("wrote " .. dir .. "/" .. name .. "_dump.json (" .. #out.scenes .. " scenes)")
