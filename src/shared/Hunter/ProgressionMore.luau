--[[
	MORE STARS FOR THE SUBCLASSES AND THE UPGRADES (BitLeveling, ORIGINAL game content).
	Hunter/Progression calls ProgressionMore.extend once its constellations are built, and this
	adds, for each class (Hunter/Subclasses):

	  - the third subclass's keystone ("<prefix>_spec_3"), beside the first star like the owner's
	    two ("_spec_1", "_spec_2"), and the subclass id on all three (node.sub)
	  - a BRANCH of five stars growing out of each subclass keystone ("<prefix>_s<k>b<i>"): only
	    the subclass you chose can reach it (it touches nothing else)
	  - three UPGRADE RINGS after it, four stars each ("<prefix>_s<k>r<tier><i>"), each opened by
	    its class upgrade (node.upTier: the S+, SS+ and SSS+ trials, Hunter/Ladder)

	Stars are placed where nothing else is (at least 1.35 apart from every star in the sky).
	Ids stay short (the server takes at most 16 characters).
]]

local ProgressionMore = {}

local PREFIX = { fighter = "ft", mage = "mg", assassin = "as", tanker = "tk", ranger = "rg", healer = "hl" }
local MARK = { "S+", "SS+", "SSS+" }

function ProgressionMore.extend(P: any, addLink: (any, any) -> ())
	local Sub = require(script.Parent:WaitForChild("Subclasses")) :: any
	-- a coarse grid of every star, so a free spot is quick to find
	local CELL = 2
	local grid: { [string]: { any } } = {}
	local function key(x: number, y: number): string
		return math.floor(x / CELL) .. "," .. math.floor(y / CELL)
	end
	local function put(n: any)
		local k = key(n.x, n.y)
		grid[k] = grid[k] or {}
		table.insert(grid[k], n)
	end
	for _, n in P.nodeList do
		put(n)
	end
	local MIN = 1.35
	local function clearAt(x: number, y: number): boolean
		local cx, cy = math.floor(x / CELL), math.floor(y / CELL)
		for i = -1, 1 do
			for j = -1, 1 do
				for _, n in grid[(cx + i) .. "," .. (cy + j)] or {} do
					if (n.x - x) ^ 2 + (n.y - y) ^ 2 < MIN * MIN then
						return false
					end
				end
			end
		end
		return true
	end
	local function spot(x: number, y: number): (number, number)
		if clearAt(x, y) then
			return x, y
		end
		for r = 1, 60 do
			local rr = r * 0.3
			for a = 0, 15 do
				local ang = a * math.pi / 8 + r * 0.37
				local px, py = x + math.cos(ang) * rr, y + math.sin(ang) * rr
				if clearAt(px, py) then
					return px, py
				end
			end
		end
		return x, y
	end
	local function add(tree: any, node: any, from: any)
		node.x = math.floor(node.x * 100 + 0.5) / 100
		node.y = math.floor(node.y * 100 + 0.5) / 100
		node.desc = table.concat(P.effectLines(node.effect, nil), ". ") .. "."
		P.nodes[node.id] = node
		table.insert(tree.nodes, node.id)
		table.insert(P.nodeList, node)
		put(node)
		if from then
			addLink(from, node)
		end
	end

	for class, prefix in PREFIX do
		local tree = P.trees[class]
		local subs = Sub.byClass[class]
		if tree and subs then
			local root = P.nodes[tree.root]
			for k, s in subs do
				-- the keystone: the owner's (named here), or the third one, made like theirs
				local ks = P.nodes[s.node]
				if not ks then
					local best, bx, by = -1, root.x, root.y + 4
					for j = 0, 23 do
						local angle = j * math.pi / 12
						local x, y = root.x + math.cos(angle) * 4, root.y + math.sin(angle) * 4
						local gap = 100
						for _, other in P.nodeList do
							gap = math.min(gap, (x - other.x) ^ 2 + (y - other.y) ^ 2)
						end
						if gap > best then
							best, bx, by = gap, x, y
						end
					end
					ks = { id = s.node, tree = class, links = {}, code = "subclass", kind = "keystone", name = s.name, effect = s.keystone or { dmg = 0.05 }, cost = 4, x = bx, y = by, subclass = true }
					add(tree, ks, root)
				end
				ks.sub = s.id
				ks.subBlurb = s.blurb
				-- the branch and the rings grow outward from the keystone, fanned a little apart
				local dx, dy = ks.x - root.x, ks.y - root.y
				local len = math.max(0.001, math.sqrt(dx * dx + dy * dy))
				dx, dy = dx / len, dy / len
				local turn = (k - 2) * 0.32
				local cx, cy = dx * math.cos(turn) - dy * math.sin(turn), dx * math.sin(turn) + dy * math.cos(turn)
				local prev = ks
				local step = 0
				local function nextSpot(): (number, number)
					step += 1
					local wob = math.sin(step * 0.9) * 0.9
					return spot(ks.x + cx * 2.1 * step - cy * wob, ks.y + cy * 2.1 * step + cx * wob)
				end
				for i, def in s.branch do
					local x, y = nextSpot()
					local node = { id = string.format("%s_s%db%d", prefix, k, i), tree = class, links = {}, code = "subbranch", kind = Sub.BRANCH_KIND[i], name = def[1], effect = def[2], cost = Sub.BRANCH_COST[i], x = x, y = y, sub = s.id }
					add(tree, node, prev)
					prev = node
				end
				for t = 1, 3 do
					for i, name in s.rings[t] do
						local x, y = nextSpot()
						local node = { id = string.format("%s_s%dr%d%d", prefix, k, t, i), tree = class, links = {}, code = "upring", kind = Sub.RING_KIND[i], name = name, effect = Sub.RING_EFFECT[t][i], cost = Sub.RING_COST[t][i], x = x, y = y, sub = s.id, upTier = t, upMark = MARK[t] }
						add(tree, node, prev)
						prev = node
					end
				end
			end
			tree.blurb = (tree.blurb or "") .. "  Each subclass has its own branch; each class upgrade (the S+, SS+ and SSS+ trials) opens a ring of four stars after it."
		end
	end
end

return ProgressionMore
