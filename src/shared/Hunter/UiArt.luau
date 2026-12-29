--[[
	UI ART IDS (BitLeveling): the art pieces the screens can wear, by name (client/UI/Art.luau
	places them). WRITTEN BY tools/ui/art/uiart.py FROM tools/ui/art/manifest.json: change the
	manifest (or run the tool) and this follows; don't edit it by hand.

	id = 0 means not published: the screen keeps its drawn style (Kit), so the game looks right
	either way. Nothing is drawn with art at all until Config.uiArt is true.
	  id          the IMAGE asset id (not a Decal's id)
	  size        the PNG's pixels; aspect = width / height
	  slice       the nine-slice centre { x0, y0, x1, y1 } in the PNG's pixels (none: keep the
	              aspect ratio); sliceScale sizes the corners on screen
	  use         "panel" | "button" | "icon"
	  tint        a Theme color name or { r, g, b } the art is multiplied by
	  fallback    another piece to use while this one has no id
	Publish: python3 tools/studio_bridge/bridge.py import ui (Studio), the plugin's MESH KIT >
	"UI art", python3 tools/ui/art/uiart.py upload (Open Cloud) or uiart.py set NAME=ID.
]]
return {
	pieces = {
		button_primary = {
			id = 0,
			size = { 0, 0 },
			aspect = 0,
			sliceScale = 1,
			use = "button",
		},
		panel_prompt = {
			id = 0,
			size = { 0, 0 },
			aspect = 0,
			sliceScale = 1,
			use = "panel",
		},
		panel_tip = {
			id = 0,
			size = { 0, 0 },
			aspect = 0,
			sliceScale = 1,
			use = "panel",
			fallback = "panel_prompt",
		},
	},
}
