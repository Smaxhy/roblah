local fs = require("@lune/fs")
local Rig = require("./rig")
local h = Rig.boot("pc", { verbose = false })
local pending = {}
Rig.run(h, function(h)
	local Server = h.require(h.serverRoot)
	Server.start()
	local okH, r = pcall(h.call, "hello")
	print("hello", okH, if type(r) == "table" then tostring(r.ok) .. " " .. tostring(r.error) else r)
	local ok, err = pcall(h.startApp)
	print("startApp", ok, err)
	h.wait(2)
	for _, g in h.realPlayerGui:GetChildren() do
		print(g.Name, #g:GetDescendants())
	end
	local json, count = Rig.dump(h, "boot")
	print("dump", count)
	table.insert(pending, json)
end, function()
	for _, j in pending do
		fs.writeFile("tools/ui/shots/_boot.json", j)
	end
	pending = {}
end, 120)
for i, e in h.errors do
	if i < 12 then
		print("ERR", string.sub(e, 1, 500))
	end
end
print(#h.errors, "errors")
