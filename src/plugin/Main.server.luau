--[[
	BITLEVELING STUDIO (a Roblox Studio plugin). Built by tools/plugin/build_plugin.luau into
	build/BitLevelingStudio.rbxmx: put that file in your Studio Plugins folder (Studio: Plugins
	tab > Plugins Folder) and restart Studio. A "BitLeveling" button appears on the Plugins tab.
	See src/plugin/Lib/App.luau for what the panel does.

	Dragged into a place instead (Workspace.BitLevelingStudio), this script runs as a game script:
	it does nothing but say so (every game script inside it was switched off by the build), and the
	game's server says it again in Studio's health block.
]]

if not plugin then
	-- (in a running game, not Studio's plugin host: the plugin was put inside the place)
	pcall(function()
		warn(
			"[BitLeveling] The BitLeveling Studio plugin is INSIDE this place ("
				.. script.Parent:GetFullName()
				.. "). Stop, delete it from the Explorer, and install it as a plugin: Plugins tab > Plugins Folder, put BitLevelingStudio.rbxmx there, restart Studio (or right-click it in the Explorer > Save as Local Plugin, then delete it). See HOW_TO.txt."
		)
	end)
	return
end
local App = require(script.Parent:WaitForChild("Lib"):WaitForChild("App"))
App.start(plugin, script.Parent)
