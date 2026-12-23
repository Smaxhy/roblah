-- Shared, open-world encounters. Each island sleeps when its last visitor leaves.
local V=Vector3.new
local Score=require(script.Parent.EncounterScore)
local inside=require(script.Parent.WorldBoss).inside
local spec={
    Saltwind={name="Vesra, Queen of Glass",kind="wasp_matriarch",score="vesra",rank=5,
        line="Stay inside the glass ring, then dash out.",x=37,z=-214,
        camps={{-221,68,"Salt pans"},{165,52,"Juniper trail"},{45,-180,"Sanctuary"}}},
    Jeju={name="Haeryun, the Cinder Drake",kind="dragonkin_flamecaller",score="haeryun",rank=6,
        line="Stay between the cracks, then dodge sideways.",x=37,z=-46,
        camps={{160,278,"Orchard"},{-265,115,"West cliffs"},{-140,-176,"Caldera"}}},
}
local function point(city,x,z)
    local height=if city.id=="Jeju" then require(script.Parent.Jeju).height(x,z) else 4
    return city.center+V(x,height,z)
end
local function pack(p)return {p.X,p.Y,p.Z} end
return function(L)
    local states={}
    local deadlines={}
    local watching={}
    local serial=9100000
    local function send(p,msg) if p.Parent then L.event:FireClient(p,msg) end end
    local function stateFor(city)
        local s=states[city.id]
        if not s then
            s={city=city,def=spec[city.id],counts={0,0,0},visitors={},contributed={},next=0}
            states[city.id]=s
        end
        return s
    end
    local function rooted(s,p)
        local ch=p.Character
        local w=L.walking[p]
        if not s.visitors[p] or not w or w.dungeon or L.duel(p) or not ch then return nil end
        local h=ch:FindFirstChildOfClass("Humanoid")
        local r=ch.PrimaryPart
        if r and h and h.Health>0 and (r.Position-s.city.center).Magnitude<730 then return r,h end
        return nil
    end
    local function credit(s,life,m)
        if not life then return false end
        for p in s.visitors do
            local r=rooted(s,p)
            local body=m.model.PrimaryPart
            if r and body and L.lifeOf(L.S.sessions[p])==life and (body.Position-r.Position).Magnitude<145 then
                if m==s.boss then s.contributed[p]=life end
                return true
            end
        end
        return false
    end
    local function present(s,pos,radius)
        local team={}
        for p in s.visitors do
            local root=rooted(s,p)
            if root and (root.Position-pos).Magnitude<radius then table.insert(team,p) end
        end
        return team
    end
    local function casts(s,now,team)
        local m=s.boss
        local root=m.model.PrimaryPart
        local here=root.Position
        local target=team[1]
        local focus=rooted(s,target)
        if not focus then return end
        local hot=m.hum.Health<=m.hum.MaxHealth*.45
        local score=Score.island(s.score,hot)
        m.model:SetAttribute("Dance",score.script)
        s.castAt=now+(if hot then 6.5 else 9)
        m.busyUntil=now+3
        m.model:SetAttribute("BossMotion","overture")
        m.model:SetAttribute("BossImpact",workspace:GetServerTimeNow()+score.speed)
        for _,p in team do send(p,{fx="overture",score=score,at=pack(here)}) end
        local function live()
            return s.boss==m and m.model.Parent and m.hum.Health>0
        end
        Score.perform(score,here,focus.Position,V(0,0,-1),function()
            if not live() then return nil end
            local aim=rooted(s,target)
            if not aim then return nil end
            local far=aim.Position
            for _,p in team do
                local r=rooted(s,p)
                if r and (r.Position-here).Magnitude>(far-here).Magnitude then far=r.Position end
            end
            return aim.Position,aim.AssemblyLinearVelocity*V(1,0,1),far
        end,function(shape,at,o,delay)
            serial+=1
            local id=serial
            local ground=point(s.city,at.X-s.city.center.X,at.Z-s.city.center.Z)+V(0,.3,0)
            local msg={fx="telegraph",shape=shape,at=pack(ground),source="boss",time=delay,id=id,
                dir=o.dir and pack(o.dir),width=o.width,radius=o.radius,inner=o.inner,angle=o.angle,length=o.length}
            local warned=present(s,here,165)
            for _,p in warned do send(p,msg) end
            task.delay(delay,function()
                if not live() then return end
                for _,p in warned do
                    local r,h=rooted(s,p)
                    if r then
                        send(p,{fx="telegraphEnd",id=id,at=msg.at,shape=shape,beat=o.beat,score=score,motion="overture",
                            dir=msg.dir,width=o.width,radius=o.radius,length=o.length,inner=o.inner,angle=o.angle,hit=true})
                        if not o.struck[p] and math.abs(r.Position.Y-ground.Y)<31 and inside(shape,ground,o,r.Position) then
                            o.struck[p]=true
                            L.strike(m,p,h.MaxHealth*(if hot then .27 else .21))
                        end
                    end
                end
            end)
        end)
    end
    local function spawn(s,now)
        local d=s.def
        local at=point(s.city,d.x,d.z)
        local team=present(s,at,150)
        if #team<1 then return end
        local m=L.Npcs.spawnMonster(d.rank,at+V(0,3,0),if d.rank==6 then -81311 else -81312,d.kind,true)
        if not m then return end
        s.boss=m
        s.home=at
        s.limit=now+780
        s.castAt=now+6
        m.home=at m.boss=true m.raidBoss=true m.busyUntil=now+4.6
        m.def.aggro=130 m.def.reach*=2.1 m.def.size*=2.55
        m.def.dmg*=1.45
        m.hum.MaxHealth*=52+22*math.min(7,#team-1)
        m.hum.Health=m.hum.MaxHealth
        L.tune(m,team,d.rank)
        m.hum.DisplayName=d.name
        m.model:SetAttribute("Boss",true)
        m.model:SetAttribute("RaidBoss",true)
        m.model:SetAttribute("BossName",d.name)
        m.model:ScaleTo(2.55)
        m.baseHip=m.hum.HipHeight
        m.only=function(kind,p)
            local r=kind=="player" and rooted(s,p)
            return r and (r.Position-at).Magnitude<133
        end
        m.guard=function(_,amount,_,life)
            if s.boss~=m or m.hum.Health<=0 or os.clock()<now+4.6 or not credit(s,life,m) then return 0,true end
            return amount
        end
        require(script.Parent.WorkKit).fit(L,m,{rank=d.rank,near=team})
        s.score=Score.island(Score.bind(m.model,d.score,d.kind,d.rank,nil),false)
        m.model:SetAttribute("Dance",s.score.script)
        local cf,size=m.model:GetBoundingBox()
        for _,p in team do
            send(p,{fx="cine",kind="worldBoss",island=s.city.id,title=d.name,sub=d.line,rank=d.rank,hold=4,scale=2.55,body=m.model,
                at=pack(m.model.PrimaryPart.Position),center=pack(cf.Position),extent=pack(size),score=s.score})
        end
    end
    local function finish(s,now,won)
        local m=s.boss
        s.boss=nil
        local id=s.city.id
        states[id]=nil
        deadlines[id]=now+(if won then 240 else 45)
        if m then L.Npcs.removeMonster(m) end
        for p in s.visitors do
            local life=s.contributed[p]
            local result=if won then "The island is quiet again." else "The island guardian escaped."
            if won and life and L.lifeOf(L.S.sessions[p])==life and rooted(s,p) then
                local key="wildClear"..id
                local first=not life.flags[key]
                local n=if first then 32 else 8
                life.flags[key]=true
                L.Forge.gain(life,n,s.def.rank,if first then 1 else 0)
                result=s.def.name.." defeated. +"..n.." crystals"..(if first then " and a core!" else ".")
                local report=L.sim.newReport()
                L.sim:push(life,report,{kind="log",text=result})
                L.S.pushTo(p,L.S.lifeResponse(L.S.sessions[p],report))
            end
            send(p,{islandWatch={note=result}})
        end
    end
    local R={}
    function R.attach(city,index,m)
        local s=stateFor(city)
        m.guard=function(_,amount,_,life)
            local live=states[city.id]
            if not live or not credit(live,life,m) then return 0,true end
            m.wildHit=true
            return amount
        end
        local camp=s.def.camps[index]
        L.tune(m,present(s,point(city,camp[1],camp[2]),130),m.rank)
    end
    function R.down(city,index,m,now)
        local s=states[city.id]
        if s and not s.boss and now>=(deadlines[city.id] or 0) and m.wildHit then
            m.wildHit=false
            s.counts[index]=math.min(3,s.counts[index]+1)
        end
    end
    function R.update(visitors,now)
        for p in watching do
            if not visitors[p] then
                send(p,{islandWatch={clear=true}})
                watching[p]=nil
            end
        end
        for _,s in states do table.clear(s.visitors) end
        for p,city in visitors do
            local s=stateFor(city)
            if watching[p]~=s then s.next=0 end
            watching[p]=s
            s.visitors[p]=true
        end
        for id,s in states do
            if not next(s.visitors) then
                if s.boss then finish(s,now,false) else states[id]=nil end
                continue
            end
            for p in s.contributed do if not s.visitors[p] then s.contributed[p]=nil end end
            local m=s.boss
            local goal,caption
            local left=(deadlines[id] or 0)-now
            if m then
                local r=m.model.PrimaryPart
                if m.hum.Health<=0 then finish(s,now,true) continue end
                if not r or not m.model.Parent or now>=s.limit then finish(s,now,false) continue end
                if (r.Position-s.home).Magnitude>155 then
                    m.model:PivotTo(CFrame.new(s.home+V(0,7,0)))
                end
                if now>=s.castAt and now>=(m.busyUntil or 0) then
                    local team=present(s,r.Position,120)
                    if #team>0 then casts(s,now,team) end
                end
                goal=r.Position
                caption=s.def.name.."   "..math.ceil(100*m.hum.Health/m.hum.MaxHealth).."%   "..math.ceil(s.limit-now).."s"
            elseif now<s.next then continue
            elseif left>0 then
                caption="Island hunt returns in "..math.ceil(left).."s"
            else
                local clear=0
                for _,n in s.counts do if n==3 then clear+=1 end end
                if clear>=2 then
                    goal=point(s.city,s.def.x,s.def.z)
                    caption="Guardian awake • Gather here"
                    spawn(s,now)
                end
            end
            if now<s.next then continue end
            s.next=now+1
            for p in s.visitors do
                local r=rooted(s,p)
                if not r then continue end
                local text=caption
                local at=goal
                if not text then
                    local best=math.huge
                    local done=0
                    for i,n in s.counts do
                        if n==3 then done+=1 continue end
                        local camp=s.def.camps[i]
                        local pos=point(s.city,camp[1],camp[2])
                        local gap=(pos-r.Position).Magnitude
                        if gap<best then
                            best=gap at=pos text=camp[3].."  "..n.."/3"
                        end
                    end
                    text="Camps "..done.."/2  •  "..text
                end
                send(p,{islandWatch={line=text,at=at}})
            end
        end
    end
    return R
end
