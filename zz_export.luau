local LiveRig = require("./live_rig")
local process, fs, net = require("@lune/process"), require("@lune/fs"), require("@lune/serde")
process.env.LIFESIM_PACK = "BitLeveling"
local env = LiveRig.boot({ players = 1 })
local L, shared = env.Loader, env.shared
local A = L.require(shared.Hunter.Abilities)
local F = L.require(shared.Hunter.SkillFilter)
local W = L.require(shared.Hunter.Weapons)
local Sub = L.require(shared.Hunter.Subclasses)
local MP = A.MovePlay
local out = { moves = {}, plays = {}, paths = {} }
for _, ab in A.list do
	local s = MP.sigOf(ab)
	out.moves[ab.id] = { slot = ab.slot, tier = ab.tier, name = ab.name, class = ab.class, group = ab.group, shape = ab.shape, element = ab.element, family = ab.family, sub = ab.subclass, up = ab.upTier, school = ab.school, art = ab.art, sig = ab.sig, fx = ab.fx, kind = ab.kind, foe = s.foe, own = s.own, b = s.b, form = s.form, timing = s.timing, ask = s.ask, desc = ab.desc, order = ab.order, unlock = tostring(ab.unlock), power = ab.power, mult = ab.mult, buff = ab.buff ~= nil, revive = ab.revive, wlevel = ab.wlevel, allies = ab.allies, monarch = ab.monarch, technique = ab.technique }
end
for id, p in MP.PLAYS do
	local f = {}
	for k, v in p.forms do
		f[k] = { like = v.like or p.like, timing = v.timing or p.timing, ask = v.ask or p.ask, words = v.words }
	end
	out.plays[id] = { name = p.name, dmg = p.dmg, forms = f }
end
local function always(id) return not (id == "@selectedCrown" or string.sub(id,1,7) == "@crown_" or string.sub(id,1,5)=="@sub_") end
for _, c in F.CLASSES do
	local fams = {}
	for _, w in W.list do if w.class == c or w.class == "any" or w.class == nil then fams[w.family] = true end end
	for _, s in Sub.byClass[c] do
		for fam in fams do
			local ids = {}
			for _, ab in F.list(F.context({ class = c, sub = s.id, family = fam, has = always }), A) do table.insert(ids, ab.id) end
			table.insert(out.paths, { class = c, sub = s.id, family = fam, ids = ids })
		end
	end
end
fs.writeFile(process.args[1], net.encode("json", out))
print("paths", #out.paths)
