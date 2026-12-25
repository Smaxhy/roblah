-- One encounter in each of Jeju's arcs: a rogue S-rank waits at the cape light from the second part
-- on (server/HunterLive/IslandArcs, IslandOps). Joining is explicit and tied to this life.
return function(L)
	local met=nil -- (the arc it already came to)
	local active=nil
	local function hunter(p)
		local session=L.S.sessions[p]
		local w=L.walking[p]
		if not session or not w or w.dungeon or (L.arena and L.arena.of(p)) then return end
		local life=L.lifeOf(session)
		if not life or not life.alive or life.duel or life.run or life.battle or life.pending or L.rankOf(session)<5 then return end
		local ch=p.Character
		local hum=ch and ch:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health<=0 or not ch.PrimaryPart then return end
		return life,ch.PrimaryPart
	end
	local function inside(e,p)
		local life,root=hunter(p)
		return life~=nil and e.team[p]==life and (root.Position-e.at).Magnitude<90
	end
	local function close(e,won)
		if active~=e then return end
		active=nil
		e.prompt:Destroy()
		if not won then L.npc.remove(e.m) end
		for p,life in e.team do
			if won and e.hit[p] and inside(e,p) then
				local had=L.S.opened.have(life)
				L.Forge.gain(life,30,6,1)
				L.S.opened.tell(p,life,had,{title="THE CAPE IS CLEAR",what="gift",rank=6})
				local report=L.sim.newReport()
				local msg="The cape is clear! You earned 30 crystals and an S-rank core."
				L.sim:push(life,report,{kind="log",text=msg})
				L.S.pushTo(p,L.S.lifeResponse(L.S.sessions[p],report))
			elseif L.S.sessions[p] then
				L.S.pushTo(p,{toast=if won then "The rogue fell. Land a hit and stay nearby to earn loot." else "The rogue escaped in the fog."})
			end
		end
	end
	local function open(at,now)
		local e={at=at,team={},hit={},ends=now+300}
		local m=L.npc.spawn({name="S • Ashwake",rank=6,class="mage",tier=3,boss=true,strength=3.5,seed="reef"},
			at+Vector3.new(0,1,-17),{
			title="Rogue S-rank Hunter",incident="reef"..math.floor(now),boss=true,aggro=85,
			only=function(kind,p)
				return active==e and kind=="player" and inside(e,p)
			end,
			hurtBy=function(life)
				if active~=e or not life then return false end
				for p,l in e.team do
					if l==life and inside(e,p) then return true end
				end
				return false
			end,
			onDeath=function() close(e,true) end,
		})
		if not m then return end
		e.m=m
		m.reefHunt=true
		m.hum.MaxHealth*=1.75
		m.hum.Health=m.hum.MaxHealth
		local guard=m.guard
		m.guard=function(self,amount,crit,life)
			local dealt,stop=guard(self,amount,crit,life)
			if dealt>0 then
				for p,l in e.team do if l==life then e.hit[p]=true end end
			end
			return dealt,stop
		end
		m.onLethal=function(_,p,h)
			if not e.team[p] then return false end
			e.team[p]=nil
			e.hit[p]=nil
			h.Health=math.max(1,h.MaxHealth*.25)
			if p.Character then p.Character:PivotTo(CFrame.new(at+Vector3.new(46,3,8))) end
			L.S.pushTo(p,{toast="You were dragged clear. Go back to the red crystal to try again."})
			return true
		end
		local marker=Instance.new("Part")
		marker.Name="Rogue challenge"
		marker.Size=Vector3.new(1,2,1)
		marker.Position=at+Vector3.new(6,0,0)
		marker.Anchored=true
		marker.CanCollide=false
		marker.Material=Enum.Material.Neon
		marker.Color=Color3.fromRGB(255,85,113)
		local prompt=Instance.new("ProximityPrompt",marker)
		prompt.ObjectText="Rogue S • A rank or higher"
		prompt.ActionText="Join the hunt"
		prompt.HoldDuration=.8
		prompt.MaxActivationDistance=12
		prompt.RequiresLineOfSight=false
		prompt.Triggered:Connect(function(p)
			local l,r=hunter(p)
			if not l or active~=e or e.team[p]==l or (r.Position-marker.Position).Magnitude>prompt.MaxActivationDistance then return end
			e.team[p]=l
			L.S.pushTo(p,{toast="Hunt joined. Hit the rogue and stay near the cape light for loot."})
		end)
		e.prompt=marker
		active=e
		marker.Parent=L.world
		L.toast("Jeju: a rogue S-rank is waiting at the cape light. A and S ranks can join at the red crystal for 5 minutes.",true)
	end
	return function(now)
		if active then
			local e=active
			if e.m.hum.Health<=0 then close(e,true)
			elseif now>=e.ends or not e.m.model.Parent then close(e,false)
			else
				for p in e.team do
					if not inside(e,p) then e.team[p],e.hit[p]=nil,nil end
				end
			end
		else
			local run=L.run and L.run()
			if not run or run.arc~="jeju" or run.over or not run.ops or (run.ops.stage or 0)~=2 or met==run then return end
			local at=run.places and run.places["Cape light"]
			if not at then return end
			-- (only for a Hunter who could take it: it waits until one is ashore)
			for p in L.walking do
				local life,root=hunter(p)
				if life and (root.Position-at).Magnitude<2600 then
					met=run
					open(at+Vector3.new(12,-3,34),now)
					break
				end
			end
		end
	end
end
