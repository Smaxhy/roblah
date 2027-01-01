--[[ THE SYSTEM AND ITS GUARDIANS IN THEIR ACTS (client/Beneath/Anim.at), for a picture: where each joint is.
		lune run tests/system_poses -- out.json design[:form] act,act,..|all [n=6] [rings=calm]
	then: mk_system.py poses out.json out.png [px=190] [view=-35:8] ]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local World = require("./system_world")
local Anim = World.Anim
local args, opt = {}, {}
for _, a in process.args do
	local k, v = string.match(a, "^(%w+)=(.*)$")
	if k then
		opt[k] = v
	elseif a ~= "--" then
		table.insert(args, a)
	end
end
local rows = {}
for _, who in string.split(args[2], ",") do
	local design, form = string.match(who, "^([%w_]+):?(%a*)$")
	local acts = {}
	if args[3] == "all" then
		for _, set in { "all", design } do
			for id in Anim.ACTS[set] or {} do
				table.insert(acts, id)
			end
		end
		table.sort(acts)
	else
		acts = string.split(args[3], ",")
	end
	for _, id in acts do
		local a = Anim.act(design, id)
		local total, hit = Anim.secs(design, id)
		local ks = {}
		local n = tonumber(opt.n or "6") :: number
		if a.loop then
			for i = 0, n - 1 do
				table.insert(ks, i / n)
			end
		else
			-- (the blow, what is right before and after it, and the rest evenly)
			ks = { 0, a.top / total * 0.5, a.top / total, (a.top + hit) / 2 / total, hit / total, (hit + (total - hit) * 0.35) / total, (hit + (total - hit) * 0.7) / total, 1 }
			while #ks > n do
				table.remove(ks, 1)
			end
		end
		local frames = {}
		for _, k in ks do
			local t = 3 + k * total
			local P = Anim.at(design, id, k, { t = t, form = form, rings = opt.rings, aim = World.V3.new(-6, 4, -60), look = World.V3.new(-6, 4, -60), lift = tonumber(opt.lift or "1") })
			table.insert(frames, { name = string.format("%.2f", k * total) .. (if math.abs(k * total - hit) < 1e-3 then " HIT" else ""), joints = World.worlds(design, P) })
		end
		table.insert(rows, { design = design, form = if form == "" then "calm" else form, act = id, frames = frames })
	end
end
fs.writeFile(args[1], serde.encode("json", rows))
print("wrote", args[1], #rows)
