-- The night crossing. Each server owns one rotating signal sequence.
-- Only the current cue is broadcast. The full answer stays here.
local V=Vector3.new
local names={"Moon","Sun","Star"}
local colors={Color3.fromRGB(123,206,255),Color3.fromRGB(255,197,96),Color3.fromRGB(124,250,184)}
return function(L)
    -- (it stands on the city's ferry harbour: server/HunterLive/IslandHarbor. The islands are arcs)
    local harbour=L.Map.harbour
    if not harbour then return function() end end
    local origin=harbour.origin
    local pier=Instance.new("Model")
    pier.Name="Night crossing"
    local function piece(name,x,y,z,w,h,d,color,mat,solid)
        local p=Instance.new("Part")
        p.Name=name p.Anchored=true p.CanCollide=solid==true p.CanTouch=false p.CanQuery=p.CanCollide
        p.Position=origin+V(x,y,z) p.Size=V(w,h,d) p.Material=mat p.Color=color p.Parent=pier
        return p
    end
    local function prompt(host,action,name,fn)
        local pp=Instance.new("ProximityPrompt")
        pp.HoldDuration=.23 pp.ActionText=action pp.ObjectText=name
        pp.MaxActivationDistance=10 pp.RequiresLineOfSight=false
        pp.Triggered:Connect(fn) pp.Parent=host
        return pp
    end
    local dark=Color3.fromRGB(38,52,70)
    local pads={}
    local entry=piece("Harbour receiver",-6,5.9,399,3,3.4,2,dark,Enum.Material.Metal,true)
    piece("Receiver lamp",-6,7.8,399,2.7,.45,1.8,colors[2],Enum.Material.Neon)
    harbour.places.Crossing=entry.Position
    local function eligible(p)
        local w=L.walking[p]
        local s=L.S.sessions[p]
        local life=s and L.lifeOf(s)
        local ch=p.Character
        local h=ch and ch:FindFirstChildOfClass("Humanoid")
        if not w or w.dungeon or not life or not h or h.Health<=0 or not ch.PrimaryPart
            or life.pending or life.battle or life.run or life.duel or (L.arena and L.arena.of(p)) then return end
        local pos=ch.PrimaryPart.Position
        if (pos-entry.Position).Magnitude>88 then return end
        return life,pos
    end
    local gameState
    local cooldown=0
    local receiver
    local function send(p,mode,text,seconds,index)
        local g=gameState
        if not p.Parent then return end
        L.event:FireClient(p,{crossing={mode=mode,text=text,seconds=seconds,index=index,
            round=g and g.round or 0,errors=g and g.errors or 0,origin=origin,sea=harbour.sea}})
    end
    local function broadcast(mode,text,seconds,index)
        for p in gameState.team do send(p,mode,text,seconds,index) end
    end
    local function progress(g)
        local note=if g.reverse then "Ring bells backwards" else "Ring bells in order"
        return note.."    "..g.solved.." / "..#g.code
    end
    local function finish(now,won)
        local g=gameState
        if not g then return end
        gameState=nil
        cooldown=now+(if won then 30 else 8)
        receiver.ActionText="Resetting"
        for p,data in g.team do
            local life=eligible(p)
            if life~=data.life then
                send(p,"clear","",0)
            elseif won and data.hits>0 then
                local first=not life.flags.crossingMedal
                local n=if first then 24 else 4
                life.flags.crossingMedal=true
                local had=L.S.opened.have(life)
                L.Forge.gain(life,n,if first then 5 else nil,if first then 1 else nil)
                L.S.opened.tell(p,life,had,{title="THE FERRY IS HOME",what="gift",rank=if first then 5 else 1})
                local line=if first then "Ferry home! +24 crystals and an A core." else "Ferry home! +4 crystals."
                send(p,"win",line,6)
                local report=L.sim.newReport()
                L.sim:push(life,report,{kind="log",text="Night crossing • "..line})
                L.S.pushTo(p,L.S.lifeResponse(L.S.sessions[p],report))
            elseif won then
                send(p,"win","Ferry home! Ring a correct bell to earn loot.",6)
            else
                send(p,"lost","The pilot turned back. Try again in 8 seconds.",5)
            end
        end
    end
    local function round(now)
        local g=gameState
        g.round+=1
        g.reverse=g.round==3
        g.solved=0 g.code={} g.cursor=0
        for i=1,g.round+2 do
            local pick=math.random(1,3)
            if pick==g.code[i-1] then pick=pick%3+1 end
            g.code[i]=pick
        end
        g.mode="listen" g.next=now+2.3
        broadcast("listen",if g.reverse then "Echo interference! Play this one BACKWARDS." else "Watch the bells. Remember their order.",2.3)
    end
    local function ring(p,i)
        local now=os.clock()
        local g=gameState
        local data=g and g.team[p]
        if not data or g.mode~="answer" or now>=g.deadline or now<g.guard then return end
        local life,pos=eligible(p)
        if not life or data.life~=life or (pos-pads[i].Position).Magnitude>11 then return end
        g.guard=now+.45
        local expected=g.code[if g.reverse then #g.code-g.solved else g.solved+1]
        if expected~=i then
            g.errors+=1
            if g.errors>=3 then finish(now,false) return end
            g.mode="listen" g.solved=0 g.cursor=0 g.next=now+2
            broadcast("mistake",if g.reverse then "Wrong bell. Listen again, then reverse." else "Wrong bell. Listen again.",2)
            return
        end
        data.hits+=1
        g.solved+=1
        if g.solved<#g.code then
            broadcast("answer",progress(g),g.deadline-now,i)
        elseif g.round==3 then
            finish(now,true)
        else
            g.mode="sail" g.next=now+2.5
            broadcast("sail",if g.round==1 then "‘We see your lights!’" else "‘Something is repeating our calls…’",2.5,i)
        end
    end
    for i,off in {V(-31,6,411),V(0,6,439),V(31,6,411)} do
        piece("Bronze base",off.X,4.95,off.Z,3,1.5,3,dark,Enum.Material.Metal,true)
        local bell=piece(names[i],off.X,7,off.Z,3.2,3,3.2,colors[i],Enum.Material.Neon)
        bell.Shape=Enum.PartType.Ball
        bell.Name="SignalBell" -- (client/WorldGlow draws it as a light, not a lit ball)
        pads[i]=bell
        prompt(bell,"Ring",names[i],function(p) ring(p,i) end)
    end
    receiver=prompt(entry,"Start crossing","Channel 30 • 1–6 players",function(p)
        local now=os.clock()
        local life,pos=eligible(p)
        if not life or (pos-entry.Position).Magnitude>11 then return end
        if now<cooldown then send(p,"note","Next boat in "..math.ceil(cooldown-now).."s",3) return end
        local g=gameState
        if not g then
            if not life.flags.ws_isle_end then send(p,"note","Finish the Saltwind story or join a friend's boat.",4) return end
            g={mode="join",team={},errors=0,round=0,next=now+12}
            gameState=g
            receiver.ActionText="Join crossing"
        end
        if g.team[p] then return end
        local n=0
        for _ in g.team do n+=1 end
        if g.mode~="join" or now>=g.next or n>=6 then send(p,"note","Crew departed. Wait for the next boat.",3) return end
        g.team[p]={life=life,hits=0}
        broadcast("join","Crew "..(n+1).."/6  •  Walk to the bells and hold the prompt.",g.next-now)
    end)
    pier.Parent=L.world
    return function(now)
        local g=gameState
        if not g then
            if cooldown>0 and now>=cooldown then cooldown=0 receiver.ActionText="Start crossing" end
            return
        end
        for p,data in g.team do
            if eligible(p)~=data.life then
                g.team[p]=nil
                send(p,"clear","",0)
            end
        end
        if not next(g.team) then finish(now,false) return end
        if g.mode=="answer" then
            if now>=g.deadline then finish(now,false) end
        elseif now>=g.next then
            if g.mode=="listen" then
                g.cursor+=1
                local index=g.code[g.cursor]
                if index then
                    broadcast("cue",g.cursor.."  •  "..names[index],1.15,index)
                    g.next=now+1.15
                else
                    g.mode="answer"
                    g.deadline=now+12+5*#g.code
                    g.guard=now
                    broadcast("answer",progress(g),g.deadline-now)
                end
            else
                receiver.ActionText="At sea"
                round(now)
            end
        end
    end
end
