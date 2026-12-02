--[[
	EFFECT TEXTURE IDS (BitLeveling): the image asset id of each combat effect texture drawn by
	tools/vfx/make_textures.py (tools/vfx/out/<name>.png). 0 = not published yet: the game then
	draws that effect with Roblox's own built-in particle textures, beams and parts instead (see
	client/CombatFx.luau, TEX), so it looks right either way and better once these are filled.

	Fill them in either way:
	  - in Roblox Studio: import the PNGs (Asset Manager > Bulk Import, or the Toolbox), copy each
	    one's IMAGE id (rbxassetid://<id> as an ImageLabel.Image shows it) here, by its file name
	  - with Open Cloud: tools/vfx/upload_textures.py --user <id> (or --group <id>) uploads them as
	    Decals, works out each decal's image id and writes it here (decals = the decal ids)
	A Decal's own asset id does NOT work as a texture at run time: it must be the image's id.
]]
return {
	textures = {
		glow = 0,
		dot = 0,
		flare = 0,
		burst = 0,
		ring = 0,
		ring_soft = 0,
		slash = 0,
		slash_trail = 0,
		trail = 0,
		streak = 0,
		spark = 0,
		ember = 0,
		smoke = 0,
		dust = 0,
		fire = 0,
		explosion = 0,
		lightning = 0,
		arc = 0,
		shard = 0,
		flake = 0,
		magic_circle = 0,
		glyph_ring = 0,
		crack = 0,
		scorch = 0,
		swirl = 0,
		vortex = 0,
		rays = 0,
		bubble = 0,
		drip = 0,
		leaf = 0,
		plus = 0,
		hex = 0,
		web = 0,
		star = 0,
		beam_energy = 0,
	},
	-- the Decal asset each texture was uploaded as (tools/vfx/upload_textures.py), for the record
	decals = {},
}
