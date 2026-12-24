--[[
	WHAT THE MOD MENU KNOWS BY NAME (client, admins only). The server sends the menu as data
	(server/AdminTools/Actions); this makes one flat list of everything in it, and finds things in
	it by a few letters. No GUI here: tests/mod_menu_check runs it as it is.

		Index.build(cat) -> index          every action, every button in a row, every line of a list
		Index.find(index, text, most?) -> { entry }     the best first
		Index.payload(entry, knobs, value?) -> table    what is sent for it
		Index.children(index, action) -> { entry }      the lines of an action's list

	An entry: { id, a = its action, n = name, low = the words it is found by, ... }.
]]

local Index = {}

local function lower(s: any): string
	return string.lower(tostring(s or ""))
end

function Index.build(cat: any): any
	local index = { all = {}, byId = {}, of = {}, group = {}, cat = cat }
	local function put(e: any)
		table.insert(index.all, e)
		index.byId[e.id] = e
	end
	local groupName = {}
	for _, g in cat.menu.groups do
		groupName[g.id] = g.name
		index.group[g.id] = {}
	end
	for _, a in cat.menu.actions do
		local words = lower(a.w) .. " " .. lower(a.s) .. " " .. lower(groupName[a.g])
		local base = { id = a.id, a = a, n = a.n, s = a.s, low = lower(a.n), more = words }
		-- (a row of buttons with nothing of its own to press is found by its buttons)
		base.alone = a.chips == nil or a.inp ~= nil
		put(base)
		table.insert(index.group[a.g], base)
		for i, c in a.chips or {} do
			put({ id = a.id .. "/" .. i, a = a, n = c[3] or (a.n .. ": " .. c[1]), short = c[1], s = groupName[a.g], patch = c[2], low = lower(c[3] or (a.n .. " " .. c[1])), more = words .. " " .. lower(c[4]) })
		end
		for i, c in a.also or {} do
			put({ id = a.id .. "+" .. i, a = a, n = c[2], s = groupName[a.g], patch = c[1], low = lower(c[2]), more = words })
		end
		if a.list then
			index.of[a.id] = Index.lines(index, a, groupName[a.g], words)
			for _, e in index.of[a.id] do
				put(e)
			end
		end
	end
	return index
end

function Index.lines(index: any, a: any, group: string?, words: string?): { any }
	local out = {}
	for _, item in index.cat[a.list] or {} do
		local name = item.name or item.code or item.id
		local full = if a.each then string.gsub(a.each, "%%s", (string.gsub(name, "%%", "%%%%"))) else a.n .. ": " .. name
		table.insert(out, { id = a.id .. ":" .. tostring(item.id or item.code), a = a, item = item, n = full, short = name, s = item.sub or item.desc or item.how or group, low = lower(full), key = lower(name), more = lower(item.id) .. " " .. (words or "") })
	end
	return out
end

function Index.children(index: any, a: any): { any }
	if a.fresh or not index.of[a.id] then
		index.of[a.id] = Index.lines(index, a)
	end
	return index.of[a.id]
end

-- how well an entry answers what was typed (nil: it doesn't)
local function score(e: any, q: string, words: { string }): number?
	local low, key = e.low, e.key
	local s = 0
	if key == q then
		s = 190
	elseif key and string.sub(key, 1, #q) == q then
		s = 118
	elseif low == q then
		s = 200
	elseif string.sub(low, 1, #q) == q then
		s = 120
	elseif string.find(low, " " .. q, 1, true) then
		s = 90
	elseif string.find(low, q, 1, true) then
		s = 60
	else
		for _, w in words do
			local at = string.find(low, w, 1, true)
			if at then
				s += if at == 1 or string.sub(low, at - 1, at - 1) == " " then 20 else 10
			elseif string.find(e.more, w, 1, true) then
				s += 4
			else
				return nil
			end
		end
	end
	-- (a plain action before one line of a long list; a short name before a long one)
	if not e.item then
		s += 12
	end
	return s - math.min(#low, 60) * 0.1
end

local UNIT = { k = 1e3, m = 1e6, b = 1e9 }
function Index.find(index: any, text: string, most: number?): { any }
	local q = string.gsub(string.gsub(lower(text), "^%s+", ""), "%s+$", "")
	if q == "" then
		return {}
	end
	local function run(query: string, want: ((any) -> boolean)?): { any }
		local words = string.split(query, " ")
		local hits = {}
		for _, e in index.all do
			if (e.alone ~= false) and (want == nil or want(e)) then
				local s = score(e, query, words)
				if s then
					e.hit = s
					table.insert(hits, e)
				end
			end
		end
		table.sort(hits, function(a, b)
			if a.hit ~= b.hit then
				return a.hit > b.hit
			end
			return a.low < b.low
		end)
		return hits
	end
	local out = {}
	-- "money 5000": the number goes into the box of what the words name
	local head, digits, unit = string.match(q, "^(.-)%s+(%d[%d,%.]*)([kmb]?)$")
	local number = digits and tonumber((string.gsub(digits, ",", "")))
	if head and head ~= "" and number then
		for _, h in run(head, function(e)
			return e.a.inp ~= nil and not e.a.inp[3] and not e.patch and not e.item
		end) do
			if h.hit > 60 or #out < 2 then
				table.insert(out, { id = h.id, a = h.a, n = h.n .. " " .. digits .. unit, s = h.s, value = number * (UNIT[unit] or 1), of = h })
			end
		end
	end
	for _, h in run(q) do
		if #out >= (most or 120) then
			break
		end
		table.insert(out, h)
	end
	return out
end

-- what is sent: the action's own fields, the page's settings it uses, the button or the line picked,
-- and what was typed
function Index.payload(e: any, knobs: { [string]: any }, value: any?): any
	local a = e.a
	local p = table.clone(a.p or {})
	for _, id in a.k or {} do
		local v = knobs[id]
		if v ~= nil and p[id] == nil and not (id == "rank" and v == 0) then
			p[id] = v
		end
	end
	for k, v in e.patch or {} do
		p[k] = v
	end
	if e.item then
		p[a.key or "id"] = e.item.id or e.item.code
	end
	local v = if value ~= nil then value else e.value
	if a.inp and v ~= nil and e.patch == nil then
		p[a.inp[1]] = v
	elseif a.inp and a.inp[3] and v ~= nil then
		p[a.inp[1]] = v
	end
	return p
end

return Index
