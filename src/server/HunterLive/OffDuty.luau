-- Off-duty episodes. Scene number and answers are checked on the server.
-- No birthday, random roll or raid is needed to move from one scene to the next.
local Stories={}
local series={
    {
        name="The last table",
        {
            "Market","Brannoc • Noodle stall",
            "A bent ladle holds down a stack of meal tickets. ‘Fill in for me? Keep the last table free. My old crew eats there.’ The table has seven stools and eight bowls.",
            "Tie on the apron","Ask about the eighth bowl",
            "Brannoc showed you the good knife. ‘Cut away from your thumb. Yes, even if you’re a Hunter.’",
            "‘For whoever gets home last.’ Brannoc counted the bowls again before he let you touch one."
        },
        {
            "Market","Lunch rush",
            "Three regulars order at once. The driver wants soup before her shift. The boy with a cracked tooth needs soft egg. The cook gets the noodles left in the pot. Serve them in that order.",
            "Broth","Noodles","Egg",recipe="132",success="The driver slipped you a tip. Under the coin was a meal ticket dated tomorrow, already punched."
        },
        {
            "Plaza","Mina • Last bus",
            "The driver’s eating cold soup on the curb. ‘Every year the Guild pays to put names on a wall. Every night the last bus goes past that wall empty. I want one dinner where we talk about how they lived.’",
            "Throw a noisy reunion","Save a seat for each family",
            "Mina offered the bus as a kitchen. You promised to find a band.",
            "Mina borrowed a pencil. Together you wrote invitations on the backs of the meal tickets."
        },
        {
            "Association","The night clerk",
            "The clerk slides you a box of lost property. A cook’s notebook. A terrible drawing of a fish. A recipe titled FOR EIGHT. ‘The families have never seen this. Bring it back by morning.’",
            "Copy every recipe","Make copies of the drawings",
            "Half the recipes were instructions for stretching one meal into eight. One page simply said, ‘Brannoc gets the crispy bits.’",
            "Seven people drew the same fish. Each time somebody added a hat. You laughed so loudly the clerk shushed you."
        },
        {
            "Market","For eight",
            "Brannoc won’t come out of the kitchen. ‘I was their porter. I came back with seven empty packs. Why would their families want to see me?’",
            "Sit beside him until he’s ready","Give him the box",
            "You sat on the kitchen tiles until he asked you to straighten his collar.",
            "A paper fish fell out. He knew every artist by the shape of their handwriting."
        },
        {
            "Market","Closing time",
            "Brannoc gives you the stall key. ‘What do we do next Sunday?’",
            "Run a pay-it-forward kitchen","Put the kitchen on the last bus",
            "Now anyone can leave a paid ticket on the wall. Brannoc saves the first bowl of every Sunday for you.",
            "Mina painted a soup bowl on the bus. After midnight the whole neighbourhood knows where to find a hot meal."
        }
    },
    {
        name="Side B",
        {
            "Plaza","Nari • Street musician",
            "A girl is playing a piano with three working keys. A coin lands in the case. She flips it back. ‘Keep it. I need a second pair of hands.’",
            "Take the low notes","Ask to hear her song",
            "You missed the first note. She missed the next one on purpose. By the third you were both laughing.",
            "She played a tune called Last Bus Home. For a second you could hear tyres crossing a wet bridge."
        },
        {
            "Plaza","First rehearsal",
            "Nari taps the three keys. Watch the lights and listen. Play the same notes back.",
            "Low","Middle","High",notes=4,success="A crowd formed. Somewhere under the applause you heard a child humming the same tune."
        },
        {
            "Market","The missing bar",
            "An old cassette in a fruit box has Nari’s tune on it. Side A is a school concert. On Side B, a boy sings the ending she never plays. Nari turns the machine off. ‘That’s my brother. We haven’t spoken in years.’",
            "Find him before the show","Let her call him herself",
            "You found a return address on the sleeve. The reply came back on a napkin. ‘Does she still rush the last bar?’",
            "You carried the keyboard outside. Through the window you saw her dial, hang up, and dial again."
        },
        {
            "Association","Sound check",
            "The night clerk lets you use the hall after closing. Nari’s brother is on the line. He plays five notes. Nari wants you to play them backwards.",
            "Low","Middle","High",notes=5,reverse=true,success="The last two notes made a chord. ‘We wrote it so neither of us could finish alone,’ Nari said."
        },
        {
            "Plaza","Opening night",
            "The borrowed speakers blow a fuse. The crowd starts heading for the station. Nari freezes with both hands above the same key.",
            "Lead the crowd in a clap","Pull the piano into the crowd",
            "One clap. Two. Then the whole square kept time, right through the rain.",
            "The piano lost a wheel. Three strangers held up the corner until the last note."
        },
        {
            "Plaza","One more song",
            "Her brother steps off the last bus, carrying a fourth piano key. ‘You kept the broken one?’ She nods. He sits down.",
            "Record the family duet","Join them for an encore",
            "Side B finally has an ending. Nari recorded a thank-you over the first ten seconds by mistake. You kept it.",
            "The first note was yours. For the first time in years, Nari let her brother play the last one."
        }
    }
}
Stories.series=series
function Stories.install(S,sim,Map,lifeOf,eligible,Forge)
    local places={Market=Map.marks.market_gate or Map.marks.forge,Plaza=Map.marks.plaza,Association=Map.marks.hq_entrance}
    local tests=setmetatable({},{__mode="k"})
    local function fail(errorText)return {ok=false,error=errorText}end
    function S.handlers.hwStories(player,session,a)
        local life=lifeOf(session)
        local root=eligible(player)
        if not life or not root or type(a)~="table" then return fail("Enter City outside a Gate to play.") end
        local f=life.flags
        if not a.id then
            local list={}
            for i,s in series do
                local n=f["tale"..i] or 1
                table.insert(list,{name=s.name,n=n,total=#s,place=s[n] and s[n][1],ending=f["ending"..i]})
            end
            return {ok=true,list=list}
        end
        local i=a.id
        if i~=1 and i~=2 then return fail("Unknown story.") end
        local s=series[i]
        local key="tale"..i
        local n=f[key] or 1
        local scene=s[n]
        if not scene then return {ok=true,ending=f["ending"..i],name=s.name} end
        local point=places[scene[1]]
        if not point then return fail("This stop is unavailable.") end
        local here=(root.Position-point).Magnitude<=25
        local puzzle=scene.notes or scene.recipe
        if not a.answer then
            local text=scene[3]
            if i==1 and n==3 and f.sundayMina then text="It’s the driver from Sunday dinner. She recognises you first. "..text end
            if i==1 and n==1 and f.ot_t_licence then text="The name on his apron looks familiar. "..text end
            if i==1 and n==6 then
                text=(if f.tableParty==1 then (if f.ending2 then "Nari played until the kitchen ran out of spoons to drum with. " else "Mina beat a rhythm on the stockpot. ") else "The families brought seven favourite dishes. ")..text
            elseif i==2 and n==6 then
                text=(if f.callBrother==1 then "You recognise the handwriting on a folded napkin. " else "Nari’s phone lights up. ‘Look behind you.’ ")..text
            end
            local notes=nil
            if scene.notes and here then
                local old=tests[player]
                if not old or old.life~=life or old.n~=n then
                    notes=""
                    for j=1,scene.notes do notes..=tostring(math.random(1,3)) end
                    tests[player]={life=life,n=n,notes=notes}
                else notes=old.notes end
            end
            return {ok=true,n=n,name=s.name,place=scene[1],point=point,here=here,who=scene[2],text=text,
                choices={scene[4],scene[5],if puzzle then scene[6] else nil},notes=notes,length=scene.notes or (scene.recipe and #scene.recipe)}
        end
        if not here or n~=a.n then return fail("Go to "..scene[1].." and reopen the scene.") end
        if life.pending or life.battle or life.run or life.duel then return fail("Finish your current activity first.") end
        local note
        if puzzle then
            local answer=scene.recipe
            if scene.notes then
                local old=tests[player]
                if not old or old.n~=n or old.life~=life then return fail("Play the tune first.") end
                answer=if scene.reverse then string.reverse(old.notes) else old.notes
            end
            if a.answer~=answer then return fail(if scene.notes then "That note was off. Listen again." else "Check who ordered first and try again.") end
            note=scene.success
            tests[player]=nil
        else
            if a.answer~=1 and a.answer~=2 then return fail("Pick a response.") end
            note=scene[5+a.answer]
            if n==3 then f[if i==1 then "tableParty" else "callBrother"]=a.answer end
        end
        f[key]=n+1
        if n==#s then
            f["ending"..i]=note
            f[if i==1 then "kitchenKey" else "cassette"]=a.answer
            local had=S.opened.have(life)
            Forge.gain(life,18,4,1)
            S.opened.tell(player,life,had,{title=string.upper(s.name),what="gift",rank=4})
            note..="  +18 crystals and a B core."
        end
        local report=sim.newReport()
        sim:push(life,report,{kind="log",text=s.name.." • "..note})
        S.pushTo(player,S.lifeResponse(session,report))
        return {ok=true,note=note,done=n==#s}
    end
end
-- Two physical meeting places. Leave the taxi lanes and gate prompts clear.
function Stories.build(Map,parent,event)
    local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
    local rgb=Color3.fromRGB
    local wood,dark,gold=rgb(135,78,48),rgb(37,41,53),rgb(255,184,87)
    for i,point in {Map.marks.market_gate or Map.marks.forge,Map.marks.plaza} do
        local pos=Map.standSpot(point,14,if i==1 then .4 else 2.2,5)
        local face=V(point.X,pos.Y,point.Z)
        if (pos-face).Magnitude<4 then continue end
        local base=CFrame.lookAt(pos,face)
        local model=Instance.new("Model")
        model.Name=series[i].name
        local function part(label,size,x,y,z,color,mat,rotation)
            local p=Instance.new("Part")
            p.Name=label p.Size=size p.CFrame=base*CF(x,y,z)*(rotation or CF())
            p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
            p.Color=color p.Material=mat or Enum.Material.Wood
            p.Parent=model
            return p
        end
        local prompt=Instance.new("ProximityPrompt")
        prompt.ObjectText=series[i].name
        prompt.ActionText=if i==1 then "Visit the stall" else "Play with Nari"
        prompt.MaxActivationDistance=10 prompt.RequiresLineOfSight=false prompt.HoldDuration=.28
        prompt.Triggered:Connect(function(p)event:FireClient(p,{offDuty=i})end)
        if i==1 then
            part("Counter",V(7,2.7,3),0,1.55,0,wood)
            prompt.Parent=part("Top",V(7.6,.23,3.5),0,3,0,rgb(242,197,137))
            for j=-1,1,2 do
                part("Post",V(.22,6.8,.22),j*3.35,3.4,1,dark)
                part("Wheel",V(.35,1.85,1.85),j*3.5,.93,0,dark).Shape=Enum.PartType.Cylinder
                local lamp=part("Paper lantern",V(1.35,.8,.8),j*2.85,5.48,-1.45,gold,Enum.Material.Neon,A(0,0,math.pi/2))
                lamp.Shape=Enum.PartType.Cylinder
                local light=Instance.new("PointLight",lamp)
                light.Range=10 light.Color=gold light.Brightness=.7
            end
            for k=-4,4 do
                local col=if k%2==0 then rgb(180,52,42) else rgb(255,226,171)
                part("Awning",V(.92,.23,4.6),k*.9,6.74,0,col,Enum.Material.Fabric,A(-.14,0,0))
                part("Valance",V(.92,.52,.1),k*.9,6.21,-2.22,col,Enum.Material.Fabric)
            end
            local pot=part("Broth",V(1.3,1.75,1.75),-1.75,3.8,0,dark,Enum.Material.Metal,A(0,0,math.pi/2))
            pot.Shape=Enum.PartType.Cylinder
            local steam=Instance.new("Smoke",pot)
            steam.Size=.7 steam.Opacity=.13 steam.RiseVelocity=1.4
            for k=0,2 do
                part("Bowl",V(.42,.86,.86),k*1.04,3.35,-.3,rgb(226,240,249),Enum.Material.SmoothPlastic,A(0,0,math.pi/2)).Shape=Enum.PartType.Cylinder
            end
        else
            part("Piano",V(6,4,1.85),0,2,.5,dark)
            part("Oak lid",V(6.2,.22,2),0,4.16,.5,wood)
            prompt.Parent=part("Keys",V(6,.4,1.5),0,2.31,-.91,wood)
            for k=1,15 do
                local x=(k-8)*.38
                part("Ivory",V(.35,.13,1.22),x,2.58,-1,if k%4==0 then gold else rgb(235,225,204),Enum.Material.SmoothPlastic)
                if k%7~=3 and k%7~=0 then part("Ebony",V(.18,.18,.68),x+.19,2.7,-.75,dark) end
            end
            part("Bench",V(3,.38,1.4),0,1.13,-3,wood)
            for k=-1,1,2 do part("Foot",V(.2,1,1),k*1.28,.51,-3,dark) end
            part("Sheet music",V(1.7,1.15,.06),0,3.32,-.48,rgb(254,232,178),Enum.Material.SmoothPlastic)
        end
        model.Parent=parent
    end
end
return Stories
