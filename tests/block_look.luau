-- what a player would call "just a block", among the parts an effect has out right now:
--   lit    a Neon part bigger than a spark that is not hidden behind a beam of light (client/FxShipped.wear)
--   cube   a solid that is a plain cube (a summoned figure's own blocks are its body: "Figure")
-- look(folder, skip(part)) -> { { part = "name", kind = "lit" | "cube", text } }
return function(folder: any, skip: ((any) -> boolean)?): { any }
	local out = {}
	for _, d in folder:GetDescendants() do
		if d:IsA("Part") and d.Transparency < 0.95 and not d:GetAttribute("Worn") and not (skip and skip(d)) then
			local s = d.Size
			local L, low = math.max(s.X, s.Y, s.Z), math.min(s.X, s.Y, s.Z)
			local mid = s.X + s.Y + s.Z - L - low
			local shape = d.Shape.Name
			-- (client/CombatFx's Round: the engine's own sphere on a plain part. It is drawn round, everywhere)
			local m = d:FindFirstChildOfClass("SpecialMesh")
			if m and m.MeshType.Name == "Sphere" then
				shape = "Ball"
			end
			local text = string.format("%s %s %s %.1fx%.1fx%.1f", d.Name, d.Material.Name, shape, L, mid, low)
			if d.Material.Name == "Neon" and ((shape ~= "Ball" and L > 0.5) or (shape == "Ball" and L > 1.7)) then
				table.insert(out, { kind = "lit", text = text })
			elseif d.Name ~= "Figure" and shape == "Block" and L < mid * 1.7 and low > L * 0.4 and L > 0.4 and d.Transparency < 0.45 then
				table.insert(out, { kind = "cube", text = text })
			end
		end
	end
	return out
end
