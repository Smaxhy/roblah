--[[
	THE BIG ORDINARY MOVES (BitLeveling, client, ORIGINAL): what stands in slot R or T, one step below an
	ultimate. client/UltFx draws them the same way, a call, a landing out to the true edge and something
	left behind, but with half the pieces, over in about a second, and never the whole screen dark.

	What sets one apart from another is not its element alone. Every move has a MARK: a figure (what
	stands there), a road (how it goes, if it goes along a line) and an edge (how its rim is drawn),
	taken from how it is played: a cage closes, a banner is planted, a wheel turns, jaws snap. Two moves
	of one class never share a mark in the same element (BigFx.marks; tests/ult_fx_check looks).

		BigFx(kit) -> { call, burst, again, stand, lane, link, wait_, patch, sun, dome, roar, thrown, gate, mark }
		kit: UltFx's own tools (UltFx._kit). The parts are the ones UltFx's own have: it asks for these
		instead when the move isn't an ultimate.

	Nothing on the floor is a filled patch: a danger floor under it can always be read. Nothing stands
	between the camera and you.
]]
local V = Vector3.new
local ZERO, UP = Vector3.zero, V(0, 1, 0)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local pi, sin, cos, abs, max, min, clamp, floor, sqrt = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.clamp, math.floor, math.sqrt
local TAU = 2 * pi

-- ══ which figure, which road, which edge ══
-- [play.form] or a shape: figures (the first is its own; the others are for its cousins), roads, edges
local MARKS: { [string]: { string } } = {
	["anchor.mend"] = { "tower bloom web", "coil", "scallop ring" },
	["anchor.line"] = { "posts cage", "chain thrusts", "teeth beads" },
	["banner.mercy"] = { "flag bloom tower", "steps", "scallop twin" },
	["banner.might"] = { "flag crown star", "steps", "star thorns" },
	["banner.shelter"] = { "flag dome plates", "steps", "ring teeth" },
	["boomerang.wide"] = { "crescent wheel", "slashes coil", "broken thorns" },
	["boomerang.straight"] = { "crescent cross", "slashes frames", "thorns broken" },
	["boomerang.twin"] = { "cross crescent", "slashes zig", "twin thorns" },
	["bounce.ground"] = { "splash star", "zig steps", "beads broken" },
	["bounce.foes"] = { "star eye", "zig chain", "broken beads" },
	["brand.stacks"] = { "eye clock", "chain thrusts", "teeth twin" },
	["brand.doom"] = { "clock eye", "chain frames", "teeth beads" },
	["brand.spreads"] = { "web eye", "zig chain", "beads thorns" },
	["called.bolts"] = { "bolts columns rain", "drops", "star teeth" },
	["called.lines"] = { "columns bolts", "drops furrow steps", "teeth ring" },
	["called.stones"] = { "splash bolts slabs", "steps drops", "broken beads" },
	["charge.quake"] = { "splash slabs star rings", "steps", "broken star teeth" },
	["charge.shot"] = { "star eye", "beam frames thrusts", "ring twin" },
	["charge.cut"] = { "crescent cross", "slashes claws", "thorns broken" },
	["decoy.dummy"] = { "portal pack eye", "frames", "beads broken" },
	["decoy.burst"] = { "star splash", "frames", "star broken" },
	["drain.all"] = { "pull web coil", "chain", "thorns beads" },
	["drain.leash"] = { "web pull", "chain coil", "beads thorns" },
	["echo.chorus"] = { "cross clock rings", "slashes thrusts", "twin beads" },
	["echo.mirror"] = { "cross portal crescent", "slashes frames", "twin broken" },
	["echo.shade"] = { "portal crescent", "slashes", "broken twin" },
	["facing.shot"] = { "eye star", "beam thrusts frames", "teeth twin" },
	["fence.triangle"] = { "posts lattice cage", "fence", "teeth ring beads" },
	["fence.posts"] = { "posts cage", "fence drops steps", "teeth beads" },
	["flow.three"] = { "cross crescent", "slashes claws zig", "broken thorns" },
	["flow.behind"] = { "crescent cross", "claws slashes", "thorns twin" },
	["focus.blade"] = { "crescent cross star", "slashes", "thorns broken" },
	["focus.bolt"] = { "eye bolts star", "beam thrusts", "teeth star" },
	["gates.pair"] = { "portal web eye", "frames", "twin beads" },
	["height.slam"] = { "splash bolts slabs", "steps", "broken star" },
	["height.volley"] = { "rain bolts star", "drops", "beads star teeth" },
	["hook.from"] = { "pull jaws", "chain claws", "thorns teeth" },
	["hook.to"] = { "jaws pull", "chain claws", "teeth thorns" },
	["hush.still"] = { "dome rings lattice portal", "frames", "ring twin beads" },
	["inout.self"] = { "star pull coil", "steps", "star twin" },
	["inout.spot"] = { "pull coil star", "steps", "thorns twin" },
	["lend.spot"] = { "web bloom lattice tower", "coil", "scallop beads twin" },
	["lend.friend"] = { "plates web bloom", "coil chain", "twin scallop" },
	["link.web"] = { "web star", "zig chain", "beads broken" },
	["lives.plates"] = { "plates crown dome", "steps", "ring teeth star" },
	["lives.answer"] = { "coil plates star", "coil", "thorns twin ring" },
	["lob.high"] = { "splash bolts star", "steps", "broken star" },
	["lob.skip"] = { "splash rings", "zig steps", "beads broken" },
	["lob.cluster"] = { "bolts splash rain", "steps drops", "beads star" },
	["loose.out"] = { "wheel star coil crescent", "slashes thrusts", "thorns twin broken" },
	["loose.rain"] = { "rain columns bolts", "drops", "beads scallop star" },
	["loose.one"] = { "bolts eye star", "beam thrusts", "teeth ring" },
	["pack.guard"] = { "pack plates claws", "steps claws", "beads teeth broken" },
	["pack.hunt"] = { "pack claws jaws", "claws steps", "teeth broken" },
	["pack.blast"] = { "pack star splash", "steps", "star broken" },
	["plant.deep"] = { "tower clock bolts", "thrusts beam", "teeth twin" },
	["plant.fan"] = { "star tower crescent", "thrusts claws", "star teeth" },
	["plant.ground"] = { "tower splash columns", "furrow steps", "broken star" },
	["pulse.rings"] = { "rings slabs star columns", "crest", "ring twin star broken" },
	["pulse.columns"] = { "columns steps_ tower rain", "steps drops furrow", "star twin teeth" },
	["ride.wave"] = { "crest rings", "crest ball slashes", "scallop thorns ring" },
	["ride.bull"] = { "jaws claws", "claws ball crest", "teeth broken" },
	["riposte.cut"] = { "cross clock crescent star tower", "slashes", "twin thorns broken teeth" },
	["riposte.store"] = { "clock star plates rings", "slashes", "teeth twin star" },
	["riposte.vanish"] = { "portal cross crescent", "frames slashes", "broken twin" },
	["roller.wheel"] = { "wheel coil", "ball coil", "thorns twin" },
	["roller.tide"] = { "crest rings coil", "crest ball", "scallop thorns twin" },
	["roller.boulder"] = { "splash slabs", "ball furrow", "broken beads" },
	["seize.shield"] = { "cage plates jaws", "chain", "teeth ring twin" },
	["seize.throw"] = { "splash cage", "chain slashes", "broken thorns" },
	["seize.slam"] = { "jaws splash cage", "chain claws", "broken teeth beads" },
	["shatter.march"] = { "slabs splash columns", "furrow steps drops crest", "broken star teeth" },
	["shatter.front"] = { "slabs crest", "crest furrow", "broken beads" },
	["shatter.ring"] = { "slabs star plates posts", "furrow", "star broken teeth" },
	["shell.burst"] = { "dome plates crown star", "steps", "ring star twin" },
	["shell.mend"] = { "bloom dome plates coil", "coil", "scallop ring twin" },
	["skyfall.volley"] = { "rain bolts columns", "drops", "star beads teeth" },
	["skyfall.dive"] = { "splash bolts slabs rings", "steps", "broken star" },
	["split.fork"] = { "star web", "zig beam thrusts", "beads star" },
	["split.burst"] = { "wheel star", "thrusts zig frames", "star thorns beads" },
	["split.behind"] = { "crescent portal", "thrusts slashes", "thorns broken" },
	["stance.blast"] = { "crown star rings", "steps", "star twin" },
	["stance.leech"] = { "pull crown coil swirl", "chain coil", "thorns beads twin" },
	["stance.wave"] = { "swirl crown crest crescent", "slashes crest frames", "scallop thorns broken" },
	["stance.echo"] = { "clock swirl crown cross", "slashes frames", "twin beads broken" },
	["string.cuts"] = { "cross crescent star", "claws slashes", "thorns broken twin" },
	["string.thrusts"] = { "star cross", "thrusts claws zig", "teeth star" },
	["swap.foe"] = { "portal pull", "frames zig", "twin beads" },
	["sweep.wheel"] = { "wheel coil", "beam coil slashes chain thrusts", "thorns twin beads" },
	["sweep.breath"] = { "crest horn", "crest", "broken scallop" },
	["sweep.beam"] = { "star wheel", "beam coil frames thrusts", "ring twin" },
	["tether.pair"] = { "web cage", "chain coil", "beads teeth" },
	["tether.leash"] = { "cage posts web", "chain coil", "teeth beads ring" },
	["tether.drag"] = { "pull cage", "chain", "thorns teeth" },
	["trail.fire"] = { "swirl crown", "furrow", "broken beads" },
	["trail.seeds"] = { "bloom swirl", "furrow", "scallop beads" },
	["trap.snare"] = { "jaws lattice cage", "chain", "teeth beads broken" },
	["trap.row"] = { "lattice jaws posts", "fence", "teeth beads twin" },
	["trap.foot"] = { "jaws cage", "chain", "teeth broken" },
	["turret.lantern"] = { "tower clock web", "coil", "scallop ring beads" },
	["turret.bolt"] = { "tower eye star", "thrusts", "teeth twin" },
	["turret.spray"] = { "tower wheel", "thrusts", "beads thorns" },
	["veil.smoke"] = { "portal swirl coil jaws", "frames", "broken beads twin" },
	["vow.stand"] = { "crown plates flag", "steps", "teeth star ring" },
	["vow.blood"] = { "crown swirl jaws", "coil", "thorns teeth broken" },
	-- (what the Monarchs' own do)
	["reign_anvil.quake"] = { "splash", "furrow", "star" }, ["reign_anvil.chains"] = { "cage", "chain", "beads" }, ["reign_anvil.unbending"] = { "plates", "steps", "star" },
	["reign_bastion.halo"] = { "crown", "steps", "twin" }, ["reign_bastion.chains"] = { "cage", "chain", "teeth" }, ["reign_bastion.roof"] = { "dome", "steps", "star" },
	["reign_bloom.grove"] = { "tower", "coil", "scallop" }, ["reign_bloom.bound"] = { "cage", "coil", "scallop" }, ["reign_bloom.bark"] = { "plates", "coil", "scallop" },
	["reign_choir.chorus"] = { "rings", "frames", "twin" }, ["reign_choir.chord"] = { "web", "frames", "twin" }, ["reign_choir.heroes"] = { "flag", "frames", "star" },
	["reign_codex.volley"] = { "rain", "frames", "star" }, ["reign_codex.seal"] = { "lattice", "frames", "twin" }, ["reign_codex.margin"] = { "dome", "frames", "beads" },
	["reign_dawn.beams"] = { "columns", "drops", "star" }, ["reign_dawn.chains"] = { "cage", "chain", "twin" }, ["reign_dawn.halo"] = { "crown", "steps", "star" },
	["reign_edges.prison"] = { "cage", "drops", "star" }, ["reign_edges.bow"] = { "crown", "drops", "teeth" },
	["reign_grave.procession"] = { "pack", "steps", "thorns" }, ["reign_grave.bell"] = { "rings", "frames", "ring" }, ["reign_grave.shroud"] = { "swirl", "coil", "broken" },
	["point.one"] = { "thrusts web", "chain", "thorns beads" }, ["point.rush"] = { "pack jaws", "steps", "teeth" }, ["corpse.burst"] = { "splash bolts", "furrow", "thorns broken" }, ["corpse.drink"] = { "pull web", "coil", "beads" },
	["bones.wall"] = { "posts", "fence", "thorns" }, ["bones.hands"] = { "jaws lattice", "chain", "teeth" }, ["bones.cage"] = { "cage jaws", "fence", "thorns" }, ["bones.coat"] = { "plates crown", "coil", "thorns" },
	["bones.hand"] = { "splash slabs", "furrow", "teeth broken" }, ["bones.gate"] = { "portal pack", "furrow", "thorns" }, ["wake.all"] = { "posts columns", "furrow", "thorns" }, ["wake.stand"] = { "posts pack", "furrow", "thorns teeth" },
	["reign_furnace.embers"] = { "bolts", "drops", "star" }, ["reign_furnace.cage"] = { "cage", "fence", "star" }, ["reign_furnace.heart"] = { "tower", "furrow", "thorns" },
	["reign_horizon.rain"] = { "rain", "drops", "teeth" }, ["reign_horizon.pin"] = { "bolts", "thrusts", "teeth" }, ["reign_horizon.eye"] = { "eye", "beam", "twin" },
	["reign_host.horn"] = { "horn", "crest", "teeth" }, ["reign_host.line"] = { "pack", "fence", "teeth" }, ["reign_host.banner"] = { "flag", "steps", "thorns" },
	["reign_mountain.range"] = { "slabs", "furrow", "broken" }, ["reign_mountain.shackles"] = { "cage", "chain", "broken" }, ["reign_mountain.throne"] = { "crown", "steps", "broken" },
	["reign_sky.spiral"] = { "coil", "coil", "thorns" }, ["reign_sky.bonds"] = { "cage", "coil", "thorns" }, ["reign_sky.tailwind"] = { "swirl", "slashes", "thorns" },
	["reign_storm.heads"] = { "rain", "drops", "thorns" }, ["reign_storm.pole"] = { "tower", "zig", "star" }, ["reign_storm.coil"] = { "coil", "coil", "star" },
	["reign_tide.maelstrom"] = { "pull", "crest", "scallop" }, ["reign_tide.prison"] = { "coil", "crest", "scallop" }, ["reign_tide.dome"] = { "dome", "crest", "scallop" },
	["reign_veil.hush"] = { "portal", "frames", "beads" }, ["reign_veil.gag"] = { "jaws", "chain", "beads" }, ["reign_veil.unseen"] = { "swirl", "frames", "broken" },
	["reign_venoms.garden"] = { "lattice", "furrow", "beads" }, ["reign_venoms.coils"] = { "coil", "coil", "scallop" }, ["reign_venoms.blood"] = { "crown", "coil", "thorns" },
	["reign_wilds.prey"] = { "claws", "claws", "teeth" }, ["reign_wilds.roar"] = { "horn", "crest", "thorns" }, ["reign_wilds.beast"] = { "crown", "claws", "broken" },
	["reign_winter.whiteout"] = { "rain", "crest", "star" }, ["reign_winter.coffin"] = { "cage", "furrow", "star" }, ["reign_winter.mantle"] = { "crown", "furrow", "star" },
	-- (and those with no play of their own, by their shape)
	slash = { "crescent cross", "slashes", "thorns broken twin" }, cone = { "crest horn", "crest", "broken scallop" },
	nova = { "star rings splash", "steps", "star twin broken" }, shockwave = { "rings splash slabs", "crest", "ring broken twin" }, eruption = { "splash columns bolts", "furrow", "star broken teeth" },
	cataclysm = { "bolts splash", "furrow", "broken star" }, meteor = { "splash bolts", "furrow", "broken star" }, smite = { "bolts columns", "drops", "star teeth" },
	implode = { "pull web", "chain", "thorns twin" }, pillar = { "tower columns", "drops", "ring star" }, leap = { "splash slabs", "steps", "broken star" }, bind = { "cage jaws", "chain", "teeth beads" },
	orbit = { "wheel coil crescent", "coil", "thorns twin broken" }, field = { "lattice columns swirl", "furrow", "beads ring scallop" }, storm = { "coil rain wheel", "coil", "thorns beads" }, rain = { "rain bolts", "drops", "beads star" },
	wall = { "posts plates", "fence steps", "teeth ring" },
	dome = { "dome plates", "steps", "ring twin" }, ward = { "plates crown dome", "steps", "teeth star ring" },
	aura = { "crown swirl star", "coil", "star thorns" }, haste = { "swirl crown wheel", "slashes", "thorns broken" },
	renew = { "bloom tower coil", "coil", "scallop ring" }, cleanse = { "rings bloom tower", "coil", "scallop twin" }, motes = { "bloom web columns", "coil", "scallop beads" }, revive = { "tower bloom", "coil", "scallop star" },
	taunt = { "horn rings eye", "crest", "teeth twin thorns" }, legion = { "pack claws plates", "steps", "teeth beads broken" },
	lance = { "star eye", "beam thrusts coil", "ring teeth" }, wave = { "crest rings", "crest slashes", "scallop broken" }, spikes = { "slabs columns", "furrow steps", "teeth star" },
	dash = { "crescent star", "claws slashes zig", "thorns broken" }, blink = { "portal star", "frames zig", "twin broken" }, chain = { "web star", "zig chain", "beads star" },
	strike = { "cross star crescent", "thrusts slashes", "thorns star broken" }, volley = { "rain star", "drops thrusts", "beads star" }, projectile = { "star splash eye", "beam thrusts", "star ring teeth" },
}
-- (when a class has used up what is its own)
local MORE = { "star", "rings", "splash", "crescent", "cross", "coil", "slabs", "crown", "columns", "posts", "plates", "web", "eye", "clock", "wheel", "tower" }
local EDGES = { "ring", "twin", "broken", "teeth", "scallop", "star", "thorns", "beads" }

return function(K: any): any
	local X, Fx, H = K.X, K.Fx, K.H
	local line, hoop, solid, fill, stroke, num = K.line, K.hoop, K.solid, K.fill, K.stroke, K.num
	local out3, round, flat, side, MOTIF, LAY, tell, feet = K.out3, K.round, K.flat, K.side, K.MOTIF, K.LAY, K.tell, K.feet
	local B: any = {}

	-- ══ whose mark is whose ══
	local function words(s: string): { string }
		return string.split(s, " ")
	end
	local function keyOf(ab: any): any
		return (ab.play and MARKS[tostring(ab.play) .. "." .. tostring(ab.form)]) or MARKS[ab.shape or ""] or MARKS[ab.kind or ""] or MARKS.nova
	end
	-- (a class's moves are one crowd; a move anyone can learn is among those of its weapon or its school)
	function B.crowd(ab: any): string
		return if ab.class ~= "any" then tostring(ab.class) else "any " .. tostring(ab.family or ab.group or ab.school or ab.element)
	end
	local ROADS = { beam = true, dash = true, chain = true, projectile = true }
	local ON_ROAD = { ride = true, roller = true, sweep = true, called = true, charge = true, split = true, bounce = true, boomerang = true, hook = true, flow = true, string = true, fence = true, shatter = true, facing = true, tether = true, link = true }
	function B.road(ab: any): boolean
		return if ab.play then ON_ROAD[ab.play] == true and (ab.width ~= nil or ROADS[ab.kind] == true or ab.shape == "wall") else ROADS[ab.kind] == true or ab.shape == "wall"
	end
	local marks: { [string]: any }? = nil
	local function makeMarks(): { [string]: any }
		local out, crowds = {}, {}
		for _, ab in K.Abilities.byId do
			if ab.slot == "R" or ab.slot == "T" then
				local c = B.crowd(ab)
				crowds[c] = crowds[c] or {}
				table.insert(crowds[c], ab)
			end
		end
		for _, list in crowds do
			-- (those with only one figure that is theirs choose first, then the ones learnt first)
			local choice: { [any]: number } = {}
			for _, ab in list do
				choice[ab] = #words(keyOf(ab)[if B.road(ab) then 2 else 1])
			end
			table.sort(list, function(a, b)
				if choice[a] ~= choice[b] and min(choice[a], choice[b]) == 1 then
					return choice[a] < choice[b]
				end
				if (a.tier or 0) ~= (b.tier or 0) then
					return (a.tier or 0) < (b.tier or 0)
				end
				return a.id < b.id
			end)
			local used, times, beside = {}, {}, {}
			for _, ab in list do
				local row = keyOf(ab)
				local figs, roads, edges = words(row[1]), words(row[2]), words(row[3])
				local road = B.road(ab)
				local el = tostring(ab.element)
				local first = if road then roads else figs
				local best, bestAt: any = nil, 1e9
				-- (the one least seen in this crowd: first this figure in this element, then this figure at all,
				-- then this rim)
				for pass = 1, 2 do
					for i, f in if pass == 1 then first elseif road then { "beam", "slashes", "coil", "thrusts", "frames", "claws", "zig", "steps" } else MORE do
						for j, e in if pass == 1 then edges else EDGES do
							if not used[el .. f .. e] then
								local at = (times[el .. f] or 0) * 45 + (times[f] or 0) * 4 + (times[f .. e] or 0) * 9 + i * 6 + j + pass * 60
								if at < bestAt then
									best, bestAt = { f, e }, at
								end
							end
						end
					end
				end
				best = best or { first[1], edges[1] }
				local f, e = best[1], best[2]
				local n = times[f] or 0
				-- (and of the other kind, for the beats that show it: the one least seen here)
				local other, least = "", 1e9
				for i, g in if road then figs else roads do
					local at = ((times[el .. g] or 0) + (beside[el .. g] or 0)) * 10 + ((times[g] or 0) + (beside[g] or 0)) * 2 + i
					if at < least then
						other, least = g, at
					end
				end
				local m = {
					road = if road then f else other, fig = if road then other else f,
					edge = e, v = n % 4, own = f, el = el,
				}
				used[el .. f .. e] = true
				times[el .. f] = (times[el .. f] or 0) + 1
				times[f] = n + 1
				times[f .. e] = (times[f .. e] or 0) + 1
				beside[el .. other] = (beside[el .. other] or 0) + 1
				beside[other] = (beside[other] or 0) + 1
				out[ab.id] = m
			end
		end
		return out
	end
	function B.marks(): { [string]: any }
		local m = marks or makeMarks()
		marks = m
		return m
	end
	function B.mark(ab: any): any
		return B.marks()[tostring(ab.id)] or { road = "beam", fig = "star", edge = "ring", v = 0, own = "star", el = tostring(ab.element) }
	end

	-- (what any class can learn: each class that casts it has a form of its own of the same figure)
	local HANDS = { fighter = 0, mage = 1, assassin = 2, tanker = 3, healer = 4, ranger = 5 }
	local theirs: { [string]: any } = {}
	-- (only the cast itself says the class: what follows it is by the same hand)
	local hands: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
	local function markOf(I: any): any
		local ab, m = I.def, B.mark(I.def)
		local hand: number? = HANDS[tostring(I.class)]
		if I.model then
			if hand then
				hands[I.model] = hand
			else
				hand = hands[I.model]
			end
		end
		if ab.class ~= "any" or not hand then
			return m
		end
		local key = tostring(ab.id) .. hand
		local t = theirs[key]
		if not t then
			t = table.clone(m)
			t.v = (m.v + hand) % 4
			t.edge = EDGES[((table.find(EDGES, m.edge) or 1) - 1 + hand) % #EDGES + 1]
			theirs[key] = t
		end
		return t
	end
	B.markOf = markOf

	-- ══ strokes ══
	local FALL = { { 0, 0.7 }, { 0.1, 1 }, { 0.55, 0.9 }, { 1, 0 } }
	local HOLD = { { 0, 0 }, { 0.12, 1 }, { 0.75, 0.9 }, { 1, 0 } }
	-- a ribbon from a to b that bows `high` studs the way `way` points. a, b: places, or fn(k, t)
	local function bow(S: any, a: any, b: any, way: Vector3, high: number, w0: number, w1: number, o: any): boolean
		local grow, slim = o.grow or 0.12, o.slim or 0.45
		o.a = o.a or FALL
		o.le = o.le or 0.28
		o.b = o.b or 2.1
		o.c0 = o.c0 or S.P.hue
		o.c1 = o.c1 or S.P.hot
		o.f = function(k: number, t: number)
			local g = out3(t / grow)
			if g < 0.02 then
				return nil
			end
			local p: Vector3 = if type(a) == "function" then a(k, t) else a
			local q: Vector3 = if type(b) == "function" then b(k, t) else b
			local e = p:Lerp(q, g)
			local d, h = (e - p) / 3, way * high * g * 4 / 3
			local s = 1 - k * slim
			return p, e, w0 * s, w1 * s, d + h, d - h, (d + h).Magnitude
		end
		return line(S, o)
	end
	-- a straight one, thin
	local function stick(S: any, a: any, b: any, w0: number, w1: number, o: any): boolean
		o.segs = 1
		return bow(S, a, b, UP, 0, min(w0, 0.95), min(w1, 0.95), o)
	end
	local function ringY(S: any, at: any, r: any, w: number, o: any)
		o.at, o.r, o.w = at, r, w
		o.n = o.n or 5
		o.least = o.least or 3
		o.c0 = o.c0 or S.P.hue
		o.c1 = o.c1 or S.P.hot
		o.le = o.le or 0.3
		o.b = o.b or 2.1
		o.a = o.a or FALL
		hoop(S, o)
	end

	-- ══ the rim: always at the true edge, each kind in its own hand ══
	-- EDGE[name](S, at, R, life, o): o.a its strength, o.run how long it takes to get there, o.still (it stands)
	local EDGE: { [string]: (any, Vector3, any, number, any) -> () } = {}
	local function thick(R: number): number
		return clamp(0.3 + R * 0.014, 0.36, 0.8)
	end
	function EDGE.ring(S, at, r, life, o)
		hoop(S, { at = at, r = r, w = o.w, n = 6, life = life, a = o.a, c0 = S.P.hot, c1 = S.P.hue, le = 0.3, b = 2.2 })
	end
	function EDGE.twin(S, at, r, life, o)
		hoop(S, { at = at, r = r, w = o.w * 0.8, n = 5, life = life, a = o.a, c0 = S.P.hot, c1 = S.P.hue, le = 0.3, b = 2.2 })
		hoop(S, { at = at, r = function(k, t)
			return r(k, t) * 0.88
		end, w = o.w * 0.6, n = 5, least = 0, life = life, a = o.a, spin = 0.6, span = 0.8, c0 = S.P.hue, c1 = S.P.accent, le = 0.3, b = 2 })
	end
	function EDGE.broken(S, at, r, life, o)
		hoop(S, { at = at, r = r, w = o.w * 1.35, n = 6 + S.num % 3, thin = true, span = 0.72, spin = if o.still then 0.3 else 1.1, life = life, a = o.a, c0 = S.P.hue, c1 = S.P.hot, le = 0.28, b = 2.2 })
	end
	function EDGE.beads(S, at, r, life, o)
		hoop(S, { at = at, r = r, w = o.w * 1.5, n = 12, least = 4, span = 0.4, spin = if o.still then 0.25 else -0.9, life = life, a = o.a, c0 = S.P.hot, c1 = S.P.hue, le = 0.32, b = 2.3 })
	end
	function EDGE.teeth(S, at, r, life, o)
		hoop(S, { at = at, r = r, w = o.w * 0.7, n = 4, life = life, a = o.a, c0 = S.P.hue, c1 = S.P.hot, le = 0.3, b = 2 })
		local n = num(S, 10, 2)
		for i = 1, n do
			local d = S.way(i / n * TAU + S.num)
			line(S, { life = life, segs = 1, a = o.a, c0 = S.P.hot, c1 = S.P.hue, le = 0.3, b = 2.2, f = function(k, t)
				local far = r(k, t)
				return at + d * far, at + d * far * 0.84, 0.8, 0.05
			end })
		end
	end
	function EDGE.star(S, at, r, life, o)
		local n = num(S, 14, 6)
		n -= n % 2
		n = max(4, n)
		for i = 1, n do
			local a0, a1 = (i - 1) / n * TAU, i / n * TAU
			local f0, f1 = if i % 2 == 1 then 1 else 0.82, if i % 2 == 1 then 0.82 else 1
			line(S, { life = life, segs = 1, a = o.a, c0 = S.P.hot, c1 = S.P.hue, le = 0.3, b = 2.2, f = function(k, t)
				local far = r(k, t)
				return at + S.way(a0) * far * f0, at + S.way(a1) * far * f1, o.w, o.w
			end })
		end
	end
	function EDGE.scallop(S, at, r, life, o)
		local n = num(S, 9, 4)
		for i = 1, n do
			local a0, a1 = (i - 1) / n * TAU, i / n * TAU
			-- (its belly touches the true edge)
			line(S, { life = life, a = o.a, c0 = S.P.hue, c1 = S.P.hot, le = 0.28, b = 2.1, f = function(k, t)
				local far = r(k, t)
				local p, q = at + S.way(a0) * far * 0.86, at + S.way(a1) * far * 0.86
				local h = (at + S.way((a0 + a1) / 2) * far - (p + q) / 2) * 4 / 3
				local d = (q - p) / 3
				return p, q, o.w * 0.35, o.w * 1.2, d + h, d - h, (d + h).Magnitude
			end })
		end
	end
	function EDGE.thorns(S, at, r, life, o)
		local n = num(S, 9, 4)
		local s = if S.num % 2 == 0 then 1 else -1
		for i = 1, n do
			local a = i / n * TAU
			local wide = TAU / n * 1.15 * s
			line(S, { life = life, a = o.a, c0 = S.P.hue, c1 = S.P.hot, le = 0.28, b = 2.2, f = function(k, t)
				local far = r(k, t)
				local turn = if S.arc then 0 else t * (if o.still then 0.25 else 0.9) * s
				local p, q = at + S.way(a + turn) * far * 0.76, at + S.way(a + turn + wide) * far
				local d0 = side(S.way(a + turn)) * s + S.way(a + turn) * 0.7
				local d1 = side(S.way(a + turn + wide)) * s + S.way(a + turn + wide) * 0.15
				return p, q, 0.05, o.w * 1.7, d0, d1, (q - p).Magnitude * 0.36
			end })
		end
	end
	local function edge(S: any, name: string, at: Vector3, R: number, life: number, opts: any?)
		local o: any = opts or {}
		local run = o.run or clamp(0.14 + R * 0.005, 0.15, 0.4)
		local g = at + UP * 0.14
		o.w = thick(R) * (o.k or 1)
		o.a = o.a or { { 0, 0.6 }, { 0.12, 1 }, { 0.6, 0.85 }, { 1, 0 } }
		local function r(_: number, t: number): number
			return R * 0.99 * (0.15 + 0.85 * out3(t / run))
		end
		EDGE[name](S, g, r, life, o)
		if o.light then
			return
		end
		-- (a dark band under it: that is what shows on a pale floor)
		hoop(S, { at = g - UP * 0.04, r = function(k, t)
			return r(k, t) * 0.97
		end, w = clamp(R * 0.06, 0.9, 2.2), n = 5, least = 0, soft = true, span = 1.1, life = life, a = if o.still then { { 0, 0 }, { 0.1, 0.4 }, { 0.9, 0.35 }, { 1, 0 } } else { { 0, 0.3 }, { 0.2, 0.6 }, { 1, 0 } }, c0 = S.P.deep, le = 0, b = 1 })
	end

	-- ══ the figures ══
	-- DISC[name](S, at, R, T, life, v): T how high, v 0 to 3 (which cousin). S.hollow: somebody stands there
	local DISC: { [string]: (any, Vector3, number, number, number, number) -> () } = {}
	local function inner(S: any, R: number): number
		return if S.hollow then clamp(R * 0.3, 3.6, 8) else 0
	end
	-- thrown up and out from the middle, like a stone into water
	function DISC.splash(S, at, R, T, life, v)
		local P, r0 = S.P, max(inner(S, R), R * 0.1)
		local n = num(S, 8 + v % 3 * 2, 4)
		for i = 1, n do
			local d = S.way(i / n * TAU + v * 0.3)
			local long = if i % 2 == 0 then 1 else 0.62
			local lean = if v >= 2 then side(d) * 0.5 else ZERO
			local foot = at + d * r0
			line(S, { t0 = i % 2 * 0.03, life = life * 0.85, le = 0.25, b = 2, c0 = P.hue, c1 = P.hot, a = FALL, f = function(k, t)
				local g = out3(t / 0.16)
				local tip = foot + (d + lean) * R * 0.5 * long * g + UP * T * (1.25 - 0.5 * long) * g * (1 - k * k * 0.9)
				return foot, tip, clamp(R * 0.09, 0.7, 2.4) * (1 - k * 0.6), 0.04, UP + d * 0.25, d + lean - UP * (0.2 + k), (tip - foot).Magnitude * 0.36
			end })
		end
	end
	-- rings of it, one after another
	function DISC.rings(S, at, R, T, life, v)
		local P, r0 = S.P, inner(S, R)
		local n = num(S, 3, 1)
		for i = 1, n do
			local q = i / n
			ringY(S, function(k: number)
				return at + UP * (0.4 + (if v % 2 == 0 then T * 0.5 * (1 - q * 0.8) else T * 0.55 * q) * sin(clamp(k * 1.2, 0, 1) * pi * 0.5))
			end, function(k: number)
				return max(r0, 1) + (R * 0.96 - max(r0, 1)) * (if v >= 2 then q else out3(k * 1.1) * (0.55 + 0.45 * q))
			end, clamp(R * 0.045, 0.5, 0.95), { n = 5, t0 = (i - 1) * 0.1, life = life * 0.75, thin = v % 2 == 1, span = if v % 2 == 1 then 0.8 else 1.02, spin = if v % 2 == 1 then 1.6 else 0, c0 = if i % 2 == 0 then P.accent else P.hue, c1 = P.hot })
		end
	end
	-- columns that stand up round it, one after another
	function DISC.columns(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 6 + v % 2 * 2, 3)
		for i = 1, n do
			local a = i / n * TAU + v
			local far = R * (if v >= 2 then 0.35 + 0.5 * (i % 2) else 0.7)
			local foot = at + S.way(a) * far
			local h = T * (1.1 + 0.4 * (i % 2))
			local w = clamp(R * 0.12, 1, 2.8)
			local t0 = (i - 1) / n * 0.28
			line(S, { t0 = t0, life = life * 0.8, soft = true, le = 0.16, b = 1.8, c0 = P.hue:Lerp(P.deep, 0.3), c1 = P.hot, a = HOLD, f = function(k, t)
				return foot - UP * h * 0.18, foot + UP * h * 1.2 * out3(t / 0.12), w * 1.6 * (1 - k * 0.5), w * (1 - k * 0.5)
			end })
			stick(S, foot, foot + UP * h, 0.5, 0.05, { t0 = t0, life = life * 0.6, le = 0.6, b = 3, c0 = P.hot })
		end
	end
	-- great crescents swept round
	function DISC.crescent(S, at, R, T, life, v)
		local P = S.P
		local r0 = max(inner(S, R) + 1, R * 0.62)
		local mid = math.atan2(S.dir.Z, S.dir.X)
		local n = num(S, 3, 2)
		for i = 1, n do
			local s = if (i + v) % 2 == 0 then 1 else -1
			local half = if S.arc then S.arc * 0.95 else 1.25 + v * 0.12
			local from = mid + (if S.arc then 0 else (i - 1) * (if v >= 2 then TAU / n else 0.5) * s)
			local r = (r0 + (R * 0.93 - r0) * (i / n))
			local y = 0.7 + (i - 1) * T * 0.2 + v % 2 * 0.4
			local t0 = (i - 1) * 0.07
			for j = 1, if S.tier == "low" then 1 else 2 do
				-- (its edge, and the light behind it: thin where it began)
				local out = if j == 1 then 1 else 0.8
				line(S, { t0 = t0, life = life * (0.75 - j * 0.12), segs = 12, le = if j == 1 then 0.45 else 0.2, b = if j == 1 then 2.8 else 1.7, c0 = if j == 1 then P.hot else P.hue, c1 = if j == 1 then P.hot else P.hue, a = FALL, f = function(k, t)
					local g = out3(t / 0.13)
					local a1 = from + s * half * (2 * g - 1)
					local a0 = from - s * half * (1 - k * 0.7)
					local span = abs(a1 - a0)
					if span < 0.05 then
						return nil
					end
					local w = if j == 1 then 0.9 else clamp(R * 0.16, 1, 3.6)
					local p, q = at + round(a0) * r * out + UP * y, at + round(a1) * r * out + UP * (y + T * 0.18)
					return p, q, 0.04, w * (1 - k * 0.6), side(round(a0)) * s, side(round(a1)) * s + UP * 0.1, 4 / 3 * math.tan(min(span, 2.6) / 4) * r * out
				end })
			end
		end
	end
	-- cuts that cross
	function DISC.cross(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 3 + v % 2, 2)
		local mid = if S.arc then at + S.dir * R * 0.5 else at
		local L = if S.arc then R * 0.5 else R * 0.92
		for i = 1, n do
			local d = round(i / n * pi + v * 0.5)
			local t0 = (i - 1) * 0.06
			local tilt = if v >= 2 then T * 0.5 * (if i % 2 == 0 then 1 else -1) else 0
			local y = 1 + T * 0.16 + (if S.hollow then 1 else 0)
			bow(S, mid - d * L + UP * max(0.4, y - tilt * 0.5), mid + d * L + UP * max(0.4, y + tilt), UP, T * 0.34, 0.05, clamp(R * 0.08, 0.8, 2), { t0 = t0, life = life * 0.55, grow = 0.08, slim = 0.85, le = 0.4, b = 2.7, c0 = P.hue, c1 = P.hot })
			stroke(S, mid - d * L * 0.95 + UP * 0.13, mid + d * L * 0.95 + UP * 0.13, 0.75, 0.12, { t0 = t0 + 0.03, life = life, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.4), grow = 0.07, bow = 0.05, a = { { 0, 0.85 }, { 0.75, 0.75 }, { 1, 0 } } })
		end
	end
	-- a wheel of bent arms, turning
	function DISC.wheel(S, at, R, T, life, v)
		local P = S.P
		local arms = max(3, num(S, 5 + v % 3, 3))
		local s = if v % 2 == 0 then 1 else -1
		local r0 = max(inner(S, R), R * 0.12)
		for i = 1, arms do
			for j = 1, if S.tier == "low" then 1 else 2 do
				line(S, { life = life * 0.95, le = if j == 1 then 0.25 else 0.45, b = if j == 1 then 1.9 else 2.8, c0 = if j == 1 then P.hue else P.accent, c1 = P.hot, a = HOLD, f = function(k, t)
					local g = out3(t / 0.16)
					local a = i / arms * TAU + s * (t * 5.2 - k * k * 1.4) - (j - 1) * 0.14 * s
					local bend = 0.75 * s
					local p, q = at + round(a) * r0 + UP * 0.6, at + round(a - bend) * R * 0.94 * g + UP * (0.8 + T * 0.12)
					return p, q, if j == 1 then 0.3 else 0.05, if j == 1 then clamp(R * 0.1, 0.8, 2.6) * (1 - k * 0.5) else 0.6, round(a), round(a - bend) - side(round(a - bend)) * s * 0.9, (q - p).Magnitude * 0.36
				end })
			end
		end
	end
	-- bars that come up round it and close over the top
	function DISC.cage(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 9 + v % 2 * 3, 4)
		local top = at + UP * T * 1.35
		local far = min(R * 0.72, max(4.5, T * 0.9))
		for i = 1, n do
			local a = i / n * TAU
			local d = round(a)
			local meet = top + round(a + (if v >= 2 then 2.2 else 0)) * far * (if v % 2 == 0 then 0.1 else 0.42)
			local foot = at + d * far
			line(S, { t0 = i % 3 * 0.03, life = life, segs = 10, le = 0.22, b = 2, c0 = P.hue:Lerp(P.deep, 0.3), c1 = P.hot, a = HOLD, f = function(_, t)
				local g = out3(t / 0.2)
				local e = foot:Lerp(meet, g)
				return foot, e, 0.95, 0.3, UP + d * 0.35, if v >= 2 then (meet - foot).Unit else -d + UP * 0.25, (e - foot).Magnitude * 0.42
			end })
		end
		ringY(S, at + UP * T * 0.72, function(_: number, t: number)
			return far * 1.04 * out3((t - 0.1) / 0.16)
		end, 0.6, { n = 4, life = life, t0 = 0.05, a = HOLD, spin = 0.8, c0 = P.accent, c1 = P.hot })
	end
	-- ribs that close over
	function DISC.dome(S, at, R, T, life, v)
		local P = S.P
		local high = clamp(R * 0.62, 5, 16)
		local n = num(S, 7 + v % 3, 4)
		for i = 1, n do
			local d = round(i / n * TAU + v * 0.2)
			line(S, { t0 = i % 2 * 0.05, life = life, segs = 12, le = 0.28, b = 2.1, c0 = P.hue, c1 = P.hot, a = HOLD, f = function(_, t)
				local g = out3(t / 0.3)
				local foot = at + d * R * 0.96
				local e = foot:Lerp(at + UP * high + (if v >= 2 then side(d) * R * 0.3 else ZERO), g)
				return foot, e, 0.7, 0.12, UP, -d, 0.55 * (high + R) * 0.5 * g
			end })
		end
		local q = if v % 2 == 0 then 0.36 else 0.62
		ringY(S, at + UP * high * sin(q * pi / 2), R * 0.95 * cos(q * pi / 2), 0.5, { n = 5, t0 = 0.12, life = life - 0.12, a = HOLD, open = 0.3, spin = 0.5, span = if v % 2 == 0 then 1.02 else 0.7, c0 = P.hot, c1 = P.hue })
	end
	-- shields stood on end round them: each two bent sides that meet in a point
	function DISC.plates(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 6 + v % 2, 3)
		local r = if S.hollow then clamp(R * 0.7, 4.4, 11) else R * 0.7
		local h = clamp(T * 0.8, 3.6, 7)
		for i = 1, n do
			local a = i / n * TAU + v * 0.4
			for s = -1, 1, 2 do
				line(S, { t0 = i / n * 0.14, life = life, le = 0.25, b = 2, c0 = P.hue:Lerp(P.deep, 0.25), c1 = P.hot, a = HOLD, f = function(k, t)
					local turn = a + (if v >= 2 then t * 0.9 else 0)
					local d = round(turn)
					local mid = at + d * r * (1 + 0.1 * k) + UP * (0.3 + 0.5 * v % 2)
					local g = out3(t / 0.16)
					local wide = side(d) * s * h * 0.34
					return mid, mid + UP * h * g, 0.12, 0.9, wide * 2.2 + UP * h * 0.4, -wide * 1.5 + UP * h * 0.35, h * 0.42 * g
				end })
			end
			if S.tier == "high" then
				stick(S, function(_: number, t: number)
					return at + round(a + (if v >= 2 then t * 0.9 else 0)) * r + UP * 0.9
				end, function(_: number, t: number)
					return at + round(a + (if v >= 2 then t * 0.9 else 0)) * r + UP * h * 0.86
				end, 0.34, 0.1, { t0 = i / n * 0.14 + 0.08, life = life - 0.1, a = HOLD, c0 = P.hot, le = 0.4 })
			end
		end
	end
	-- a pole and its cloth, and what it shines
	function DISC.flag(S, at, R, T, life, v)
		local P = S.P
		local foot = at + (if S.hollow then side(S.dir) * (if v % 2 == 0 then 4.4 else -4.4) - S.dir * 0.5 else ZERO)
		local h = clamp(T * 1.25, 7, 14)
		local s = if v % 2 == 0 then 1 else -1
		stick(S, foot, foot + UP * h, 0.55, 0.32, { life = life, a = HOLD, le = 0.05, b = 1.2, c0 = P.dark:Lerp(P.hue, 0.25), c1 = P.hot, grow = 0.1, slim = 0 })
		for i = 1, num(S, 4, 2) do
			local y = h * (0.97 - (i - 1) * 0.12)
			local long = h * (0.62 - (if v >= 2 then abs(i - 2.5) * 0.09 else (i - 1) * 0.07))
			line(S, { t0 = 0.06, life = life - 0.06, le = 0.12, b = 1.6, segs = 10, c0 = if i % 2 == 0 then P.accent else P.hue, c1 = P.hot, a = HOLD, f = function(_, t)
				local g = out3(t / 0.2)
				local wave = UP * sin(t * 9 - i * 0.5) * 0.9 + S.dir * cos(t * 7) * 0.5
				local p = foot + UP * y
				local q = p + side(S.dir) * s * long * g + wave * 0.5
				return p, q, h * 0.12, 0.3, side(S.dir) * s + wave, side(S.dir) * s - wave, long * 0.36 * g
			end })
		end
		local n = num(S, 9, 3)
		for i = 1, n do
			local d = S.way(i / n * TAU + 0.2)
			stroke(S, at + d * max(inner(S, R), R * 0.2) + UP * 0.13, at + d * R * (if i % 2 == 0 then 0.94 else 0.66) + UP * 0.13, 0.7, 0.05, { t0 = 0.1, life = life * 0.8, le = 0.28, b = 2, c0 = P.hot, c1 = P.hue, grow = 0.18 })
		end
	end
	-- everything is drawn in: arms that wind from the rim to the middle
	function DISC.pull(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 9 + v % 2 * 2, 4)
		local s = if v % 2 == 0 then 1 else -1
		local r0 = max(inner(S, R), 1)
		for i = 1, n do
			local a = i / n * TAU + v * 0.2
			line(S, { t0 = i % 3 * 0.07, life = life * 0.75, le = 0.26, b = 2.1, c0 = P.hue, c1 = P.hot, a = { { 0, 0 }, { 0.15, 1 }, { 0.8, 0.9 }, { 1, 0 } }, f = function(k)
				local far = r0 + (R * 0.94 - r0) * (1 - k) ^ 1.5
				local near = r0 + (far - r0) * 0.35
				local b = a + s * k * 1.8
				local p, q = at + round(b) * far + UP * 0.3, at + round(b + s * 0.75) * near + UP * (0.5 + T * (if v >= 2 then 0.7 else 0.3) * k)
				return p, q, 0.05, clamp(R * 0.08, 0.7, 2) * (1 - k * 0.4), side(round(b)) * s - round(b) * 0.7, -round(b + s * 0.75) + side(round(b + s * 0.75)) * s * 0.4, (q - p).Magnitude * 0.36
			end })
		end
		-- (and it goes up out of the middle)
		if r0 <= 1 then
			line(S, { t0 = life * 0.4, life = life * 0.5, soft = true, le = 0.4, b = 2.2, c0 = P.hue, c1 = P.hot, a = FALL, f = function(k, t)
				return at - UP * 1.5, at + UP * T * 1.3 * out3(t / 0.12), clamp(R * 0.2, 1.4, 4) * (1 - k * 0.7), clamp(R * 0.1, 0.8, 2) * (1 - k)
			end })
		end
	end
	-- spikes of light thrown out, long and short
	function DISC.star(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 12 + v % 3 * 2, 5)
		local r0 = max(inner(S, R), R * 0.14)
		for i = 1, n do
			local d = S.way(i / n * TAU + v * 0.11)
			local long = if i % 2 == 0 then 0.95 else (if v % 2 == 0 then 0.6 else 0.76)
			local up = if v >= 2 and i % 2 == 1 then T * 0.8 else T * 0.1
			bow(S, function(k: number)
				return at + d * (r0 + (R * long - r0) * k * 0.75) + UP * (0.5 + up * k * 0.7)
			end, at + d * R * long + UP * (0.4 + up), side(d), (if v >= 2 then R * 0.05 else 0), clamp(R * 0.07, 0.6, 0.95), 0.04, { life = life * 0.7, t0 = i % 2 * 0.04, grow = 0.09, slim = 0.3, le = 0.38, b = 2.6, c0 = if i % 2 == 0 then P.hot else P.hue, c1 = P.hue })
		end
	end
	-- it comes down in a shower all over it
	function DISC.rain(S, at, R, T, life, v)
		local P = S.P
		local lay = LAY[({ "scatter", "spiral", "scatter", "steps" })[v + 1]]
		local n = num(S, 13, 5)
		local slant = (UP * 3.2 - S.dir * (0.4 + v % 2 * 0.7) + side(S.dir) * (v - 1.5) * 0.3).Unit
		for i, p in lay(S, R, n) do
			local foot = at + p[1]
			local t0 = (i - 1) / n * life * 0.45
			line(S, { t0 = t0, life = 0.42, segs = 1, le = 0.42, b = 2.7, c0 = P.hot, c1 = P.hue, a = { { 0, 0.5 }, { 0.3, 1 }, { 0.6, 0.9 }, { 1, 0 } }, f = function(k, t)
				local y = 34 * (1 - clamp(t / 0.12, 0, 1))
				return foot + slant * y, foot + slant * (y + T * 1.1 * (1 - k * 0.8)), 0.75, 0.05
			end })
			if i % 2 == 0 and S.tier ~= "low" then
				ringY(S, foot + UP * 0.13, function(k: number)
					return 0.4 + clamp(R * 0.13, 1, 2.6) * out3(k)
				end, 0.35, { n = 3, least = 2, t0 = t0 + 0.12, life = 0.4 })
			end
		end
	end
	-- a few great ones out of the sky, and they stand where they struck
	function DISC.bolts(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 5 + v % 3, 3)
		for i = 1, n do
			local first = i == 1 and not S.hollow
			local d = S.way(i / n * TAU + v)
			local foot = if first then at else at + d * R * (if v % 2 == 0 then 0.62 else 0.42 + 0.36 * (i % 2))
			local h = T * (if first then 1.7 else 1.1)
			local lean = UP + d * (if v >= 2 then -0.35 else 0.28) * (if first then 0 else 1)
			local t0 = (i - 1) * 0.055
			line(S, { t0 = t0, life = life * 0.85, soft = true, le = 0.16, b = 1.9, c0 = P.hue:Lerp(P.deep, 0.3), c1 = P.hot, a = FALL, f = function(k, t)
				local y = 40 * (1 - clamp(t / 0.1, 0, 1))
				return foot + lean * (y - h * 0.12), foot + lean * (y + h * 1.2), clamp(R * (if first then 0.3 else 0.2), 1.9, 5) * (1 - k * 0.5), clamp(R * 0.08, 0.8, 2)
			end })
			stick(S, function(_: number, t: number)
				return foot + lean * 40 * (1 - clamp(t / 0.1, 0, 1))
			end, function(_: number, t: number)
				return foot + lean * (40 * (1 - clamp(t / 0.1, 0, 1)) + h)
			end, 0.95, 0.06, { t0 = t0, life = life * 0.6, grow = 0.01, le = 0.55, b = 3, c0 = P.hot, c1 = P.accent })
			if S.tier ~= "low" then
				ringY(S, foot + UP * 0.13, function(k: number)
					return 0.5 + clamp(R * 0.24, 1.4, 4.5) * out3(k * 1.4)
				end, 0.45, { n = 3, least = 2, t0 = t0 + 0.1, life = 0.5, thin = true, span = 0.8 })
			end
		end
	end
	-- one tall thing in the middle, and rings that climb it
	function DISC.tower(S, at, R, T, life, v)
		local P = S.P
		local foot = if S.hollow then at + S.dir * 4.6 else at
		local h, w = T * 1.6, clamp(R * 0.18, 1.4, 4)
		line(S, { life = life, soft = true, le = 0.16, b = 1.9, c0 = P.hue:Lerp(P.deep, 0.3), c1 = P.hot, a = HOLD, f = function(k, t)
			return foot - UP * h * 0.16, foot + UP * h * 1.15 * out3(t / 0.14), w * 1.5 * (1 - k * 0.4), w * (1 - k * 0.4)
		end })
		stick(S, foot, foot + UP * h, 0.9, 0.1, { life = life * 0.8, a = HOLD, le = 0.6, b = 3, c0 = P.hot, c1 = P.accent })
		if v % 2 == 0 then
			for i = 1, num(S, 3, 1) do
				ringY(S, function(k: number)
					return foot + UP * (0.4 + h * 0.85 * out3(k))
				end, function(k: number)
					return w * (1.7 - k * 0.9) * (if v >= 2 then 1.4 else 1)
				end, 0.55, { n = 4, t0 = (i - 1) * 0.14, life = life * 0.6, thin = true, span = 0.85, spin = if i % 2 == 0 then -3 else 3, c0 = P.accent, c1 = P.hot })
			end
		else
			K.twist(S, foot, 2, w * 1.3, w * 0.5, h, 1.1, 0.9, { life = life * 0.9, spin = if v >= 2 then -3 else 3, le = 0.3, b = 2.2, c0 = P.accent, c1 = P.hot, a = HOLD })
		end
		local n = num(S, 8, 3)
		for i = 1, n do
			local d = S.way(i / n * TAU)
			stroke(S, foot + d * w * 0.8 + UP * 0.13, at + d * R * (if i % 2 == 0 then 0.9 else 0.55) + UP * 0.13, 0.65, 0.05, { t0 = 0.05, life = life * 0.75, le = 0.28, b = 2, c0 = P.hot, c1 = P.hue, grow = 0.14 })
		end
	end
	-- posts, and cords from each to the next
	function DISC.posts(S, at, R, T, life, v)
		local P = S.P
		local n = ({ 3, 4, 5, 6 })[v + 1]
		local h = clamp(T * 0.9, 3.5, 9)
		for i = 1, n do
			local a, b = i / n * TAU + v * 0.5, (i + 1) / n * TAU + v * 0.5
			local p, q = at + S.way(a) * R * 0.95, at + S.way(b) * R * 0.95
			stick(S, p, p + UP * h, 0.95, 0.3, { t0 = i * 0.03, life = life, a = HOLD, le = 0.1, b = 1.5, c0 = P.deep:Lerp(P.hue, 0.4), c1 = P.hot, slim = 0 })
			for j = 1, if S.tier == "low" then 1 else 2 do
				local y = h * (if j == 1 then 0.8 else 0.36)
				bow(S, p + UP * y, q + UP * (if v % 2 == 1 then h * (if j == 1 then 0.36 else 0.8) else y), -UP, h * 0.12, 0.45, 0.45, { t0 = 0.12 + i * 0.03, life = life - 0.12 - i * 0.03, a = HOLD, grow = 0.14, slim = 0.2, le = 0.35, b = 2.4, c0 = P.hot, c1 = P.accent })
			end
		end
	end
	-- teeth on two sides that snap shut
	function DISC.jaws(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 5 + v % 2, 2)
		local r = clamp(R * 0.62, 3, 14)
		local h = clamp(T * 0.95, 3, 10)
		local across = if v >= 2 then side(S.dir) else S.dir
		for s = -1, 1, 2 do
			for i = 1, n do
				local q = (i - 0.5) / n * 2 - 1
				local foot = at + side(across) * q * r + across * s * r * sqrt(max(0.05, 1 - q * q))
				local tall = h * (1 - 0.4 * abs(q))
				line(S, { life = life * 0.9, le = 0.2, b = 1.9, c0 = P.deep:Lerp(P.hue, 0.55), c1 = P.hot, a = HOLD, f = function(_, t)
					local up, shut = out3(t / 0.12), out3((t - 0.1) / 0.1)
					local tip = foot + UP * tall * up * (1 - 0.3 * shut) - across * s * r * 0.86 * shut + across * s * (1 - shut) * 1.5
					return foot, tip, clamp(r * 0.3, 0.9, 2.8), 0.04, UP + across * s * 0.7, -across * s - UP * 0.2 * shut, tall * 0.42 * up
				end })
			end
		end
		ringY(S, at + UP * 0.14, r * 1.02, 0.55, { n = 4, life = life * 0.9, a = HOLD, c0 = P.hue, c1 = P.deep })
	end
	-- petals that open
	function DISC.bloom(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 6 + v % 3, 4)
		local r0 = inner(S, R) * 0.9
		local L = min(R * 0.9, 15) - r0
		for i = 1, n do
			local d = round(i / n * TAU + v * 0.25)
			for s = -1, 1, 2 do
				line(S, { t0 = i % 2 * 0.06, life = life, le = 0.18, b = 1.8, c0 = if i % 2 == 0 then P.accent else P.hue, c1 = P.hot, a = HOLD, f = function(k, t)
					local g = out3(t / 0.4)
					local foot = at + d * r0 + UP * 0.35
					local tip = foot + d * L * (0.3 + 0.7 * g) + UP * T * (0.9 - 0.62 * g) * (if v >= 2 then 1.3 else 1)
					local n_ = side(d) * s
					return foot, tip, 0.1, 0.75 * (1 - k * 0.3), d * (0.4 + g) + n_ * 1.15 + UP * (0.8 - 0.5 * g), d * 0.6 - n_ * 1.1 + UP * 0.3, L * 0.4 * (0.4 + 0.6 * g)
				end })
			end
		end
	end
	-- every point tied to others across it
	function DISC.web(S, at, R, T, life, v)
		local P = S.P
		local n = ({ 5, 7, 6, 8 })[v + 1]
		local skip = ({ 2, 3, 2, 3 })[v + 1]
		local y = 0.5 + (if v % 2 == 1 then T * 0.25 else 0)
		for i = 1, n do
			local a, b = i / n * TAU, (i + skip) / n * TAU
			line(S, { t0 = (i - 1) * 0.025, life = life, segs = 1, le = 0.32, b = 2.3, c0 = P.hot, c1 = if i % 2 == 0 then P.accent else P.hue, a = HOLD, f = function(_, t)
				local turn = t * 0.45
				local p, q = at + round(a + turn) * R * 0.9 + UP * y, at + round(b + turn) * R * 0.9 + UP * y
				return p, p:Lerp(q, out3(t / 0.18)), 0.55, 0.3
			end })
			if S.tier ~= "low" then
				local d = round(a)
				line(S, { t0 = 0.12, life = life - 0.12, segs = 1, le = 0.5, b = 2.8, c0 = P.hot, c1 = P.hue, a = HOLD, f = function(_, t)
					local p = at + round(a + (t + 0.12) * 0.45) * R * 0.9
					return p, p + UP * clamp(T * 0.6, 2.4, 6) * out3(t / 0.12), 0.7, 0.04
				end })
				local _ = d
			end
		end
	end
	-- an eye, or the ring you look at something through
	function DISC.eye(S, at, R, T, life, v)
		local P = S.P
		local r = min(R * 0.9, 12)
		local up = if S.hollow then 0.4 else 0.4
		for s = -1, 1, 2 do
			for j = 1, if S.tier == "low" then 1 else 2 do
				line(S, { life = life, le = 0.26, b = 2.2, c0 = P.hue, c1 = P.hot, a = HOLD, segs = 12, f = function(k, t)
					local wide = out3(t / 0.2) * (1 - clamp((k - 0.82) / 0.18, 0, 1)) * (if j == 1 then 1 else 0.72)
					local e = side(S.dir) * r * (if j == 1 then 1 else 0.84)
					local mid = at + UP * up
					local b = S.dir * s * r * 0.62 * wide * 4 / 3
					return mid - e, mid + e, 0.06, if j == 1 then 0.95 else 0.5, e * 2 / 3 + b, e * 2 / 3 - b, (e * 2 / 3 + b).Magnitude
				end })
			end
		end
		ringY(S, at + UP * (up + 0.05), function(k: number, t: number)
			return r * (0.34 - 0.1 * k) * out3(t / 0.16)
		end, 0.8, { n = 4, life = life, a = HOLD, c0 = P.accent, c1 = P.hot, spin = 2, span = if v % 2 == 0 then 1.02 else 0.7 })
		local n = num(S, 4 + v % 2 * 4, 3)
		for i = 1, n do
			local d = round(i / n * TAU + pi / 4 * (v % 2))
			line(S, { t0 = 0.08, life = life - 0.08, segs = 1, le = 0.4, b = 2.6, c0 = P.hot, c1 = P.hue, a = HOLD, f = function(k)
				local far = R * (0.95 - 0.2 * out3(k * 2))
				return at + d * far + UP * 0.4, at + d * (far - R * 0.22) + UP * 0.4, 0.95, 0.05
			end })
		end
		if v >= 2 then
			stick(S, at + UP * T * 1.6, at + UP * 0.6, 0.05, 0.9, { t0 = 0.1, life = life * 0.6, le = 0.5, b = 3, c0 = P.hue, c1 = P.hot })
		end
	end
	-- a dial: marks all round, and two hands that run to meet
	function DISC.clock(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 12, 6)
		local r = R * 0.92
		for i = 1, n do
			local d = round(i / n * TAU)
			local long = if i % 3 == 0 then 0.26 else 0.13
			line(S, { t0 = i / n * 0.18, life = life - i / n * 0.18, segs = 1, le = 0.3, b = 2.2, c0 = P.hot, c1 = P.hue, a = HOLD, f = function()
				return at + d * r + UP * 0.2, at + d * r * (1 - long) + UP * (0.2 + (if v >= 2 then T * 0.35 else 0)), 0.7, 0.3
			end })
		end
		for j = 1, 2 do
			line(S, { life = life, segs = 1, le = 0.36, b = 2.6, c0 = P.hue, c1 = if j == 1 then P.hot else P.accent, a = HOLD, f = function(k, t)
				local s = if (j + v) % 2 == 0 then 1 else -1
				local a = -pi / 2 + s * (1 - out3(k * 1.35)) * pi * (0.8 + j * 0.3)
				local d = round(a)
				local r0 = inner(S, R)
				return at + d * r0 + UP * 0.5, at + d * r * (if j == 1 then 0.95 else 0.66) * out3(t / 0.1) + UP * 0.5, 0.3, 0.95
			end })
		end
		if S.tier ~= "low" then
			ringY(S, at + UP * 0.2, max(inner(S, R), R * 0.3), 0.5, { n = 4, life = life, a = HOLD, open = 0.2, c0 = P.accent, c1 = P.hue })
		end
	end
	-- ribbons that wind up low round somebody
	function DISC.swirl(S, at, R, T, life, v)
		local P = S.P
		local r = if S.hollow then clamp(R * 0.5, 3.8, 6.5) else R * 0.6
		K.twist(S, at, 3 + v % 2, r, r * (if v >= 2 then 1.5 else 0.9), clamp(T * 0.6, 3, 5.5), 0.8, clamp(R * 0.08, 0.8, 1.6), { life = life * 0.95, spin = if v % 2 == 0 then 5 else -5, le = 0.26, b = 2, c0 = P.hue, c1 = P.hot, a = HOLD })
		for i = 1, num(S, 3, 1) do
			ringY(S, at + UP * 0.2, function(k: number)
				return r * (0.7 + 0.5 * k + i * 0.12)
			end, 0.5, { n = 3, least = 2, thin = true, span = 0.6, turn = i * 2, spin = if v % 2 == 0 then 3 else -3, t0 = i * 0.06, life = life * 0.8 })
		end
	end
	-- a door of light that opens standing up and shuts again
	function DISC.portal(S, at, R, T, life, v)
		local P = S.P
		local h = clamp(T * 0.95, 4.2, 8)
		local mid = at + UP * h * 0.95 + (if S.hollow then S.dir * 3.4 else ZERO)
		local n = if v % 2 == 0 then S.dir else (S.dir + side(S.dir)).Unit
		for i = 1, num(S, 2, 2) do
			hoop(S, { at = mid, normal = n, r = function(k: number, t: number)
				return h * (if i == 1 then 0.95 else 0.7) * out3(t / 0.16) * (1 - clamp((k - 0.6) / 0.4, 0, 1) ^ 2)
			end, w = if i == 1 then 0.95 else 0.6, n = 5, least = 3, thin = true, span = if i == 1 then 0.95 else 0.7, spin = (if i == 1 then 4 else -5) * (if v >= 2 then -1 else 1), life = life * 0.9, a = HOLD, c0 = P.hue, c1 = if i == 1 then P.hot else P.accent, le = 0.32, b = 2.5 })
		end
		-- (and what comes out from under it, low, to the edge)
		local m = num(S, 9, 3)
		for i = 1, m do
			local d = S.way(i / m * TAU + v)
			bow(S, at + d * max(inner(S, R), R * 0.2) + UP * 0.3, at + d * R * 0.93 + UP * 0.6, side(d) * (if i % 2 == 0 then 1 else -1), R * 0.14, clamp(R * 0.1, 0.7, 2), 0.04, { t0 = 0.04 + i % 3 * 0.04, life = life * 0.8, grow = 0.3, le = 0.12, b = 1.5, c0 = P.deep:Lerp(P.hue, 0.5), c1 = P.hue })
		end
	end
	-- a shout: arcs ahead, each wider and higher
	function DISC.horn(S, at, R, T, life, v)
		local P = S.P
		local mid = math.atan2(S.dir.Z, S.dir.X)
		local n = num(S, 5, 3)
		for i = 1, n do
			for j = 1, if S.arc or v % 2 == 0 then 1 else 2 do
				local half = (if S.arc then S.arc * 0.92 else 1) * (0.55 + 0.45 * i / n)
				local face = mid + (j - 1) * pi
				line(S, { t0 = (i - 1) * 0.06, life = life * 0.62, segs = 12, le = 0.32, b = 2.5, c0 = P.hue, c1 = P.hot, a = FALL, f = function(k)
					local r = 2.5 + (R * 0.95 - 2.5) * out3(k * 1.15) * (0.5 + 0.5 * i / n)
					local y = 0.8 + T * 0.4 * sin(clamp(k, 0, 1) * pi) * (i / n)
					local p, q = at + round(face - half) * r + UP * y, at + round(face + half) * r + UP * y
					return p, q, 0.95, 0.95, side(round(face - half)), side(round(face + half)), 4 / 3 * math.tan(half / 2) * r
				end })
			end
		end
	end
	-- circles on the floor that something steps out of
	function DISC.pack(S, at, R, T, life, v)
		local P = S.P
		local n = max(3, num(S, 4 + v % 3, 3))
		local far = max(inner(S, R) + 1.5, R * 0.62)
		for i = 1, n do
			local d = S.way(i / n * TAU + 0.6 + v * 0.3)
			local p = at + d * far
			local s = clamp(R * 0.16, 1.6, 3)
			local t0 = i * 0.05
			ringY(S, p + UP * 0.14, function(_: number, t: number)
				return s * out3(t / 0.14)
			end, 0.5, { n = 3, least = 2, t0 = t0, life = life - t0, a = HOLD, spin = 2, span = 0.9 })
			line(S, { t0 = t0, life = life * 0.7, soft = true, le = 0.16, b = 1.7, c0 = P.hue:Lerp(P.deep, 0.3), c1 = P.hot, a = HOLD, f = function(k, t)
				return p - UP * 0.6, p + UP * T * 1.1 * out3(t / 0.16), s * 1.8 * (1 - k * 0.4), s * 0.8 * (1 - k * 0.6)
			end })
			if S.tier ~= "low" then
				bow(S, p, p + UP * T * 0.75 + d * T * 0.3, d, T * (if v >= 2 then -0.2 else 0.2), 0.9, 0.05, { t0 = t0 + 0.05, life = life * 0.7, a = HOLD, c0 = P.accent, c1 = P.hot })
			end
		end
	end
	-- lines laid across it both ways
	function DISC.lattice(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 4 + v % 2, 2)
		local turn = v * 0.4 + 0.3
		for way = 0, 1 do
			local d = round(turn + way * (if v >= 2 then pi / 3 else pi / 2))
			local s = side(d)
			for i = 1, n do
				local off = ((i - 0.5) / n * 2 - 1) * 0.94
				local half = sqrt(max(0.02, 0.95 - off * off)) * R
				stroke(S, at + s * off * R - d * half + UP * 0.14, at + s * off * R + d * half + UP * 0.14, 0.55, 0.3, { t0 = way * 0.1 + i * 0.02, life = life, le = 0.25, b = 2, c0 = P.hue, c1 = if way == 0 then P.hot else P.accent, grow = 0.16, a = HOLD })
			end
		end
		local m = num(S, 5, 1)
		for i, p in LAY.scatter(S, R * 0.8, m) do
			stick(S, at + p[1], at + p[1] + UP * T * 0.6, 0.8, 0.05, { t0 = 0.15 + i * 0.03, life = life * 0.7, le = 0.4, b = 2.6, c0 = P.hot, c1 = P.hue })
		end
	end
	-- waves that stand up and lean over as they go out
	function DISC.crest(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 7 + v % 2, 4)
		local r0 = max(inner(S, R), 1.5)
		for j = 1, if S.tier == "low" then 1 else 2 do
			for i = 1, n do
				local half = (if S.arc then S.arc / n else pi / n) * (if v >= 2 then 0.8 else 1.05)
				local a = if S.arc then math.atan2(S.dir.Z, S.dir.X) - S.arc + (i - 0.5) * 2 * S.arc / n else i / n * TAU + j * pi / n * (v % 2)
				line(S, { t0 = (j - 1) * 0.12, life = life * 0.8, soft = j == 1, le = if j == 1 then 0.14 else 0.4, b = if j == 1 then 1.5 else 2.5, c0 = P.hue, c1 = P.hot, a = FALL, f = function(k)
					local far = r0 + (R * 0.95 - r0) * out3(k * 1.2) * (if j == 1 then 1 else 0.98)
					local h = T * 0.34 * sin(clamp(k * 1.05, 0.05, 1) * pi) ^ 0.6
					local y = UP * h * (if j == 1 then 0.5 else 1)
					local w = if j == 1 then h * 1.6 else 0.6
					return at + round(a - half) * far + y, at + round(a + half) * far + y, w, w, side(round(a - half)), side(round(a + half)), 4 / 3 * math.tan(half / 2) * far
				end })
			end
		end
	end
	-- the element's own shapes, set out as this move sets them
	function DISC.slabs(S, at, R, T, life, v)
		local lay = LAY[({ "crown", "spokes", "steps", "spiral" })[v + 1]]
		for i, p in lay(S, R, num(S, 9, 3)) do
			local h = T * 0.95 * p[3]
			MOTIF[S.P.element](S, at + p[1], p[2], h, clamp(h * 0.28, 0.6, 3), life * (0.85 + S.r() * 0.15), p[4], i)
		end
	end
	-- it winds up along the rim
	function DISC.coil(S, at, R, T, life, v)
		local P = S.P
		local arms, steps = if S.tier == "high" then 3 else 2, if S.tier == "low" then 2 else 4
		local s = if v % 2 == 0 then 1 else -1
		local r = R * 0.9
		for i = 1, arms do
			for j = 1, steps do
				line(S, { t0 = (j - 1) * 0.05, life = life - (j - 1) * 0.05, le = 0.28, b = 2, c0 = if i % 2 == 0 then P.accent else P.hue, c1 = P.hot, a = HOLD, f = function(k, t)
					local q0, q1 = (j - 1) / steps, j / steps
					local base = i / arms * TAU + s * t * 3.4
					local a0, a1 = base + s * q0 * pi * 1.15, base + s * q1 * pi * 1.15
					local f0, f1 = r * (1 - q0 * (if v >= 2 then 0.55 else 0.12)), r * (1 - q1 * (if v >= 2 then 0.55 else 0.12))
					local g = out3(t / 0.25)
					local h = T * 0.8 * g
					local p, q = at + round(a0) * f0 + UP * (0.3 + h * q0), at + round(a1) * f1 + UP * (0.3 + h * q1)
					local w = clamp(R * 0.07, 0.6, 0.95) * (1 - k * 0.4)
					return p, q, w * (0.4 + 0.6 * q0), if j == steps then 0.05 else w * (0.4 + 0.6 * q1), side(round(a0)) * s + UP * 0.2, side(round(a1)) * s + UP * 0.2, (q - p).Magnitude * 0.37
				end })
			end
		end
	end
	-- points that stand up round them, like a crown set on the floor
	function DISC.crown(S, at, R, T, life, v)
		local P = S.P
		local n = max(4, num(S, 7 + v % 3, 4))
		local r = if S.hollow then clamp(R * 0.55, 4, 17) else R * 0.62
		local h = clamp(T * 0.75, 3, 9)
		for i = 1, n do
			local a = i / n * TAU
			local half = pi / n
			for s = -1, 1, 2 do
				line(S, { t0 = i % 2 * 0.04, life = life, segs = 1, le = 0.28, b = 2.2, c0 = P.hue, c1 = P.hot, a = HOLD, f = function(_, t)
					local turn = if v >= 2 then t * 0.8 else 0
					local g = out3(t / 0.18)
					local tall = h * (if i % 2 == 0 or v % 2 == 0 then 1 else 0.6)
					local p, q = at + round(a + turn + s * half) * r + UP * 0.3, at + round(a + turn) * r * 1.12 + UP * (0.3 + tall * g)
					return p, q, 0.75, 0.2
				end })
			end
		end
		ringY(S, at + UP * 0.3, r, 0.7, { n = 4, life = life, a = HOLD, c0 = P.accent, c1 = P.hue })
	end
	-- three long scratches, and the claws that made them
	function DISC.claws(S, at, R, T, life, v)
		local P = S.P
		local swipes = num(S, 2, 1)
		for w = 1, swipes do
			local d = if swipes == 1 then S.dir else (S.dir + side(S.dir) * (if w == 1 then 0.8 else -0.8) * (if v % 2 == 0 then 1 else -1)).Unit
			local n = side(d)
			for j = -1, 1 do
				local gap = n * j * clamp(R * 0.2, 1, 3)
				local L = R * (0.92 - 0.12 * abs(j))
				bow(S, at + gap - d * L + UP * 0.5, at + gap + d * L + UP * 0.5, UP, T * (0.5 + v * 0.06), 0.06, clamp(R * 0.1, 0.8, 2.2), { t0 = (w - 1) * 0.16 + (j + 1) * 0.03, life = life * 0.55, grow = 0.11, slim = 0.7, le = 0.3, b = 2.5 })
				stroke(S, at + gap - d * L + UP * 0.13, at + gap + d * L + UP * 0.13, 0.85, 0.06, { t0 = (w - 1) * 0.16 + (j + 1) * 0.03 + 0.03, life = life, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.4), grow = 0.1, a = { { 0, 0.85 }, { 0.75, 0.75 }, { 1, 0 } } })
			end
		end
	end
	-- steps of light, each higher than the last
	function DISC.steps_(S, at, R, T, life, v)
		local P = S.P
		local n = num(S, 4, 3)
		for i = 1, n do
			local q = i / n
			ringY(S, at + UP * (0.3 + T * 0.7 * (1 - q)), R * (0.2 + 0.72 * q), 0.75, { n = 5, t0 = (n - i) * 0.07, life = life - (n - i) * 0.07, a = HOLD, open = 0.16, span = if v % 2 == 0 then 1.02 else 0.66, turn = i * 0.5, c0 = if i % 2 == 0 then P.accent else P.hue })
		end
	end
	B.DISC = DISC

	-- ══ the roads: how one that goes along a line goes ══
	-- ROAD[name](S, pt, L, W, life, v, e): pt(q, off, y, t) a place on it; e(t) how much of it is there
	local ROAD: { [string]: (any, any, number, number, number, number, (number) -> number) -> () } = {}
	local function sides(S: any): { number }
		return if S.tier == "low" then { 1 } else { -1, 1 }
	end
	local function high(W: number): number
		return clamp(W * 0.42, 1.7, 3.4)
	end
	function ROAD.beam(S, pt, L, W, life, v, e)
		local P, y = S.P, high(W)
		local dark = P.element == "void"
		line(S, { life = life, soft = true, le = 0.16, b = 1.8, c0 = P.hue:Lerp(P.deep, 0.3), c1 = P.hue:Lerp(P.deep, 0.3), a = FALL, f = function(k, t)
			local s = 1 - k * k * 0.8
			return pt(min(0.1, 5 / L), 0, y, t), pt(1.05 * e(t), 0, y, t), W * 0.16 * s, W * 1.6 * s
		end })
		line(S, { life = life * 0.75, soft = true, le = if dark then 0 else 0.7, b = if dark then 1 else 3, c0 = if dark then P.deep:Lerp(BLACK, 0.8) else P.hot, c1 = P.hot, z = 0.3, a = FALL, f = function(k, t)
			return pt(min(0.1, 5 / L), 0, y, t), pt(1.04 * e(t), 0, y, t), W * 0.1 * (1 - k * 0.8), W * 0.4 * (1 - k * 0.8)
		end })
		for _, s in { -1, 1 } do
			line(S, { life = life, segs = 1, le = 0.36, b = 2.5, c0 = P.hue, c1 = P.hot, a = FALL, f = function(k, t)
				return pt(0, s * W * 0.3, y, t), pt(e(t), s * W * 0.48 * (1 - k * 0.5), y, t), 0.2, 0.65
			end })
		end
		local _ = v
	end
	function ROAD.coil(S, pt, L, W, life, v, e)
		local P, y = S.P, high(W)
		local m = num(S, 6, 3)
		for c = 1, if S.tier == "low" then 1 else 2 do
			for i = 1, m do
				local q0, q1 = (i - 1) / m, i / m
				line(S, { t0 = q0 * 0.12, life = life - q0 * 0.12, segs = 10, le = 0.3, b = 2.2, c0 = if c == 1 then P.hue else P.accent, c1 = P.hot, a = FALL, f = function(k, t)
					if e(t) < q0 then
						return nil
					end
					local function on(q: number): Vector3
						local a = c * pi + q * L * (0.16 + v * 0.02) + t * 8
						return pt(q, cos(a) * W * 0.5, y + sin(a) * W * 0.34, t)
					end
					local p0, p1 = on(q0), on(q1)
					local h = (on((q0 + q1) / 2) - (p0 + p1) / 2) * 4 / 3
					local d = (p1 - p0) / 3
					local w = min(0.95, 0.35 + W * 0.06) * (1 - k * 0.5)
					return p0, p1, w * 0.6, w, d + h, d - h, (d + h).Magnitude
				end })
			end
		end
	end
	function ROAD.thrusts(S, pt, L, W, life, v, e)
		local P, y = S.P, high(W)
		local n = num(S, 3 + v % 2 * 2, 2)
		for i = 1, n do
			local s = (i - (n + 1) / 2) / max(1, (n - 1) / 2)
			local t0 = (i - 1) * 0.07
			for j = 1, if S.tier == "low" then 1 else 2 do
				line(S, { t0 = t0, life = life * 0.8, soft = j == 2, segs = if j == 1 then 1 else 6, le = if j == 1 then 0.5 else 0.22, b = if j == 1 then 2.9 else 1.7, c0 = P.hue, c1 = P.hot, a = FALL, f = function(k, t)
					local g = max(e(t), out3(t / 0.09))
					local long = 1 - 0.08 * abs(s)
					local p, q = pt(0.02 + k * 0.5, s * W * 0.12, y, t), pt(g * long, s * W * 0.45, y - abs(s) * 0.3, t)
					return p, q, if j == 1 then 0.1 else W * 0.1, if j == 1 then 0.95 * (1 - k * 0.5) else W * 0.34 * (1 - k * 0.6)
				end })
			end
			-- (its point)
			if S.tier ~= "low" then
				for _, w in { -1, 1 } do
					line(S, { t0 = t0 + 0.05, life = life * 0.7, segs = 1, le = 0.45, b = 2.8, c0 = P.hot, c1 = P.hue, a = FALL, f = function(_, t)
						local g = max(e(t), out3(t / 0.09)) * (1 - 0.08 * abs(s))
						return pt(g, s * W * 0.45, y - abs(s) * 0.3, t), pt(g - 2.6 / L, s * W * 0.45 + w * 1.1, y - abs(s) * 0.3, t), 0.05, 0.75
					end })
				end
			end
		end
	end
	function ROAD.frames(S, pt, L, W, life, v, e)
		local P, y = S.P, high(W)
		local count = num(S, 4, 2)
		local corners = if S.tier == "low" then 3 else ({ 4, 3, 6, 5 })[v + 1]
		local far = clamp(L / 48, 1, 1.9) -- (a long one is seen from further off)
		local thick = min(0.95, 0.6 * far)
		-- (the beam they stand round: its colour, and its hot middle)
		for j = 1, 2 do
			line(S, { life = life * 0.85, soft = true, le = if j == 1 then 0.14 else 0.6, b = if j == 1 then 1.8 else 2.8, z = if j == 1 then 0 else 0.3, c0 = if j == 1 then P.hue:Lerp(P.deep, 0.35) else P.hot, c1 = if j == 1 then P.hue else P.hot, a = FALL, f = function(k, t)
				local w = W * (if j == 1 then 1.1 else 0.3) * sqrt(far) * (1 - k * 0.6)
				return pt(min(0.1, 5 / L), 0, y + 0.4, t), pt(1.03 * e(t), 0, y + 0.4, t), w * 0.12, w
			end })
		end
		for i = 1, count do
			local q = (i - 0.3) / count
			for j = 1, corners do
				line(S, { t0 = q * 0.16, life = life - q * 0.16, segs = 1, le = 0.32, b = 2.4, c0 = P.hue, c1 = if i % 2 == 0 then P.accent else P.hot, a = HOLD, f = function(k, t)
					if e(t + q * 0.16) < q then
						return nil
					end
					local r = W * (0.42 + 0.16 * q) * out3(t / 0.1) * (1 + k * 0.2)
					local a0 = j / corners * TAU + t * (if i % 2 == 0 then 2 else -2) + v
					local a1 = a0 + TAU / corners
					return pt(q, cos(a0) * r, y + 0.4 + sin(a0) * r * 0.9, t), pt(q, cos(a1) * r, y + 0.4 + sin(a1) * r * 0.9, t), thick * (1 - k * 0.4), thick * (1 - k * 0.4)
				end })
			end
		end
	end
	function ROAD.zig(S, pt, L, W, life, v, e)
		local P = S.P
		local m = num(S, 7 + v % 3, 4)
		local y = high(W) * 0.8
		local function knee(i: number, t: number, lift: number): Vector3
			local s = if i == 0 or i == m then 0 elseif i % 2 == v % 2 then 1 else -1
			return pt(i / m, s * W * 0.46, lift, t)
		end
		for j = 1, if S.tier == "low" then 1 else 2 do
			for i = 1, m do
				local t0 = i / m * 0.12
				line(S, { t0 = t0, life = life * (if j == 1 then 0.75 else 1) - t0, segs = 1, le = if j == 1 then 0.5 else 0, b = if j == 1 then 3 else 1, c0 = if j == 1 then P.hot else P.dark:Lerp(BLACK, 0.3), c1 = if j == 1 then P.hue else P.dark:Lerp(BLACK, 0.3), a = FALL, f = function(k, t)
					if e(t + t0) < (i - 1) / m then
						return nil
					end
					local lift = if j == 1 then y * (1 + 0.3 * sin(t * 20 + i)) else 0.13
					return knee(i - 1, t, lift), knee(i, t, lift), (if j == 1 then 0.9 else 0.6) * (1 - k * 0.5), (if j == 1 then 0.6 else 0.35) * (1 - k * 0.5)
				end })
			end
		end
	end
	function ROAD.slashes(S, pt, L, W, life, v, e)
		local P, y = S.P, high(W)
		local n = num(S, 5 + v % 2, 2)
		for i = 1, n do
			local t0 = (i - 1) * 0.05
			for j = 1, if S.tier == "low" then 1 else 2 do
				line(S, { t0 = t0, life = life * 0.8, segs = 12, le = if j == 1 then 0.42 else 0.18, b = if j == 1 then 2.8 else 1.7, c0 = if j == 1 then P.hot else P.hue, c1 = if j == 1 then P.hot else P.hue, a = FALL, f = function(k, t)
					local far = (0.06 + (i / n) * 0.92 * max(e(t), out3(t / 0.2))) - (j - 1) * 0.02
					local half = W * 0.6 * (0.75 + 0.35 * i / n)
					local tilt = (if (i + v) % 2 == 0 then 1 else -1) * W * (if v % 2 == 1 then 0.3 else 0.16)
					local p, q = pt(far - half * 0.5 / L, -half, y - tilt, t), pt(far - half * 0.5 / L, half, y + tilt, t)
					local tip = pt(far + half * 0.8 / L, 0, y, t)
					local h = (tip - (p + q) / 2) * 4 / 3
					local d = (q - p) / 3
					return p, q, 0.05, (if j == 1 then 0.95 else clamp(W * 0.42, 1.3, 4)) * (1 - k * 0.55), d + h, d - h, (d + h).Magnitude
				end })
			end
		end
	end
	function ROAD.crest(S, pt, L, W, life, v, e)
		local P = S.P
		local n = num(S, 4, 2)
		local h = clamp(W * 0.6, 2.4, 6)
		for i = 1, n do
			local back = (i - 1) * 0.11
			for j = 1, if S.tier == "low" then 1 else 2 do
				line(S, { t0 = (i - 1) * 0.05, life = life - (i - 1) * 0.05, segs = 10, soft = j == 2, le = if j == 1 then 0.4 else 0.14, b = if j == 1 then 2.5 else 1.5, c0 = if j == 1 then P.hot else P.hue, c1 = if j == 1 then P.hot else P.hue, a = FALL, f = function(k, t)
					local q = max(0.03, max(e(t), out3(t / 0.25)) * 0.97 - back)
					local tall = h * (1 - (i - 1) * 0.2) * sin(clamp(0.25 + k * 0.8, 0, 1) * pi) ^ 0.7 * (if j == 1 then 1 else 0.6)
					local half = W * 0.5
					local p, r = pt(q - 0.6 * half / L, -half, 0.3, t), pt(q - 0.6 * half / L, half, 0.3, t)
					local tip = pt(q + (0.5 + v * 0.12) * half / L, 0, tall, t)
					local b = (tip - (p + r) / 2) * 4 / 3
					local d = (r - p) / 3
					local w = if j == 1 then 0.9 else tall * 0.9
					return p, r, if j == 1 then 0.1 else w * 0.5, w, d + b, d - b, (d + b).Magnitude
				end })
			end
		end
	end
	function ROAD.furrow(S, pt, L, W, life, v, e)
		local P = S.P
		local m = num(S, 7, 3)
		for i = 1, m do
			local q = (i - 0.3) / m
			local s = if v % 2 == 0 then (if i % 2 == 0 then 1 else -1) * W * 0.16 else 0
			local way = pt(q + 1 / L, s * 3, 0, 0) - pt(q, 0, 0, 0)
			local h = clamp(W * (0.6 + 0.7 * q), 2.4, 12)
			MOTIF[P.element](S, pt(q, s, 0, 0), flat(way), h, clamp(h * 0.26, 0.6, 2.2), life, 0.02 + q * 0.2, i)
		end
		for i = 1, if S.tier == "low" then 1 else 3 do
			bow(S, pt(0, 0, 0.13, 0), pt(0.98, (i - 2) * W * 0.36, 0.13, 0), pt(0, 1, 0, 0) - pt(0, 0, 0, 0), (i - 2) * W * 0.1, 0.9, 0.08, { life = life, grow = 0.16, slim = 0.1, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.4), c1 = P.dark:Lerp(BLACK, 0.4), a = { { 0, 0.9 }, { 0.75, 0.8 }, { 1, 0 } } })
		end
		local _ = e
	end
	function ROAD.ball(S, pt, L, W, life, v, e)
		local P = S.P
		local r = W * 0.46
		local n = num(S, 6, 4)
		local function mid(t: number): number
			return clamp(max(e(t), out3(t / 0.35)), 0, 0.98)
		end
		for j = 1, if S.tier == "low" then 1 else 2 do
			for i = 1, n do
				line(S, { life = life, segs = 8, le = if j == 1 then 0.36 else 0.2, b = if j == 1 then 2.6 else 1.9, c0 = if j == 1 then P.hot else P.accent, c1 = P.hue, a = FALL, f = function(_, t)
					local q = mid(t)
					local a0 = -t * 11 + i / n * TAU
					local a1 = a0 + TAU / n * (if v % 2 == 0 then 0.95 else 0.7)
					local far = r * (if j == 1 then 1 else 0.6)
					local off = if j == 1 then 0 else (if v >= 2 then r * 0.5 else 0)
					local p0, p1 = pt(q + cos(a0) * far / L, off, r + 0.2 + sin(a0) * far, t), pt(q + cos(a1) * far / L, off, r + 0.2 + sin(a1) * far, t)
					local am = (a0 + a1) / 2
					local belly = pt(q + cos(am) * far / L, off, r + 0.2 + sin(am) * far, t)
					local h, d = (belly - (p0 + p1) / 2) * 4 / 3, (p1 - p0) / 3
					return p0, p1, 0.3, 0.95, d + h, d - h, (d + h).Magnitude
				end })
			end
		end
		for _, s in { -1, 1 } do
			line(S, { life = life, segs = 1, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.4), a = FALL, f = function(_, t)
				return pt(0, s * W * 0.18, 0.13, t), pt(mid(t), s * W * 0.18, 0.13, t), 0.12, 0.8
			end })
		end
	end
	function ROAD.fence(S, pt, L, W, life, v, e)
		local P = S.P
		local n = num(S, 6 + v % 2, 4)
		local h = clamp(W * 0.8, 4, 8)
		for i = 1, n do
			local q = (i - 1) / (n - 1)
			stick(S, function(_: number, t: number)
				return pt(q, 0, 0, t)
			end, function(_: number, t: number)
				return pt(q, (if v >= 2 then (if i % 2 == 0 then 1 else -1) * W * 0.16 else 0), h * (if i % 2 == 0 then 1 else 0.82), t)
			end, 0.95, 0.1, { t0 = q * 0.18, life = life - q * 0.18, a = HOLD, slim = 0, le = 0.22, b = 2, c0 = P.hue, c1 = P.hot })
			if i < n then
				for j = 1, if S.tier == "low" then 1 else 2 do
					local y0 = h * (if j == 1 then 0.34 else 0.68)
					local y1 = if v % 2 == 1 then h * (if j == 1 then 0.68 else 0.34) else y0
					bow(S, pt(q, 0, y0, 0), pt(i / (n - 1), 0, y1, 0), -UP, h * 0.06, 0.4, 0.4, { t0 = q * 0.18 + 0.05, life = life - q * 0.18 - 0.05, a = HOLD, slim = 0, le = 0.36, b = 2.4, c0 = P.hot, c1 = P.accent })
				end
			end
		end
		local _ = e
	end
	function ROAD.drops(S, pt, L, W, life, v, e)
		local P = S.P
		local n = num(S, 8 + v % 2 * 2, 4)
		for i = 1, n do
			local q = (i - 0.4) / n
			local s = (if v >= 2 then ((i * 0.618) % 1 - 0.5) else (if i % 2 == 0 then 0.28 else -0.28)) * W
			local t0 = q * 0.25
			line(S, { t0 = t0, life = life * 0.7, segs = 1, le = 0.45, b = 2.8, c0 = P.hot, c1 = P.hue, a = FALL, f = function(k, t)
				local y = 32 * (1 - clamp(t / 0.1, 0, 1))
				return pt(q, s, y, t), pt(q - 0.6 / L, s, y + clamp(W * 0.9, 4, 9) * (1 - k * 0.6), t), 0.95, 0.05
			end })
			if S.tier ~= "low" then
				line(S, { t0 = t0 + 0.08, life = life * 0.7, soft = true, le = 0.16, b = 1.8, c0 = P.hue:Lerp(P.deep, 0.3), a = FALL, f = function(k)
					return pt(q, s, -0.8, 0), pt(q, s, clamp(W * 0.5, 2.5, 5), 0), 1.8 * (1 - k * 0.5), 0.8
				end })
			end
		end
		local _ = e
	end
	function ROAD.claws(S, pt, L, W, life, v, e)
		local P = S.P
		for j = -1, 1 do
			local off = j * W * 0.34
			local t0 = (j + 1) * 0.04
			line(S, { t0 = t0, life = life * 0.7, segs = 12, le = 0.3, b = 2.5, c0 = P.hue, c1 = P.hot, a = FALL, f = function(k, t)
				local g = max(e(t), out3(t / 0.12))
				local p, q = pt(k * 0.6, off, 0.6, t), pt(g * (0.98 - 0.05 * abs(j)), off * (1.1 - v * 0.1), 0.6, t)
				local tip = pt((k * 0.6 + g) / 2, off * 1.2, clamp(W * 0.7, 3, 6), t)
				local h, d = (tip - (p + q) / 2) * 4 / 3, (q - p) / 3
				return p, q, 0.06, clamp(W * 0.3, 0.8, 2.4) * (1 - k * 0.6), d + h, d - h, (d + h).Magnitude
			end })
			line(S, { t0 = t0, life = life, segs = 1, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.4), a = { { 0, 0.9 }, { 0.75, 0.8 }, { 1, 0 } }, f = function(_, t)
				return pt(0.02, off, 0.13, 0), pt(0.96 * max(e(t), out3(t / 0.12)), off, 0.13, 0), 0.9, 0.06
			end })
		end
		if S.tier ~= "low" then
			for i = 1, num(S, 5, 2) do
				local q = i / 6
				line(S, { t0 = q * 0.15, life = 0.4, segs = 1, le = 0.5, b = 2.8, c0 = P.hot, c1 = P.hue, a = FALL, f = function(k, t)
					local s = (if i % 2 == 0 then 1 else -1) * W * 0.4
					return pt(q + k * 0.12, s, 0.4 + t * 5, t), pt(q + 0.06 + k * 0.12, s * 1.35, 1.4 + t * 7, t), 0.5, 0.04
				end })
			end
		end
	end
	function ROAD.chain(S, pt, L, W, life, v, e)
		local P = S.P
		local n = num(S, 8, 4)
		local y = high(W)
		for i = 1, n do
			for _, s in sides(S) do
				line(S, { t0 = i / n * 0.1, life = life - i / n * 0.1, segs = 8, le = 0.26, b = 2.1, c0 = P.hue, c1 = P.hot, a = HOLD, f = function(k, t)
					if e(t + i / n * 0.1) < (i - 1) / n then
						return nil
					end
					local sag = -sin((i - 0.5) / n * pi) * 1.1 * (1 - k)
					local wide = min(W * 0.18, 0.8)
					local p, q = pt((i - 1.1) / n, 0, y + sag, t), pt((i + 0.1) / n, 0, y + sag, t)
					local m = if i % 2 == v % 2 then pt((i - 0.5) / n, s * wide, y + sag, t) else pt((i - 0.5) / n, 0, y + sag + s * wide, t)
					local h, d = (m - (p + q) / 2) * 4 / 3, (q - p) / 3
					return p, q, 0.42, 0.42, d + h, d - h, (d + h).Magnitude
				end })
			end
		end
	end
	function ROAD.steps(S, pt, L, W, life, v, e)
		local P = S.P
		local n = num(S, 6 + v % 2, 3)
		for i = 1, n do
			local q = (i - 0.4) / n
			local h = clamp(W * (0.45 + 0.85 * q), 2.5, 9)
			local t0 = q * 0.3
			line(S, { t0 = t0, life = life * 0.75, soft = true, le = 0.16, b = 1.8, c0 = P.hue:Lerp(P.deep, 0.3), c1 = P.hot, a = FALL, f = function(k, t)
				local up = h * out3(t / 0.1)
				return pt(q, 0, -0.16 * h, 0), pt(q, 0, up * 1.15, 0), W * 0.44 * (1 - k * 0.5), W * 0.28 * (1 - k * 0.6)
			end })
			for _, s in sides(S) do
				line(S, { t0 = t0, life = life * 0.7, segs = 8, le = 0.35, b = 2.5, c0 = P.hot, c1 = P.hue, a = FALL, f = function(k, t)
					local g = out3(t / 0.12)
					local p, r = pt(q, s * W * 0.1, 0.2, 0), pt(q, s * W * (0.3 + 0.18 * g), h * 0.75 * g * (1 - k * k), 0)
					local a, b = UP + (r - p) * 0.05, (r - p) - UP * h * 0.2
					return p, r, 0.95, 0.05, a, b, h * 0.3 * g
				end })
			end
		end
		local _ = e
	end
	B.ROAD = ROAD
	local ENDS = { beam = true, coil = true, frames = true, thrusts = true }

	-- ══ what is left: thin, low, soon gone ══
	local function left(S: any, at: Vector3, R: number, life: number)
		local P, el = S.P, S.P.element
		local function small(n: number, h: number, w: number)
			local m = num(S, n, 1)
			for i = 1, m do
				local d = S.way(i * 2.4 + S.num * 1.7)
				MOTIF[el](S, at + d * R * (0.35 + 0.5 * S.r()), d, h * (0.8 + S.r() * 0.5), w, life * (0.8 + S.r() * 0.2), S.r() * 0.1, i)
			end
		end
		local s = clamp(R * 0.1, 1.2, 2.4)
		if el == "fire" or el == "earth" or el == "physical" or el == "lightning" then
			local n = num(S, 5, 2)
			for i = 1, n do
				local a = (i + S.r() * 0.5) / n * TAU
				local g = at + UP * 0.12
				stroke(S, g + S.way(a) * R * 0.12, g + S.way(a + (S.r() - 0.5) * 0.4) * R * (0.6 + S.r() * 0.25), 0.8, 0.05, { life = life, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.45), a = { { 0, 0.85 }, { 0.6, 0.75 }, { 1, 0 } }, grow = 0.08, bow = (S.r() - 0.5) * 0.4 })
				if el ~= "earth" and S.tier ~= "low" then
					stroke(S, g + S.way(a) * R * 0.12 + UP * 0.02, g + S.way(a) * R * 0.5 + UP * 0.02, 0.35, 0.04, { life = life * 0.8, le = 0.6, b = 2.8, heat = function(k)
						return X.heat(P, 0.15 + k * 0.7)
					end, grow = 0.1 })
				end
			end
			if el == "fire" then
				small(2, s * 1.1, 0.8)
				fill(S, "embers", at, R * 0.6, 16, P.accent, s, { spots = 3 })
			elseif el == "lightning" then
				small(2, s * 1.3, 0.7)
			else
				fill(S, "dust", at, R * 0.6, 12, (X.blows().surface(at)), s * 1.2, { spots = 3 })
			end
		elseif el == "frost" then
			small(4, s * 1.4, 0.8)
			fill(S, "flakes", at, R * 0.7, 14, P.hot, s, { spots = 3, y = 2.4 })
		elseif el == "holy" or el == "sound" then
			for i = 1, num(S, 2, 1) do
				ringY(S, at + UP * 0.13, function(k: number)
					return R * (0.4 + i * 0.18 + k * 0.1)
				end, 0.4, { n = 5, thin = true, span = 0.7, spin = if i == 1 then 0.8 else -0.8, life = life, a = HOLD })
			end
			fill(S, "motes", at, R * 0.8, 18, P.hot, s, { spots = 4 })
		elseif el == "void" or el == "blood" then
			local n = num(S, 5, 2)
			for i = 1, n do
				local d = S.way(i * 2.4)
				local p = at + d * R * (0.25 + 0.55 * S.r())
				bow(S, p, p + UP * s * 2.2, side(d), 0.6, 0.8, 0.04, { life = life, a = HOLD, grow = 0.3, le = 0.08, b = 1.3, c0 = P.deep, c1 = P.hue })
			end
			fill(S, "ash", at, R * 0.6, 14, P.hue, s, { spots = 3 })
		elseif el == "venom" then
			small(3, s * 1.2, 0.8)
			fill(S, "bubbles", at, R * 0.6, 18, P.hue, s, { spots = 3 })
		elseif el == "wind" then
			for i = 1, num(S, 3, 1) do
				ringY(S, at + UP * (0.2 + i * 0.12), function(k: number)
					return R * (0.35 + i * 0.14 + k * 0.12)
				end, 0.65, { n = 2, least = 1, thin = true, span = 0.5, turn = i * 2, spin = 2.4 - i * 0.4, life = life, a = HOLD })
			end
			fill(S, "leaves", at, R * 0.7, 14, P.hot, s, { spots = 3, y = 1.6 })
		elseif el == "water" then
			for i = 1, num(S, 2, 1) do
				ringY(S, at + UP * 0.12, function(k: number)
					return R * (0.12 + 0.65 * k) * (0.7 + i * 0.15)
				end, 0.4, { n = 5, t0 = (i - 1) * 0.14, life = life - (i - 1) * 0.14, a = HOLD, c0 = P.hot, c1 = P.hue })
			end
			fill(S, "drips", at, R * 0.6, 14, P.hot, s * 0.8, { spots = 3, y = 3 })
		elseif el == "grave" then
			small(4, s * 1.5, 0.8)
			fill(S, "motes", at, R * 0.7, 12, P.hue, s, { spots = 3 })
		elseif el == "life" then
			small(3, s * 1.4, 0.6)
			fill(S, "leaves", at, R * 0.7, 12, P.accent, s, { spots = 3, y = 1.6 })
		else
			small(2, s * 1.5, 0.6)
			fill(S, "motes", at, R * 0.7, 16, P.hot, s, { spots = 4 })
		end
	end

	-- ══ the parts UltFx asks for ══
	-- (how long all of one is there: a little longer the higher its rank)
	local function whole(I: any): number
		return 0.95 + clamp(I.tier or 1, 1, 6) * 0.07
	end
	local function high_(R: number): number
		return clamp(R * 0.64, 5, 16)
	end
	local function begin(I: any, life: number, share: number?): any
		local P = K.look(I)
		local S = K.scene(P, life, share)
		K.sector(S, I)
		return S
	end
	local function plain(S: any)
		S.arc, S.way = nil, round
	end
	local function hit(I: any, S: any, at: Vector3, k: number)
		if S.P.me then
			Fx.shake(0.1 * k)
		else
			Fx.shakeAt(at, 0.08 * k, 40)
		end
	end
	local function follow(S: any, I: any, at: Vector3)
		if I.caster then
			S.go = function()
				local now = I.caster()
				return V(now.X - at.X, 0, now.Z - at.Z)
			end
		end
	end
	-- (figures that lie low: with them the element's own shapes stand taller, and more of them)
	local LOW = { rings = true, star = true, web = true, lattice = true, clock = true, eye = true, wheel = true, pull = true, cross = true, crescent = true, horn = true, steps_ = true }
	local function garnish(S: any, at: Vector3, R: number, T: number, life: number, n: number, fig: string?)
		-- (a few of the element's own shapes just inside its edge)
		local low = fig ~= nil and LOW[fig]
		local m = num(S, if low then n * 1.8 else n, 1)
		for i = 1, m do
			local d = S.way((i + 0.3) / m * TAU + S.num)
			local h = clamp(T * (if low then 0.9 else 0.55), 1.8, if low then 9 else 5.5) * (0.75 + 0.5 * S.r())
			MOTIF[S.P.element](S, at + d * R * 0.86, d, h, clamp(h * 0.26, 0.5, 1.5), life * 0.9, 0.08 + S.r() * 0.08, i)
		end
	end

	function B.call(I: any, t: number)
		local S = begin(I, t + 0.15, 0.36)
		plain(S)
		local P, m = S.P, markOf(I)
		local at = feet(I, I.at)
		follow(S, I, at)
		local kind, a, b = K.reach(I)
		tell("call", I, at, 4.4)
		edge(S, m.edge, at, 4.2, t + 0.12, { run = max(0.1, t * 0.7), k = 0.9, a = { { 0, 0 }, { 0.3, 0.9 }, { 0.85, 1 }, { 1, 0 } } })
		if kind == "lane" then
			local d, n = S.dir, side(S.dir)
			for _, s in { -1, 1 } do
				stroke(S, at + n * s * b * 0.5 + d * 2 + UP * 0.12, at + n * s * b * 0.5 + d * a * 0.96 + UP * 0.12, 0.35, 0.1, { life = t + 0.1, le = 0.28, b = 1.6, c0 = P.hue, c1 = P.hot, grow = t * 0.7, a = { { 0, 0.6 }, { 0.8, 0.8 }, { 1, 0 } } })
			end
		end
		for i = 1, num(S, 5, 1) do
			local a0 = i / 5 * TAU + S.num
			line(S, { t0 = t * 0.4 * S.r(), life = t * 0.6 + 0.1, segs = 1, le = 0.5, b = 2.4, c0 = P.hot, c1 = P.hue, a = { { 0, 0 }, { 0.3, 0.8 }, { 1, 0 } }, f = function(k)
				local p = at + round(a0 + k * 0.7) * (4 - k * 1.4)
				return p + UP * (0.2 + k * 1.6), p + UP * (1 + k * 4), 0.26, 0.03
			end })
		end
		Fx.light(at + UP, P.hot, 1.8, 7, 14, t + 0.1)
	end
	function B.burst(I: any, at: Vector3, R: number, o: any?)
		o = o or {}
		local m = markOf(I)
		local life = whole(I) * (o.long or 1)
		local lead = if o.sky then 0.2 else 0
		local S = begin(I, lead + life + 0.05)
		if not o.fan then
			plain(S)
		end
		S.hollow = o.self
		if o.follow then
			follow(S, I, at)
		end
		local P, T = S.P, high_(R)
		if lead > 0 then
			-- (out of the sky onto it)
			local from = at + UP * 46 - S.dir * 12
			line(S, { life = lead + 0.1, soft = true, le = 0.35, b = 2.3, c0 = P.hot, c1 = P.hue, a = { { 0, 0.7 }, { 0.7, 1 }, { 1, 0 } }, f = function(_, t)
				local k = clamp(t / lead, 0, 1)
				local head = from:Lerp(at, k * k)
				return head, head:Lerp(from, 0.4 * (1 - k * 0.4)), clamp(R * 0.2, 1.4, 4), 0.3
			end })
		end
		local function land()
			if S.over then
				return
			end
			tell("land", I, at, R)
			edge(S, m.edge, at, R, life * 0.85)
			DISC[o.fig or m.fig](S, at, R, T, life * 0.86, m.v)
			if m.fig ~= "slabs" then
				garnish(S, at, R, T, life * 0.85, 4, m.fig)
			end
			Fx.light(at + UP * 2.5, P.hot, 2.6, R * 0.5, min(30, 6 + R), 0.35)
			hit(I, S, at, 1)
		end
		if lead > 0 then
			Fx.later(lead, land)
		else
			land()
		end
		Fx.later(lead + life * 0.36, function()
			if not S.over then
				tell("left", I, at, R)
				left(S, at, R, life * 0.62)
			end
		end)
	end
	-- (one that follows close on another: the same figure again, quicker, with half of it, and turned: its
	-- cousin of the next one)
	local turns: { [string]: number } = {}
	function B.again(I: any, at: Vector3, R: number, k: number?)
		local S = begin(I, 0.7, 0.62)
		plain(S)
		local m = markOf(I)
		local id = tostring(I.def.id)
		turns[id] = ((turns[id] or 0) + 1) % 4
		S.hollow = (at - feet(I, I.at)).Magnitude < 4 and I.def.center ~= "aim"
		S.q *= 0.62
		tell("land", I, at, R)
		edge(S, m.edge, at, R, 0.5, { light = true, k = 0.85 })
		DISC[m.fig](S, at, R, high_(R) * 0.85, 0.65, (m.v + turns[id]) % 4)
		hit(I, S, at, 0.35 * min(1, k or 1))
	end
	-- (it works for a while: its rim stands as long as it does, and now and then something of it comes up)
	function B.stand(I: any, at: Vector3, R: number, seconds: number, o: any?)
		o = o or {}
		local m = markOf(I)
		local T = clamp(seconds, 0.8, 14)
		local life = min(whole(I), T)
		local S = begin(I, T + 0.7)
		plain(S)
		S.hollow = o.self
		if o.follow then
			follow(S, I, at)
		end
		tell("land", I, at, R)
		edge(S, m.edge, at, R, T, { still = true, k = 0.9, a = { { 0, 0 }, { min(0.5, 0.15 / T), 1 }, { 1 - min(0.3, 0.3 / T), 0.8 }, { 1, 0 } } })
		DISC[m.fig](S, at, R, high_(R), life, m.v)
		hit(I, S, at, 0.7)
		local every, i = clamp(T / 6, 0.8, 1.6), 0
		local function more()
			if S.over or S.t > T - 0.6 then
				return
			end
			i += 1
			S.num += 1
			garnish(S, at, R * (0.55 + 0.4 * S.r()), high_(R) * 0.8, 0.9, 4)
			Fx.later(every, more)
		end
		Fx.later(life * 0.8, more)
		Fx.later(T - 0.15, function()
			if not S.over then
				tell("left", I, at, R)
				left(S, at, R, 0.8)
			end
		end)
	end
	function B.lane(I: any, from: Vector3, d: Vector3, L: number, W: number, o: any?): any
		o = o or {}
		local m = markOf(I)
		local stays = o.hold and (o.wall or o.steer)
		local life = if stays then clamp(o.hold, 0.6, if o.wall then whole(I) else 3) else whole(I) * 0.8
		local run = clamp(o.run or L * 0.002, 0.06, 3)
		if o.run then
			life = max(life, run + 0.35)
		end
		local over = if o.wall and o.hold then clamp(o.hold, life, 8) else life
		local S = begin(I, over + 0.5, o.share)
		plain(S)
		S.dir = d
		local P = S.P
		local base, way, was = from, d, -1
		local function frame(): (Vector3, Vector3)
			if o.steer and was ~= S.t then
				was = S.t
				local root = I.model and I.model:FindFirstChild("HumanoidRootPart")
				if o.wheel then
					local a = S.t / life * TAU
					way = V(d.X * cos(a) - d.Z * sin(a), 0, d.X * sin(a) + d.Z * cos(a))
				elseif root then
					way = flat(root.CFrame.LookVector)
				end
				if root then
					base = V(root.Position.X, from.Y, root.Position.Z)
				end
			end
			return base, way
		end
		local function pt(q: number, off: number, y: number, _: number): Vector3
			local b, w = frame()
			return b + w * L * q + side(w) * off + UP * y
		end
		local function e(t: number): number
			return if o.run then clamp(t / run, 0.02, 1) else out3(t / run)
		end
		tell("land", I, from + d * L, L)
		-- (its true width, along the floor)
		if o.steer then
			hoop(S, { at = from + UP * 0.14, r = L, w = 0.5, n = 6, least = 3, span = 0.55, spin = 0.6, life = life, c0 = P.hue, c1 = P.hot, le = 0.28, b = 1.9, a = HOLD })
		else
			local n = side(d)
			for _, s in { -1, 1 } do
				stroke(S, from + n * s * W * 0.5 + UP * 0.13, from + n * s * W * 0.5 + d * L + UP * 0.13, 0.5, 0.42, { life = over, le = 0.28, b = 2.1, c0 = P.hot, c1 = P.hue, grow = run, a = { { 0, 1 }, { 1 - min(0.4, 0.3 / over), 0.8 }, { 1, 0 } } })
			end
		end
		ROAD[m.road](S, pt, L, W, life, m.v, e)
		if not o.steer then
			-- (its element beside it, and where it ends)
			local k = num(S, 4, 1)
			for i = 1, k do
				local q = (i - 0.3) / k
				local s = if i % 2 == 0 then 1 else -1
				local h = clamp(W * 0.42, 1.6, 4.4)
				MOTIF[P.element](S, from + d * L * q + side(d) * s * W * 0.5, side(d) * s, h, clamp(h * 0.24, 0.5, 1.3), life * 0.85, 0.04 + q * max(0.14, if o.run then run else 0), i)
			end
			if not o.wall and ENDS[m.road] then
				hoop(S, { at = from + d * L + UP * high(W), normal = d, r = function(k_: number)
					return W * (0.2 + 0.4 * out3(k_ * 1.4))
				end, w = 0.6, n = 4, least = 0, t0 = run, life = 0.4, c0 = P.hot, c1 = P.hue, le = 0.4, b = 2.6 })
			end
		end
		hit(I, S, from, 0.7)
		Fx.later(if o.wall then over - 0.2 else life * 0.6, function()
			if S.over then
				return
			end
			tell("left", I, from + d * L, L)
			local b, w = frame()
			local n = side(w)
			for i = 1, num(S, 3, 1) do
				local q = (i - 1) / 3
				bow(S, b + w * L * (q + 0.02) + n * W * 0.12 * (if i % 2 == 0 then 1 else -1) + UP * 0.12, b + w * L * (q + 0.32) + UP * 0.12, n, W * 0.05, 0.7, 0.08, { life = 0.6, grow = 0.06, slim = 0.1, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.4), c1 = P.dark:Lerp(BLACK, 0.4), a = { { 0, 0.8 }, { 1, 0 } } })
			end
			fill(S, if P.element == "fire" then "embers" elseif P.element == "frost" then "flakes" elseif P.element == "earth" or P.element == "physical" then "dust" else "motes", b + w * L * 0.5, L * 0.4, 12, if P.element == "earth" or P.element == "physical" then (X.blows().surface(from)) else P.hot, clamp(W * 0.14, 1, 2), { spots = 3 })
		end)
		return S
	end
	function B.link(I: any, a: Vector3, b: Vector3, seconds: number, share: number?)
		local S = begin(I, seconds + 0.55, (share or 0.3) * 1.3)
		plain(S)
		local P, m = S.P, markOf(I)
		local d = b - a
		local L = max(1, d.Magnitude)
		tell("land", I, feet(I, b), 5)
		local n = side(flat(d))
		if m.road == "chain" or m.road == "zig" or m.road == "coil" then
			-- (its own kind of cord)
			ROAD[m.road](S, function(q: number, off: number, y: number)
				return a + d * q + n * off * 0.6 + UP * (y - high(5)) * 0.6
			end, L, 5, seconds, m.v, function(t: number)
				return out3(t / 0.1)
			end)
		else
			for i = 0, 1 do
				line(S, { life = seconds, segs = 10, le = 0.32, b = 2.4, c0 = if i == 0 then P.hue else P.accent, c1 = P.hot, a = HOLD, f = function(_, t)
					local sway = (n * sin(t * 11 + i * pi) + UP * cos(t * 9 + i * pi)) * min(3, L * 0.1)
					local e = a + d * out3(t / 0.1)
					return a, e, 0.7, 0.35, d.Unit * L + sway * 2, d.Unit * L - sway * 2, L * 0.3
				end })
			end
		end
		ringY(S, feet(I, b) + UP * 0.14, function(_: number, t: number)
			return 0.8 + 3 * out3(t / 0.2)
		end, 0.5, { n = 4, life = seconds, a = HOLD, spin = 1.5, span = 0.8 })
		Fx.later(seconds * 0.75, function()
			if not S.over then
				tell("left", I, feet(I, b), 4)
				left(S, feet(I, b), 4, 0.6)
			end
		end)
	end
	-- (waiting for it: its rim, thin)
	function B.wait_(I: any, at: Vector3, R: number, seconds: number)
		local T = clamp(seconds, 0.3, 14)
		local S = begin(I, T + 0.05, 0.24)
		plain(S)
		local m = markOf(I)
		edge(S, m.edge, at, R, T, { still = true, light = true, k = 0.75, run = min(0.35, T * 0.5), a = { { 0, 0 }, { min(0.4, 0.15 / T), 0.8 }, { 1 - min(0.3, 0.2 / T), 0.7 }, { 1, 0 } } })
		stick(S, at + UP * clamp(R * 0.4, 2.6, 6), at + UP * 0.3, 0.05, 0.6, { life = T, a = HOLD, slim = 0, le = 0.4, b = 2.4, c0 = S.P.hue, c1 = S.P.hot })
	end
	function B.patch(I: any, at: Vector3, R: number, seconds: number)
		local life = clamp(seconds, 0.6, 3)
		local S = begin(I, life + 0.05, 0.25)
		plain(S)
		tell("left", I, at, R)
		left(S, at, R, life)
	end
	-- (strength lent, a wound closed, a guard put up: round the one who has it, and it goes with them)
	local function round_(I: any, at: Vector3, R: number, seconds: number)
		local ab = I.def
		local wide = tonumber(ab.radius)
		local life = whole(I) * 1.1
		local T = clamp(seconds, life, 12)
		local S = begin(I, T + 0.55)
		plain(S)
		S.hollow = true
		follow(S, I, at)
		local m = markOf(I)
		tell("land", I, at, R)
		local r = if wide then R else 4.6
		edge(S, m.edge, at, r, life, { run = 0.3 })
		DISC[m.fig](S, at, max(r, 6), clamp(high_(r), 5, 12), life, m.v)
		garnish(S, at, max(r, 5) * 0.95, high_(r), life, 3, m.fig)
		if T > life + 0.6 then
			-- (as long as it lasts: a thin ring at their feet)
			hoop(S, { at = at + UP * 0.13, r = if wide and wide < 24 and (ab.kind == "shield" or ab.kind == "zone") then wide * 0.99 else 3.3, w = 0.34, n = 5, least = 2, span = 0.62, spin = 0.9, t0 = life * 0.8, life = T - life * 0.8, a = { { 0, 0 }, { 0.06, 0.8 }, { 0.92, 0.7 }, { 1, 0 } }, c0 = S.P.hue, c1 = S.P.hot, le = 0.28, b = 1.9 })
		end
		Fx.light(at + UP * 2.5, S.P.hot, 2, 8, 20, 0.6)
		Fx.later(life * 0.62, function()
			if not S.over then
				tell("left", I, at, R)
				left(S, at, max(r, 5), 0.8)
			end
		end)
	end
	function B.sun(I: any, at: Vector3, R: number, seconds: number)
		round_(I, at, if tonumber(I.def.radius) then R else 4.6, seconds)
	end
	B.dome = round_
	function B.roar(I: any, at: Vector3, R: number)
		B.burst(I, at, R, { self = true })
	end
	function B.gate(I: any, at: Vector3, R: number)
		B.burst(I, at, tonumber(I.def.radius) or min(R, 8), {})
	end
	function B.thrown(I: any, a: Vector3, b: Vector3, time: number)
		local S = begin(I, time + 0.25, 0.2)
		local P, m = S.P, markOf(I)
		local d = (b - a).Unit
		local n = side(flat(d))
		local function head(t: number): Vector3
			return a:Lerp(b, clamp(t / time, 0, 1))
		end
		line(S, { life = time + 0.12, soft = true, le = 0.28, b = 2, c0 = P.hue, c1 = P.hue, a = { { 0, 0.9 }, { 0.85, 1 }, { 1, 0 } }, f = function(_, t)
			local h = head(t)
			return h + d * 0.8, h - d * min(9, (h - a).Magnitude * 0.6), 2, 0.4
		end })
		line(S, { life = time + 0.1, segs = 1, le = 0.6, b = 3, c0 = P.hot, c1 = P.accent, a = { { 0, 1 }, { 0.85, 1 }, { 1, 0 } }, f = function(_, t)
			local h = head(t)
			return h + d * 1.2, h - d * min(5, (h - a).Magnitude * 0.5), 0.9, 0.05
		end })
		for _, s in { -1, 1 } do
			-- (barbs, or a tail that winds)
			line(S, { life = time + 0.1, le = 0.35, b = 2.4, c0 = P.hot, c1 = P.hue, a = { { 0, 1 }, { 0.85, 1 }, { 1, 0 } }, f = function(_, t)
				local h = head(t)
				local out = if m.v % 2 == 0 then n * s else n * s * cos(t * 14) + UP * s * sin(t * 14)
				return h + d, h - d * 3 + out * 1.5, 0.05, 0.6, -d + out * 0.6, -d - out * 0.2, 1.3
			end })
		end
	end
	local _ = { H, solid, WHITE, floor }
	return B
end
