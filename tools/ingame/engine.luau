-- (draft)
local Rig = require("../ui/rig")
local Engine = {}
local G = Rig.given

-- where the time goes (PROFILE=1)
local prof = {}
Engine.prof = prof
G.timed = function(co, key, f, ...)
	local t = os.clock()
	local a = table.pack(f(...))
	local d = os.clock() - t
	prof[key] = (prof[key] or 0) + d
	return table.unpack(a, 1, a.n)
end
if require("@lune/process").env.PROFILE then
	table.insert(Rig.more, { "	local ok, err = coroutine.resume(co, ...)\n	if not ok then\n		table.insert(errors", "	local __k = co_key(co) local ok, err = __rig.timed(co, __k, coroutine.resume, co, ...)\n	if not ok then\n		table.insert(errors" })
	table.insert(Rig.more, { "local function resume(co, ...)", "local function co_key(co) for i = 0, 6 do local ok, s, l, n = pcall(debug.info, co, i, 'sln') if ok and s and s ~= '[C]' and not string.find(s, 'harness') then return tostring(s) .. ':' .. tostring(n) .. ':' .. tostring(l) end end return string.match(debug.traceback(co), 'src[^\\n]*') or '?' end\nlocal function resume(co, ...)" })
	table.insert(Rig.more, { "			local co = coroutine.create(conn.fn)\n			resume(co, ...)", "			local co = coroutine.create(conn.fn)\n			__rig.timed(co, 'signal ' .. debug.info(conn.fn, 's') .. ':' .. debug.info(conn.fn, 'l'), resume, co, ...)" })
	table.insert(Rig.more, { "			local ok, err = pcall(fn, FRAME)", "			local ok, err = __rig.timed(nil, 'bound ' .. tostring(debug.info(fn, 's')) .. ':' .. tostring(debug.info(fn, 'l')), pcall, fn, FRAME)" })
end
function Engine.report(n)
	local list = {}
	for k, v in prof do table.insert(list, { k, v }) end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	for i = 1, math.min(n or 25, #list) do print(string.format("%8.3f  %s", list[i][2], list[i][1])) end
	table.clear(prof)
end
return Engine
