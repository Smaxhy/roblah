-- which moves still have no play of their own, by group and by shape
local Rig = require("../../tests/scaling_rig")
local rig = Rig.new({ cframe = true })
local A = rig.Abilities
local by, shape, n, all = {}, {}, 0, 0
local list = A.list or A.LIST or A.all or {}
if #list == 0 then for _, ab in A.byId do table.insert(list, ab) end end
local forms = {}
for _, ab in list do
	all += 1
	if not ab.play then
		n += 1
		local g = tostring(ab.group or ab.class) .. " " .. tostring(ab.tree or ab.sub or ab.family or ab.craft or "")
		by[g] = by[g] or {}
		table.insert(by[g], ab.id .. ":" .. tostring(ab.shape) .. ":" .. tostring(ab.slot))
		shape[tostring(ab.shape)] = (shape[tostring(ab.shape)] or 0) + 1
	else
		local f = ab.play .. " " .. tostring(ab.form)
		forms[f] = (forms[f] or 0) + 1
	end
end
print(all, "moves", n, "plain")
local ks = {}
for g in by do table.insert(ks, g) end
table.sort(ks)
for _, g in ks do print(#by[g], g, table.concat(by[g], " ")) end
local fs = {}
for f, c in forms do table.insert(fs, { f, c }) end
table.sort(fs, function(a, b) return a[2] > b[2] end)
local out = {}
for i = 1, 40 do table.insert(out, fs[i][1] .. "=" .. fs[i][2]) end
print(#fs, "forms; fullest:", table.concat(out, ", "))
