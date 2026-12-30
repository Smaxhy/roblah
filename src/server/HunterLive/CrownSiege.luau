-- The city raid shares Arcs' event, scoring, cleanup and rank curve.
local V=Vector3.new
local Score=require(script.Parent.EncounterScore)
local inside=require(script.Parent.WorldBoss).inside
return function(L,inv,IV,Kit,scaleTo)
    local E,Map=L.events,L.Map
    local B={}
    local serial=8300000
    local ready=0
    -- District centres can land inside a tower. Find a wide street before
    -- using standSpot, which expects a clear path from the starting point.
    function B.street(pos)
        if not Map.openAt or Map.openAt(pos,10) then return pos end
        local best,bestDistance=nil,180
        for _,pt in Map.waypoints do
            local dist=Kit.flat(pt,pos)
            if dist<bestDistance and Map.openAt(pt,8) then best,bestDistance=pt,dist end
        end
        return best or pos
    end
    local function active(ev,f)
        return inv.ev==ev and ev.state=="running" and (f.state=="general" or f.state=="waves" or f.state=="waiting")
    end
    local function targets(ev)
        return if ev.phase=="throne" then {ev.throne} else ev.fronts
    end
    local function snapshot(ev,now)
        local rows={}
        for _,f in targets(ev) do
            local g=f.general
            -- (a fallen general's body is gone a moment later: its row stays, without its health)
            if g and Kit.gone(g.model) then g=nil end
            table.insert(rows,{label=f.label,at=Kit.v3t(f.pos),state=f.state,wave=f.wave,
                delay=math.max(0,math.ceil((f.arrival or ev.warnUntil)-now)),key=f.def.key,
                hp=math.ceil(math.max(0,f.hp)),people=f.people,count=#E.near(f.pos,125),
                siegeTime=f.channel and math.max(0,math.ceil(f.channel-now)),goal=f.goal and g and math.floor(100*f.goal/g.hum.MaxHealth),
                boss=g and f.def.name,percent=g and math.ceil(g.hum.Health/g.hum.MaxHealth*100)})
        end
        return {id=ev.id,rows=rows,phase=ev.phase,time=math.max(0,math.ceil(ev.endsAt-now))}
    end
    function B.pulse(ev,now)
        if now<(ev.broadcastAt or 0) then return end
        ev.broadcastAt=now+1
        local data=snapshot(ev,now)
        for _,p in E.cityPlayers() do E.send(p,{siege=data}) end
    end
    function B.wreck(f)
        local ok,b=Map.collapseNear(f.pos,150)
        if not ok or not b then return end
        for _,p in E.near(b.center,420) do
            E.send(p,{siege={fall=Kit.v3t(b.center),size={b.w,b.h,b.d},key=f.def.key}})
        end
    end
    -- the whole city stands under their sky for as long as they are here (Hunter/WorldMoods.STAGES)
    function B.sky(on)
        pcall(function()
            local f=game:GetService("ReplicatedStorage"):FindFirstChild("BitLevelingCity")
            if f then f:SetAttribute("LightStage_city",on and "siege" or nil) end
        end)
    end
    function B.open(ev)
        local now=os.clock()
        ready=now+600
        B.sky(true)
        local gap=if #E.cityPlayers()>=6 then 30 else 70
        for i,f in ev.fronts do f.arrival=ev.warnUntil+(i-1)*gap end
        B.pulse(ev,now)
        E.cine(E.near(ev.at,420),{kind="crownRise",at=Kit.v3t(ev.at),rank=ev.rank,title="THE OLD CROWNS",sub="Hold two districts. Then meet at the plaza."})
    end
    function B.intro(ev,f,g,now)
        local key=f.def.key
        local score=Score.bind(g.model,"ws_"..key.."_"..string.sub("edcbas",ev.rank,ev.rank),f.def.kind,ev.rank,nil)
        g.busyUntil=now+4.6
        local guard=g.guard
        g.guard=function(...)
            if os.clock()<now+4.6 then return 0,true end
            return guard(...)
        end
        f.castAt=now+6
        f.turn=0
        local frame,size=g.model:GetBoundingBox()
        E.cine(E.near(f.pos,185),{kind="worldBoss",body=g.model,score=score,at=Kit.v3t(g.model.PrimaryPart.Position),
            center=Kit.v3t(frame.Position),extent=Kit.v3t(size),siegeBoss=true,
            rank=ev.rank,title=f.def.name,sub=f.def.line,hold=4,scale=3})
    end
    function B.attack(ev,f,now)
        local g=f.general
        if f.channel then
            local blocked=g.hum.Health<=f.goal
            if not blocked and now<f.channel then return end
            f.channel=nil
            g.siegeUntil=nil
            f.goal=nil
            g.busyUntil=now+(if blocked then 3 else .5)
            f.castAt=g.busyUntil
            if not blocked then B.wreck(f) end
            for _,p in E.near(f.pos,165) do
                E.send(p,{siege={message=if blocked then "Building saved! The Crown is stunned for 3s." else "The Crown broke through. A building fell."}})
            end
            return
        end
        if now<f.castAt or not g.model.PrimaryPart then return end
        if now<(g.busyUntil or 0) and now<f.castAt+2 then return end
        local at=g.model.PrimaryPart.Position
        local center=V(at.X,f.pos.Y,at.Z)
        local players=E.near(center,100)
        if #players==0 then return end
        f.turn+=1
        local enraged=g.hum.Health<=g.hum.MaxHealth*.5
        if enraged and not f.enraged then
            f.enraged=true
            f.channel=now+8
            g.siegeUntil=f.channel
            f.goal=math.max(0,g.hum.Health-g.hum.MaxHealth*.08)
            g.busyUntil=f.channel
            for _,p in players do
                E.send(p,{siege={message="Save a building! Take 8% off the boss's health in 8s."}})
            end
            return
        end
        g.model:SetAttribute("Overture",workspace:GetServerTimeNow())
        f.castAt=now+(if enraged then 6 else 9)
        local key=f.def.key
        local struck={}
        local function mark(shape,pos,delay,o)
            serial+=1
            local id=serial
            local msg={fx="telegraph",id=id,source="boss",shape=shape,at=Kit.v3t(pos),time=delay,
                dir=o.dir and Kit.v3t(o.dir),width=o.width,length=o.length,radius=o.radius,inner=o.inner}
            for _,p in E.near(pos,260) do E.send(p,msg) end
            task.delay(delay,function()
                local live=active(ev,f) and g.hum.Health>0 and not Kit.gone(g.model)
                for _,p in E.near(pos,260) do
                    E.send(p,{fx="telegraphEnd",id=id,hit=live})
                    if not live then continue end
                    E.send(p,{siege={impact=msg,key=key}})
                    local root=E.rootOf(p)
                    local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                    if root and h and h.Health>0 and not struck[p] and math.abs(root.Position.Y-pos.Y)<32 and inside(shape,pos,o,root.Position) then
                        struck[p]=true
                        L.strikePlayer(g,p,h.MaxHealth*(if key=="echo" then .35 else .25))
                    end
                end
            end)
        end
        if key=="tide" then
            for i=1,3 do mark("ring",center,1+i*.62,{inner=i*19-12,radius=i*19+3}) end
        elseif key=="stone" then
            for i=1,(if enraged then 3 else 2) do
                local a=f.turn*.63+i*math.pi/(if enraged then 3 else 2)
                local dir=V(math.sin(a),0,math.cos(a))
                mark("line",center-dir*54,1.6+i*.25,{dir=dir,width=13,length=108})
            end
        elseif key=="thorn" then
            for i=1,math.min(5,#players) do
                local r=E.rootOf(players[(i+f.turn-2)%#players+1])
                if r then mark("circle",V(r.Position.X,center.Y,r.Position.Z),1.8,{radius=if enraged then 16 else 12}) end
            end
        else
            local gap=if f.turn%2==1 then 14 else 32
            mark("circle",center,2.25,{radius=gap})
            mark("ring",center,2.25,{inner=gap+(if enraged then 10 else 16),radius=80})
        end
    end
    function B.finale(ev,now)
        local pos=Map.standSpot(B.street(Map.marks.plaza),14,0,9)
        local f={pos=pos,label="Central Plaza",hp=100,state="general",people=0,wave=0,
            def={key="echo",kind="hollow_king",name="The Borrowed Voice",line="Find the safe band between the red circles."}}
        local g=Kit.boss(L,E,ev,f.def.kind,pos+V(0,4,0),{rank=ev.rank,incident=ev.ownInc,
            hp=58+18*math.clamp(#E.near(pos,600)-1,0,8),dmg=1.65,scale=3.6,name=f.def.name,title=f.def.line,take=function() return 1 end})
        if not g then E.finish(ev,"over","The plaza could not open.") return end
        scaleTo(g,ev.rank)
        L.tuneMob(g,ev.rank)
        Kit.fit(L,g,{rank=ev.rank,near=E.near(pos,600)})
        g.home=pos
        f.general=g
        ev.phase="throne"
        ev.throne=f
        ev.at=pos
        ev.marks={pos}
        ev.endsAt=now+780
        ev.sub="The Borrowed Voice • Central Plaza"
        ev.objective="Open DEFEND CITY and rally to the plaza. Stand in the clear band when the circles appear."
        E.announce("The emergency channel is speaking in your voice. Rally to Central Plaza!","danger",true,{inside={pos,2400},title="THE BORROWED VOICE",key="event:"..ev.id})
        B.wreck(f)
        f.wakeAt=now+22
        f.take=g.guard
        g.busyUntil=f.wakeAt
        g.guard=function() return 0,true end
        ev.broadcastAt=0
        B.pulse(ev,now)
    end
    function B.last(ev,now)
        local f=ev.throne
        local g=f.general
        if g.hum.Health<=0 then
            for _,p in E.near(f.pos,145) do E.scoreOf(ev,p).pts+=IV.points.general end
            E.finish(ev,"won","Channel 30 is quiet. The city is yours again.")
        elseif Kit.gone(g.model) or now>=ev.endsAt then
            E.finish(ev,"lost","The Borrowed Voice took the plaza.")
        elseif f.wakeAt then
            if now>=f.wakeAt or #E.near(f.pos,105)>0 then
                f.wakeAt=nil
                g.guard=f.take
                B.intro(ev,f,g,now)
            end
        else B.attack(ev,f,now) end
    end
    local function fail(message) return {ok=false,error=message} end
    local function waiting(life)
        local f=life.flags
        if not f or not f.invasion_won or not f.ws_crown_end or f.channelChoice then return nil end
        local voice=if f.hc_ujin_first then "Ujin" else "Doyeon"
        local count=tonumber(f.channelSaved)
        local question=if count then "We counted "..count.." at the shelter. Somebody’s still tapping on the line." else "The plaza is clear. Somebody’s still tapping on the line."
        return {voice=voice,line=question.." It’s you, before the first Gate. What should I tell them?"}
    end
    local function reply(p,s,life,id)
        local call=waiting(life)
        if not call or (id~="shelter" and id~="strike") then return fail("That call is over.") end
        local note=if id=="shelter" then "“Count the footsteps on the way out.” A child repeats it. Years later, the shelter crew still says it. Your rescues now repair 22 ward health."
            else "“Break the crown when it rings.” You hear a pencil scratch. The same words are on the back of your hand. You now hit sieging Crowns 20% harder during their eight-second charge."
        life.flags.channelChoice=id
        local report=L.sim.newReport()
        L.sim:push(life,report,{kind="log",text=call.voice.." • "..note})
        L.S.pushTo(p,L.S.lifeResponse(s,report))
        return {ok=true,note=note}
    end
    L.S.handlers.hwSiege=function(p,s,a)
        local life=L.lifeOf(s)
        if not life or not E.inCity(p) or type(a)~="table" then return fail("Enter the city first.") end
        local now=os.clock()
        local ev=inv.ev
        -- (can: this Hunter may call one, so the page doesn't offer a button that says no)
        if a.mode=="view" then return {ok=true,data=ev and snapshot(ev,now),story=waiting(life),can=life.flags~=nil and life.flags.ws_crown_end~=nil} end
        if a.mode=="reply" then return reply(p,s,life,a.choice) end
        local why=L.busy(p)
        if why then return fail(why) end
        if a.mode=="start" then
            if ev then return fail("The invasion has already begun. Open Defend City again.") end
            if not (life.flags and life.flags.ws_crown_end) then return fail("Finish Old Crowns in your life story to call the invasion. Anyone in the city can join one.") end
            if now<ready then return fail("City repairs in progress. Try again in "..math.ceil(ready-now).."s.") end
            for _,other in E.list do
                if ({worldBoss=true,saltwind=true,jeju=true,kettlehorn=true,bigHunt=true,invasion=true,streetWar=true})[other.kind] then return fail("Finish the current city event first.") end
            end
            if E.handWait(now)>0 then return fail("Another major event just happened. Try again in "..math.ceil(E.handWait(now)).."s.") end
            ev=inv.start({warn=24})
            if not ev then return fail("Could not open the invasion.") end
            E.bigTake(now,"invasion")
            return {ok=true,data=snapshot(ev,now)}
        end
        if not ev or a.mode~="join" or a.id~=ev.id or a.phase~=ev.phase or type(a.index)~="number" then return fail("The battle changed. Pick a front again.") end
        local f=targets(ev)[a.index]
        if not f or not active(ev,f) then return fail("That district is closed.") end
        ev.travel=ev.travel or {}
        if (ev.travel[p] or 0)>now then return fail("Wait "..math.ceil(ev.travel[p]-now).."s to rally again.") end
        ev.travel[p]=now+10
        local ch=p.Character
        local pos=Map.standSpot(f.pos,32,(p.UserId%12)*math.pi/6,4)+V(0,4,0)
        pcall(function() p:RequestStreamAroundAsync(pos,3) end)
        if p.Character~=ch or not E.inCity(p) or L.busy(p) or not active(ev,f) or not L.lifeOf(s) then return fail("Rally interrupted.") end
        L.leaveHome(p)
        ch:PivotTo(if Kit.flat(pos,f.pos)<.5 then CFrame.new(pos) else CFrame.lookAt(pos,V(f.pos.X,pos.Y,f.pos.Z)))
        local root=E.rootOf(p)
        if root then root.AssemblyLinearVelocity=Vector3.zero end
        return {ok=true}
    end
    return B
end
