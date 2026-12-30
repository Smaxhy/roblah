-- Four linked operations. One public instance per server, private life journal.
local V=Vector3.new
local episodes={
    {name="The Last Train",mark="lineNine",mode="hold",enemy="ant_soldier",escort="ant_royal_guard",class="tanker",leader="Han, the Tollkeeper",tone="stone",
     opening="A train just arrived from a station that burned down nine years ago. Your brother is on the passenger list.",
     reveal="Han locked the exits. He is selling seats to the highest bidder. Keep him away from the passengers.",
     ending="The last passenger gives you a ticket punched tomorrow. Your brother got off at the bridge."},
    {name="Dead Air",mark="grand_bridge",mode="relay",enemy="wasp_lancer",escort="wasp_spitter",class="mage",leader="Mira, Radio Zero",tone="echo",
     opening="Every radio on the bridge plays your brother saying run. The last word is missing. Restore three relays to hear it.",
     reveal="Run NORTH. Mira erased the last word to lead the crowd into the river. She is coming for the recording.",
     ending="Your brother was the dispatcher. His last call went to Hunter HQ. Someone there sold the evacuation route."},
    {name="The Badge Market",mark="hq_entrance",mode="hunt",enemy="ashen_lycan",escort="dragonkin_knight",class="assassin",leader="Chief Auditor Ryu",tone="thorn",
     opening="The rescue team at HQ wears your guild colors. Their badges belong to dead Hunters. Stop the three couriers.",
     reveal="Ryu bought the badges and copied your family's voices. He is burning the original dispatch tapes.",
     ending="One tape survives. Your brother is alive. He stayed behind to close a gate under the school."},
    {name="The Ninth Bell",mark="school",mode="seal",enemy="magma_golem",escort="inferno_elemental",class="fighter",leader="Seo, Keeper of the Bell",tone="tide",
     opening="Each time the school bell rings, a building disappears. Your brother is holding the gate shut from the other side.",
     reveal="Seo offers to bring him home in exchange for this district. Break the bell before she finishes the trade.",
     ending="The bell splits. A boy steps out, still wearing his school coat. He asks why you got so tall."},
}
return function(L,Kit,spawn,street)
    local E,Map,N=L.events,L.Map,L.Npcs
    local hunters=N.hunters
    local current,nextTime,rotation=nil,os.clock()+3300,1
    local lastAt=-math.huge
    local function life(p)
        local s=L.S.sessions[p]
        return s and L.lifeOf(s)
    end
    local function onFoot(p)
        local root=E.rootOf(p)
        local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        if root and h and h.Health>0 and E.inCity(p) then return root end
    end
    local function broadcast(ev,msg)
        for _,p in E.cityPlayers() do E.send(p,{streetWar=msg}) end
    end
    local function breakBlock(ev,at)
        local ok,b=Map.collapseNear(at,165)
        if not ok then return end
        ev.lost+=1
        for _,p in E.near(b.center,440) do
            E.send(p,{siege={fall=Kit.v3t(b.center),size={b.w,b.h,b.d},key=ev.story.tone}})
        end
    end
    local function credit(ev,p)
        local l=life(p)
        if l and onFoot(p) then ev.joined[p]=l end
    end
    local function spot(ev,i,r)
        return Map.standSpot(ev.at,r,i*2.39996,4)
    end
    local function attacker(ev,i,role,chief)
        local s=ev.story
        local at=spot(ev,i,if chief then 24 else 38+i%4*6)
        local m
        if role then
            m=hunters.spawn({name=if chief then s.leader else "Black Ticket • "..role,rank=ev.rank,class=role,
                tier=if chief then 3 else 2,boss=chief,seed="train"..ev.id.."_"..i,strength=if chief then 3.6 else 1.15},
                at,{incident=ev.ownInc,aggro=115,boss=chief})
            if m then E.trackMonster(ev,m) end
        else
            m=spawn(ev,if i%3==0 then s.escort else s.enemy,ev.rank,at+V(0,3,0),ev.at)
        end
        if not m then return nil end
        m.home=ev.at
        m.formation=ev.formation
        m.def.aggro=115
        m.only=function(kind,p)
            if current~=ev then return false end
            if kind=="player" then
                local r=onFoot(p)
                return r and Kit.flat(r.Position,ev.at)<150
            end
            return kind=="responder" and p.fighter and not p.dungeon
        end
        if L.tuneMob then L.tuneMob(m,ev.rank) end
        if chief then
            m.lineNineBoss=true
            m.hum.MaxHealth*=6+math.min(7,#E.near(ev.at,140))*2.2
            m.hum.Health=m.hum.MaxHealth
            m.busyUntil=os.clock()+4.25
            local old=m.guard
            local release=m.busyUntil
            m.guard=function(...)
                if os.clock()<release then return 0,false end
                return old(...)
            end
            local cf,size=m.model:GetBoundingBox()
            local audience=E.near(ev.at,155)
            local score={script=({"GIB","EQO","HXC","IVQ"})[ev.chapter],form=ev.chapter,sign=if ev.chapter%2==0 then 1 else -1,
                hue=({.08,.71,.36,.52})[ev.chapter],rays=5,arc=.46,variant=.5,speed=1.4,title=s.leader}
            m.model:SetAttribute("WarDance",score.script)
            m.model:SetAttribute("Dance",score.script)
            for _,actor in ev.monsters do
                actor.busyUntil=math.max(actor.busyUntil or 0,release)
            end
            for _,p in audience do
                local w=L.walking[p]
                if w then w.invulnUntil=math.max(w.invulnUntil or 0,release) end
            end
            ev.nextFall=math.max(ev.nextFall,release+9)
            ev.evac=nil
            E.cine(audience,{kind="bossIntro",encounter="lineNine_"..ev.id,war=true,score=score,at=Kit.v3t(m.model.PrimaryPart.Position),
                center=Kit.v3t(cf.Position),extent=Kit.v3t(size),body=m.model,title=s.leader,rank=ev.rank,hold=3.6,sub=s.reveal})
        end
        return m
    end
    local function objective(ev)
        local mode=ev.story.mode
        if ev.chief then return "Defeat "..ev.story.leader end
        if mode=="hold" then return "Stay by the exit • "..math.floor(ev.progress).."/32 seconds" end
        if mode=="hunt" then return "Stop the rogue couriers • "..ev.progress.."/3" end
        if mode=="relay" then return "Stand on the lit relay • "..(ev.stage).."/3" end
        return "Hold the seal without enemies inside • "..math.floor(ev.progress).."/18 seconds"
    end
    local function wave(ev,number)
        local limit=math.min(17,7+ev.rank+#E.near(ev.at,180))
        local living=0
        for _,m in ev.monsters do if m.hum.Health>0 and m.model.Parent then living+=1 end end
        for j=1,math.min(number,limit-living) do
            ev.serial+=1
            local role=if ev.serial%4==0 then "ranger" elseif ev.story.mode=="hunt" then "fighter" else nil
            attacker(ev,ev.serial,role,false)
        end
    end
    local function start(ev,o)
        if current or not hunters then error("War unavailable") end
        current=ev
        ev.chapter=math.clamp(math.floor(tonumber(o.chapter) or rotation),1,4)
        local s=episodes[ev.chapter]
        ev.story=s ev.title=s.name ev.sub=s.opening ev.startText=s.name.." • Open Street War to rally."
        ev.at=street(Map.marks[s.mark] or Map.marks.market_gate or Map.marks.plaza)
        ev.at=V(ev.at.X,.7,ev.at.Z)
        ev.ownInc=E.ownIncident()
        ev.endsAt=ev.t0+285 ev.wake=ev.t0+16 ev.lost=0 ev.marks={ev.at}
        ev.friends={} ev.joined={} ev.rally={} ev.couriers={} ev.formation={}
        ev.formation.plain=true -- (the street's own rules: no pack mind)
        ev.serial=0 ev.progress=0 ev.stage=1 ev.nextWave=ev.wake ev.nextFall=ev.wake+28
        ev.nextTell=0 ev.point=if s.mode=="relay" then spot(ev,1,27) else ev.at
        ev.objective=objective(ev)
        rotation=ev.chapter%4+1
        nextTime=ev.t0+5400 lastAt=ev.t0
    end
    -- One locked warning per attack. Intersecting shapes share a hit ledger.
local serial=9600000
local function technique(ev,g,team,now)
    if not g or g.hum.Health<=0 or not g.model.PrimaryPart or now<(ev.attackAt or 0) or now<(g.busyUntil or 0) then return end
    local target=nil
    local here=g.model.PrimaryPart.Position
    local distance=0
    for _,p in team do
        local r=onFoot(p)
        if r then
            local d=Kit.flat(here,r.Position)
            if d>distance and d<98 then target=r.Position distance=d end
        end
    end
    if not target then return end
    local origin=V(here.X,ev.at.Y+.3,here.Z)
    local lock=V(target.X,origin.Y,target.Z)
    local dir=(lock-origin).Unit
    local side=V(-dir.Z,0,dir.X)
    local struck={}
    local speed=if ev.rage then 1.1 else 1.55
    ev.attackAt=now+(if ev.rage then 6 else 9)
    g.busyUntil=now+speed+.6
    g.model:SetAttribute("Overture",workspace:GetServerTimeNow())
    g.model:SetAttribute("ActionPose","ultimate")
    g.model:SetAttribute("ActionAt",workspace:GetServerTimeNow())
    g.hum:MoveTo(here)
    local function cast(shape,p,o,delay)
        serial+=1
        local id=serial
        local msg={fx="telegraph",id=id,source="boss",shape=shape,at=Kit.v3t(p),time=speed+delay,
            dir=o.dir and Kit.v3t(o.dir),width=o.width,length=o.length,radius=o.radius,inner=o.inner}
        local warned={}
        for _,player in team do
            if onFoot(player) then warned[player]=player.Character E.send(player,msg) end
        end
        task.delay(msg.time,function()
            local live=current==ev and g.model.Parent and g.hum.Health>0
            for player,ch in warned do
                if not player.Parent then continue end
                E.send(player,{fx="telegraphEnd",id=id,hit=live==true})
                if not live or player.Character~=ch then continue end
                local r=onFoot(player)
                if not r or Kit.flat(r.Position,origin)>155 then continue end
                E.send(player,{siege={impact=msg,key=ev.story.tone}})
                if not struck[player] and math.abs(r.Position.Y-p.Y)<18 and require(script.Parent.WorldBoss).inside(shape,p,o,r.Position) then
                    struck[player]=true
                    L.strikePlayer(g,player,ch:FindFirstChildOfClass("Humanoid").MaxHealth*(if ev.rage then .32 else .23))
                end
            end
        end)
    end
    if ev.chapter==1 then
        -- Express trains barrel down both platforms leaving a central strip.
        for k=-1,1,2 do cast("line",lock-dir*47+side*k*12,{dir=dir,length=94,width=14},0) end
        cast("circle",lock,{radius=8},.86)
    elseif ev.chapter==2 then
        -- Three radio echoes with two safe bands.
        for j=0,2 do cast("ring",origin,{inner=7+j*20,radius=17+j*20},.28*j) end
    elseif ev.chapter==3 then
        -- A double cross centred on the further player.
        for k=-1,1,2 do
            local d=(dir+side*k).Unit
            cast("line",lock-d*37,{dir=d,length=74,width=9},.18*(k+1))
        end
    else
        -- The bell silences the middle and the edge together.
        cast("circle",origin,{radius=18},0)
        cast("ring",origin,{inner=32,radius=87},0)
    end
end
    local function step(ev,now,dt)
        if now>=ev.endsAt then E.finish(ev,"lost",ev.title.." • The district fell. Regroup at HQ.") return end
        if now<(ev.tick or 0) then return end
        dt=math.clamp(now-(ev.tickAt or now),0,.5)
        ev.tickAt=now ev.tick=now+.2
        local mode=ev.story.mode
        local near=E.near(ev.at,150)
        local chief=ev.chief
        if chief and chief.hum.Health<=0 then
            E.finish(ev,"won",ev.story.ending) return
        end
        if chief and not chief.model.Parent then E.finish(ev,"over","The rogue escaped.") return end
        if now>=ev.wake and not ev.awake and #near>0 then
            ev.awake=true
            ev.nextFall=now+28
            breakBlock(ev,ev.at)
            for i,class in {"tanker","healer","ranger"} do
                local friend=hunters.friendly(ev.rank,class,spot(ev,i,13),{name=({"Jin","Sol","Ara"})[i],follow=ev.at,tag="Line Nine"})
                if friend then table.insert(ev.friends,friend) end
            end
            if mode=="hunt" then
                for i,role in {"ranger","assassin","mage"} do
                    local agent=attacker(ev,i,role,false)
                    if not agent then E.finish(ev,"over","The couriers slipped away.") return end
                    agent.model:SetAttribute("Courier",true)
                    agent.hum.DisplayName="Courier "..i.." • "..role
                    table.insert(ev.couriers,agent)
                end
            end
        end
        if ev.awake then
            if now>=ev.nextWave and not chief then
                wave(ev,if ev.serial==0 then 8 else 5)
                ev.nextWave=now+14
            end
            if ev.lost<5 and now>=ev.nextFall-9 and not ev.evac then
                ev.evac=spot(ev,ev.lost+3,28)
                ev.savedTime=0
            end
            if ev.evac then
                for _,p in near do
                    local r=onFoot(p)
                    if r and (r.Position-ev.evac).Magnitude<11 then
                        ev.savedTime+=dt
                        credit(ev,p)
                        break
                    end
                end
                if ev.savedTime>=3 or now>=ev.nextFall then
                    if ev.savedTime>=3 then
                        ev.saved=(ev.saved or 0)+1
                        E.announce("The crew stopped the collapse! One block saved.","good",false)
                    else breakBlock(ev,ev.at) end
                    ev.nextFall=now+30 ev.evac=nil
                end
            end
            local contested=false
            for _,m in ev.monsters do
                local root=m.model.PrimaryPart
                if root and m.hum.Health>0 then
                    local gap=Kit.flat(root.Position,ev.point)
                    if gap<10 then contested=true end
                    if gap>175 or root.Position.Y<ev.at.Y-30 then m.model:PivotTo(CFrame.new(spot(ev,ev.serial,30)+V(0,4,0))) end
                end
            end
            if not chief then
                local inside=false
                local engineer=false
                for _,p in near do
                    local r=onFoot(p)
                    if r and (r.Position-ev.point).Magnitude<13 and (mode~="seal" or not contested) then
                        inside=true
                        local l=life(p)
                        if l and l.flags.lineNinePath=="engineer" then engineer=true end
                        if mode~="hunt" then credit(ev,p) end
                    end
                end
                if mode=="hunt" then
                    ev.progress=0
                    local closest=nil
                    for _,m in ev.couriers do
                        if m.hum.Health<=0 then ev.progress+=1
                        elseif not closest and m.model.PrimaryPart then closest=m.model.PrimaryPart.Position end
                    end
                    if closest then ev.point=closest end
                elseif inside then ev.progress+=dt*(if engineer then 1.22 else 1) end
                if mode=="relay" and ev.progress>=6 then
                    ev.stage+=1 ev.progress=0
                    if ev.stage<=3 then ev.point=spot(ev,ev.stage,33) end
                end
                if (mode=="relay" and ev.stage>3) or (mode=="hold" and ev.progress>=32)
                    or (mode=="seal" and ev.progress>=18) or (mode=="hunt" and ev.progress==3) then
                    ev.chief=attacker(ev,18,ev.story.class,true)
                    if not ev.chief then E.finish(ev,"over","The enemy pulled back.") return end
                    ev.sub=ev.story.reveal ev.nextTell=0 ev.point=ev.at ev.attackAt=now+6
                    E.announce(ev.sub,"danger",false)
                end
            elseif chief.model.PrimaryPart then
                ev.point=chief.model.PrimaryPart.Position
                technique(ev,chief,near,now)
                if not ev.rage and chief.hum.Health<=chief.hum.MaxHealth*.5 then
                    ev.rage=true
                    wave(ev,4)
                    breakBlock(ev,ev.at)
                    E.announce("Black Ticket reinforcements! Protect the exit.","danger",false)
                end
            end
        end
        if now>=ev.nextTell then
            ev.nextTell=now+1
            ev.objective=objective(ev)
            ev.marks={ev.point}
            local line=if now<ev.wake then "Rally in "..math.ceil(ev.wake-now).."s" elseif not ev.awake then "Rally to start the defense" else ev.objective
            if ev.chief then line..=" • "..math.ceil(100*ev.chief.hum.Health/ev.chief.hum.MaxHealth).."%" end
            if ev.evac then line="Save a block! Stand here • "..math.ceil(3-ev.savedTime).."s" end
            broadcast(ev,{id=ev.id,chapter=ev.chapter,title=ev.title,line=line,sub=ev.sub,point=ev.evac or ev.point,rescue=ev.evac~=nil,
                origin=ev.at,danger=ev.awake and ev.lost<5 and math.max(0,math.ceil(ev.nextFall-now)) or nil,
                time=math.ceil(ev.endsAt-now),fall=ev.lost,active=ev.awake,leader=ev.chief~=nil})
        end
    end
    local function finish(ev,result)
        if current~=ev then return end
        current=nil
        for _,r in ev.friends or {} do N.removeResponder(r) end
        for _,m in ev.monsters do if m.npcHunter then hunters.remove(m) end end
        broadcast(ev,{clear=true})
        if result~="won" then return end
        for p,l in ev.joined do
            local root=onFoot(p)
            if root and (root.Position-ev.at).Magnitude<160 and life(p)==l then
                local key="lineNine"..ev.chapter
                local first=not l.flags[key]
                l.flags[key]=true
                local amount=(if first then 28 else 6)+math.min(5,ev.saved or 0)*2
                local had=L.S.opened.have(l)
                L.Forge.gain(l,amount,ev.rank,if first then 1 else 0)
                l.flags["lineReport"..ev.chapter]=ev.story.ending
                Kit.grant(L,p,{log=ev.title.." • "..ev.story.ending},nil,nil,{title=string.upper(ev.title),what="gift",rank=ev.rank},had)
            end
        end
    end
    E.KINDS.streetWar={start=start,step=step,finish=finish,hurt=function(ev,m,amount,p)
        if amount>0 then credit(ev,p) end
    end}
    local function launch(chapter)
        if current or not hunters then return end
        local now=os.clock()
        local ev=E.begin("streetWar",{rank=math.clamp(E.crowdRank(),2,6),at=Map.marks.plaza},{chapter=chapter})
        if ev then E.bigTake(now,"streetWar") end
        return ev
    end
    local function fail(text) return {ok=false,error=text} end
    L.S.handlers.hwStreetWar=function(p,s,a)
        local l=life(p)
        if type(a)~="table" or not l or not onFoot(p) then return fail("Enter the city first.") end
        local now=os.clock()
        if a.mode=="view" then
            local rows={}
            for i,v in episodes do
                local done=l.flags["lineNine"..i]
                rows[i]={name=v.name,summary=if done then v.ending else v.opening,done=done==true}
            end
            return {ok=true,rows=rows,chapter=current and current.chapter,id=current and current.id,
                choice=l.flags.lineNinePath,offer=l.flags.lineNine1==true}
        end
        if a.mode=="choose" then
            if not l.flags.lineNine1 or l.flags.lineNinePath or (a.path~="engineer" and a.path~="hunter") then return fail("That choice is unavailable.") end
            l.flags.lineNinePath=a.path
            local message=if a.path=="hunter" then "You gave the tape to the hunters. They found a weakness in every rogue leader's armor." else "You gave the tape to the station crew. They taught you to restore relays under fire."
            Kit.grant(L,p,{log=message},message)
            return {ok=true}
        end
        local why=L.busy(p)
        if why then return fail(why) end
        if a.mode=="start" then
            if type(a.chapter)~="number" or not episodes[a.chapter] then return fail("Pick a chapter.") end
            for _,other in E.list do
                if ({streetWar=true,invasion=true,worldBoss=true,bigHunt=true,saltwind=true,jeju=true,kettlehorn=true})[other.kind] then return fail("A major battle is already underway.") end
            end
            local wait=math.max(lastAt+420-now,E.handWait(now))
            if wait>0 then return fail("The city needs "..math.ceil(wait).."s to regroup.") end
            if not launch(a.chapter) then return fail("The street is closed.") end
        elseif a.mode~="join" or not current or current.id~=a.id then return fail("This operation has ended.") end
        local ev=current
        if (ev.rally[p] or 0)>now then return fail("Wait a few seconds to rally again.") end
        ev.rally[p]=now+12
        local pos=spot(ev,p.UserId%12,19)+V(0,4,0)
        local ch=p.Character
        pcall(function()p:RequestStreamAroundAsync(pos,3)end)
        if current~=ev or ch~=p.Character or not onFoot(p) or life(p)~=l or L.busy(p) then return fail("Rally interrupted.") end
        L.leaveHome(p)
        ch:PivotTo(CFrame.new(pos))
        E.rootOf(p).AssemblyLinearVelocity=V(0,0,0)
        return {ok=true}
    end
    return function(now)
        if now>=nextTime and not current then
            -- (it waits its turn like everything big, and for Hunters it fits)
            if not E.bigFree(now) or E.crowdRank()<2 then nextTime=now+90 return end
            return launch(rotation)
        end
    end
end
