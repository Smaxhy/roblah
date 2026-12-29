--[[
	THE SUBCLASS TREES (BitLeveling, ORIGINAL game content).
	Hunter/Progression calls ProgressionMore.extend once its constellations are built, and this
	adds, for each class (Hunter/Subclasses):

	  - the keystones of the subclasses past the owner's two ("<prefix>_spec_3" and on), beside the first
	    star like those ("_spec_1", "_spec_2"), and the subclass id on every one (node.sub)
	  - each subclass's own TREE, on a board of its own past the constellation's far end:
	      THREE BRANCHES of five stars (one attack, one defence, one movement), each ending in
	      a keystone. Ids "<prefix>_s<k>b<i>" (the branch it always had), "..c<i>", "..d<i>".
	      THREE UPGRADE TIERS (S+, SS+, SSS+: node.upTier, opened by that class upgrade): two
	      more stars on each branch ("<prefix>_s<k>r<tier><1..3>" then "<5..7>"), and the three
	      branches meet in the tier's CROWN, a keystone ("<prefix>_s<k>r<tier>4").
	    37 stars a subclass (it was 18). Only the subclass you chose can chart them.

	A board is upright (three columns, climbing), so it reads the same on a phone. node.board is
	the subclass id, node.branch 1..3, node.role the branch's role, node.crown a tier's crown.
	tree.boards[subclass id] = { x, y, w, h, columns = { x, x, x } } says where a board is.
	The links from a subclass keystone to its three branches are real (a branch starts from the
	keystone) but long: the panel doesn't draw a link between a board and the sky.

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
	local _ = spot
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

	-- how far out the sky already reaches: the boards go past it
	local reach = 0
	for _, n in P.nodeList do
		reach = math.max(reach, math.sqrt(n.x * n.x + n.y * n.y))
	end
	local COL, ROW = 3.4, 1.8 -- between a board's columns, between its rows
	local GAP = 12 -- between the boards of a class
	local BOARD_W, BOARD_H = COL * 2, ROW * 5 + 3 * (ROW * 2 + 2)
	local BRANCH_LETTER = { "b", "c", "d" }
	local RC = reach + 5

	for class, prefix in PREFIX do
		local tree = P.trees[class]
		local subs = Sub.byClass[class]
		if tree and subs then
			local root = P.nodes[tree.root]
			local BOX_W = GAP * (#subs - 1) + BOARD_W
			-- the class's box: past the far end of its constellation, upright, growing up
			local a = math.rad(tree.angle or 90)
			local ca, sa = math.cos(a), math.sin(a)
			local px, py = ca * RC, sa * RC
			local upright = math.abs(ca) < 0.2
			local left = if upright then -BOX_W / 2 elseif ca > 0 then px else px - BOX_W
			local bottom = if sa >= 0 then py else py - BOARD_H
			tree.boards = {}
			for k, s in subs do
				-- the keystone: the owner's (named here), or one made like theirs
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
				-- the board
				local bx = left + BOARD_W / 2 + (k - 1) * GAP
				local columns = { bx - COL, bx, bx + COL }
				tree.boards[s.id] = { x = bx, y = bottom, w = BOARD_W, h = BOARD_H, columns = columns, sub = s.id, name = s.name }
				local tips: { any } = {}
				for b, br in s.branches do
					local prev = ks
					for i, def in br.stars do
						local node = {
							id = string.format("%s_s%d%s%d", prefix, k, BRANCH_LETTER[b], i), tree = class, links = {}, code = "subbranch",
							kind = Sub.BRANCH_KIND[i], name = def[1], effect = def[2], cost = Sub.BRANCH_COST[i],
							x = columns[b], y = bottom + ROW * i, sub = s.id, board = s.id, branch = b, role = br.role, branchName = br.name, row = i,
						}
						add(tree, node, prev)
						prev = node
					end
					tips[b] = prev
				end
				-- the three tiers: two stars up each branch, then the crown where they meet
				local y = bottom + ROW * 5
				for t = 1, 3 do
					local seconds: { any } = {}
					for b, br in s.branches do
						local role = br.role
						local first = {
							id = string.format("%s_s%dr%d%d", prefix, k, t, b), tree = class, links = {}, code = "upring", kind = "notable",
							name = s.rings[t][b], effect = Sub.RING_EFFECT[t][Sub.RING_ROLE[role]], cost = Sub.RING_STAR_COST,
							x = columns[b], y = y + ROW, sub = s.id, board = s.id, branch = b, role = role, branchName = br.name, upTier = t, upMark = MARK[t],
						}
						add(tree, first, tips[b])
						local second = {
							id = string.format("%s_s%dr%d%d", prefix, k, t, 4 + b), tree = class, links = {}, code = "upring", kind = "notable",
							name = s.tierWord[t] .. " " .. br.noun, effect = Sub.RING2_EFFECT[role][t], cost = Sub.RING_STAR_COST,
							x = columns[b], y = y + ROW * 2, sub = s.id, board = s.id, branch = b, role = role, branchName = br.name, upTier = t, upMark = MARK[t],
						}
						add(tree, second, first)
						seconds[b] = second
					end
					local crown = {
						id = string.format("%s_s%dr%d4", prefix, k, t), tree = class, links = {}, code = "upring", kind = "keystone",
						name = s.rings[t][4], effect = Sub.RING_EFFECT[t][4], cost = Sub.RING_COST[t][4],
						x = bx, y = y + ROW * 2 + 2, sub = s.id, board = s.id, role = "ultimate", crown = true, upTier = t, upMark = MARK[t],
					}
					add(tree, crown, seconds[1])
					addLink(seconds[2], crown)
					addLink(seconds[3], crown)
					-- (the next tier climbs on from the crown)
					tips = { crown, crown, crown }
					y = crown.y
				end
			end
			tree.blurb = (tree.blurb or "") .. "  Your subclass has a tree of its own: three branches (attack, defense, movement), and each class upgrade (the S+, SS+ and SSS+ trials) adds two stars to every branch and a crown where they meet."
		end
	end
end

return ProgressionMore
