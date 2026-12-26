--[[
	PLAYS OF BLADE AND BODY, DRAWN (BitLeveling, ORIGINAL). server/HunterLive/PlaysBlades does them;
	every beat it says ({ fx = "play", play, form, ev, at?, to?, dir?, ... }) comes to ON[play][ev](d, I).
	d: the message. I: what a drawing needs (I.at, I.to, I.dir, I.radius, I.pal, I.caster(), I.ground(at)).
	K: client/SkillFx's tools in the caster's own hand (client/FxHands). T: client/PlayFx's: stand, drop,
	solid, bar, edge, up, land, small, points, made, layBar, turn, model.
]]
return function(ON: { [string]: { [string]: (any, any) -> () } }, _BODY: any, K: any, T: any)
	local V = Vector3.new

	ON.thread = {
		fix = function(d, I)
			-- (a peg in the floor, and a wire that runs from it to your hand for as long as it waits)
			local at = I.ground(I.at)
			local peg = T.bar(at, at + V(0, 3.4, 0), 0.34, I.pal.dark or I.pal.glow, d.left, Enum.Material.Metal)
			local wire = T.bar(at + V(0, 3, 0), at + V(0, 3, 1), 0.12, I.pal.core, d.left, Enum.Material.Neon, 0.15)
			local under = T.bar(at + V(0, 0.1, 0), at + V(0, 0.1, 1), 0.2, I.pal.glow, d.left, Enum.Material.Neon, 0.55)
			T.stand(d, "wire", { peg, wire, under }, d.left, function(h, _dt, _t)
				local me = I.caster()
				local g = I.ground(me)
				T.layBar(h.parts[2], at + V(0, 3, 0), me + V(0, 0.6, 0))
				T.layBar(h.parts[3], at + V(0, 0.1, 0), g + V(0, 0.1, 0))
			end)
			K.sound("cast", I.at, 0.4, 1.3)
		end,
		pull = function(d, I)
			T.drop(d.n, "wire", 0.1)
			local a, b = I.ground(I.at), I.ground(I.to)
			for i = 0, 2 do
				K.slash(a + V(0, 1.4 + i * 1.3, 0), b + V(0, 1.4 + i * 1.3, 0), I.pal.core, 1.1 - i * 0.25, 0.26 + i * 0.05)
			end
			T.land(I, (I.at + I.to) / 2, math.clamp((I.to - I.at).Magnitude / 2, 4, 14), 1)
			T.small(I, I.to)
		end,
	}
end
