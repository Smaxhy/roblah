-- One score per encounter. Server and camera use the same timing and palette.
local Art={}
-- Encounter ID, choreography and in-game skill name.
local book=require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("BossBook"))
Art.book=book
local named={
 goblin_chief=21,bat_matriarch=48,kobold_tunnel_boss=32,brood_mother=54,hob_captain=71,
 bone_captain=36,orc_warlord=13,naga_matriarch=66,elf_huntmaster=47,frost_bear=15,
 wraith_lord=64,forge_lord=31,golem_lord=16,wyvern_queen=82,ice_elf_warchief=25,
 hive_matron=58,dark_matriarch=74,dragonkin_tyrant=41,hollow_king=68,frost_jarl=35,
 lich_archivist=84,demon_noble=11,stormwing_lord=42,last_furnace=81,labyrinth_lord=26,
 trial_boss_1=38,trial_boss_2=85,trial_boss_3=18,
 vigil=64,arcflash=72,vesper=41,rimeheart=35,bastion=16,oldcairn=36,cinderjaw=81,
 ashmaw=51,hollowcoil=66,stormcrown=82,winterjarl=15,deepcoil=57,oldmarrow=48,
}
local hues={.035,.57,.27,.77,.51,.095,.4,.94}
function Art.bind(model,key,theme,rank,move)
 local seed=19
 for i=1,#key do seed=(seed*131+string.byte(key,i))%2147483647 end
 local code=named[key]
 local form=if code then math.floor(code/10) else 1+seed%8
 local palette=if code then code%10 else 1+math.floor(seed/23)%8
 local t=string.lower(theme or "")
 if not code then
    if t:find("ice") or t:find("snow") or t:find("frost") then palette=5
    elseif t:find("lava") or t:find("forge") or t:find("caldera") then palette=1
    elseif t:find("grove") or t:find("hive") then palette=3 end
 end
 local v=((seed*48271)%2147483647)/2147483647
 local act=book[key] or book["mid_"..tostring(theme)] or {"IBG",move or "Heavy Guard"}
 local p={script=act[1],key=key,form=form,hue=(hues[palette]+v*.039)%1,arc=.32+.58*v,
    sign=if math.floor(seed/8)%2==0 then 1 else -1,variant=v,
    speed=1.54-.06*(rank or 4)+(seed%11)*.023,spread=15+math.floor(seed/31)%9,
    title=act[2],rays=3+math.floor(seed/83)%5}
 model:SetAttribute("Overture",workspace:GetServerTimeNow())
 model:SetAttribute("Dance",p.script)
 model:SetAttribute("ScoreForm",form)
 model:SetAttribute("ScoreTurn",p.sign*p.arc)
 return p
end
-- A score spells a three-beat skill. Each mark locks at announcement.
-- Call without onlyBeat to preview all three from a single position.
function Art.cast(p,here,there,dir,emit,onlyBeat)
 local side=Vector3.new(-dir.Z,0,dir.X)
 local v=there
 local t=p.speed
 local code
 local struck
 local function mark(shape,at,o)
    o.beat=code
    o.struck=struck
    emit(shape,at,o,t)
 end
 local function ray(at,d,len,w)
    mark("line",at,{dir=d.Unit,length=len,width=w})
 end
 local function pool(at,r) mark("circle",at,{radius=r}) end
 local function band(at,a,b) mark("ring",at,{inner=a,radius=b}) end
 local function fan(at,d,r,a) mark("cone",at,{dir=d.Unit,radius=r,angle=a}) end
 for i=onlyBeat or 1,onlyBeat or 3 do
    struck={}
    code=p.script:sub(i,i)
    t=p.speed+(if onlyBeat then 0 else (i-1)*.8)
    if code=="A" then ray(here,dir,110,7)
    elseif code=="B" then pool(v,10)
    elseif code=="C" then ray(v-side*32,side,64,9)
    elseif code=="D" then fan(v+dir*14,-dir,29,42)
    elseif code=="E" then band(here,17,28)
    elseif code=="F" then fan(here,dir,45,72)
    elseif code=="G" then for j=-1,1,2 do ray(here+side*j*12,dir,80,8) end
    elseif code=="H" then ray(v-(side+dir)*22,side+dir,62,10)
    elseif code=="I" then pool(here,15)
    elseif code=="J" then for j=-1,1,2 do fan(v+side*j*21,-side*j,17,65) end
    elseif code=="K" then for j=-1,1 do pool(v+dir*j*18,6) end
    elseif code=="L" then fan(here,dir-side*.8,52,70)
    elseif code=="M" then for j=0,3 do pool(v+side*math.cos(j*math.pi/2)*18+dir*math.sin(j*math.pi/2)*18,7) end
    elseif code=="N" then fan(here,dir,81,24)
    elseif code=="O" then band(v,11,20)
    elseif code=="P" then for j=-1,1,2 do ray(here,dir+side*.48*j,76,6) end
    elseif code=="Q" then band(here,31,40)
    elseif code=="R" then fan(here,dir+side*.8,52,70)
    elseif code=="S" then for j=-1,1,2 do ray(v-side*34+dir*13*j,side,68,6) end
    elseif code=="T" then for j=0,2 do local a=j*math.pi*2/3 pool(v+(dir*math.cos(a)+side*math.sin(a))*13,6) end
    elseif code=="U" then pool(v+dir*11,9)
    elseif code=="V" then for j=-1,1,2 do fan(here,dir+side*j*.9,50,32) end
    elseif code=="W" then ray(v-dir*28,dir,56,13)
    elseif code=="X" then ray(v-(dir-side)*24,dir-side,68,8)
    elseif code=="Y" then for j=0,2 do local a=j*math.pi*2/3 ray(here,dir*math.cos(a)+side*math.sin(a),48,6) end
    elseif code=="Z" then
        for j=-1,1 do
            local k=if j==0 then -1 else 1
            ray(v+dir*(j*18-9)-side*8*k,dir*18+side*16*k,24,5)
        end
    end
 end
end
-- Never move an existing damage mark. A new beat may track a new position.
-- Static traps stay at the original mark. Projectiles turn toward the target,
-- hunters pounce ahead of a fleeing player and storms seek the back line.
-- Vesra builds a glass prison at the original mark. Haeryun cuts a
-- corridor through the crater, then floods it from the far end.
local islands={
    vesra={script="YOB",hot="SMO",name="Glass Prison",rage="Queen's Lattice",hue=.48,
        hints={"Slip between spokes","Wait in the middle","Leave the nest"},
        late={"Stay between rails","Leave the marked nests","Keep inside the ring"}},
    haeryun={script="GIK",hot="PWF",name="Caldera Rush",rage="Mountain Splitter",hue=.047,
        hints={"Move between cracks","Back away from the drake","Dodge the lava trail"},
        late={"Stay between the cracks","Leave the centre lane","Run behind the drake"}},
}
function Art.island(p,hot)
    local row=islands[p.key]
    if not row then return p end
    local q=table.clone(p)
    q.script=if hot then row.hot else row.script
    q.hints=if hot then row.late else row.hints
    q.title=if hot then row.rage else row.name
    q.hue=row.hue q.hot=hot
    q.speed=if hot then 1.12 else 1.36
    return q
end
local function islandBeat(p,i,here,there,dir,far,emit)
    local offset=Vector3.new(there.X-here.X,0,there.Z-here.Z)
    local forward=if offset.Magnitude>.1 then offset.Unit else dir
    local side=Vector3.new(-forward.Z,0,forward.X)
    local struck={}
    local function put(shape,at,options)
        options.beat=p.script:sub(i,i)
        options.struck=struck
        emit(shape,at,options,p.speed)
    end
    local function line(a,d,len,width) put("line",a,{dir=d.Unit,length=len,width=width}) end
    local function fire(a,r) put("circle",a,{radius=r}) end
    local function ring(a,r,R) put("ring",a,{inner=r,radius=R}) end
    if p.key=="vesra" then
        if p.hot then
            if i==1 then
                for j=-1,1,2 do line(there+side*j*11-forward*31,forward,62,7) end
            elseif i==2 then
                fire(there,10)
                if far and (far-there).Magnitude>14 then fire(far,10) end
            else ring(there,17,37) end
        elseif i==1 then
            for j=0,5 do
                local a=j*math.pi/3
                local ray=forward*math.cos(a)+side*math.sin(a)
                line(there+ray*10,ray,32,5)
            end
        elseif i==2 then ring(there,10,27)
        else fire(there,11) end
    elseif p.hot then
        if i==1 then
            for j=-1,1,2 do line(here+side*j*5,forward+side*.32*j,91,9) end
        elseif i==2 then line(here,forward,84,15)
        else put("cone",here,{dir=forward,angle=116,radius=48}) end
    elseif i==1 then
        for j=-1,1,2 do line(here+side*j*15,forward,93,9) end
    elseif i==2 then fire(here,21)
    else
        for j=1,4 do fire(here+forward*j*18,10) end
    end
end
function Art.perform(p,here,there,dir,sample,emit)
 local function step(i)
    local current,velocity,far=sample()
    if not current then return end
    if islands[p.key] then islandBeat(p,i,here,there,dir,far,emit) return end
    local code=p.script:sub(i,i)
    local goal=there
    if string.find("ADHKNPWX",code,1,true) then
        goal=current
        if code=="D" or code=="K" or code=="H" then
            local travel=velocity*.34
            if travel.Magnitude>7 then travel=travel.Unit*7 end
            goal+=travel
        end
    elseif string.find("MZTU",code,1,true) then
        goal=far or current
    end
    local flat=Vector3.new(goal.X,here.Y,goal.Z)
    local aim=flat-here
    Art.cast(p,here,flat,if aim.Magnitude>.5 then aim.Unit else dir,emit,i)
 end
 step(1)
 task.delay(.8,step,2)
 task.delay(1.6,step,3)
end
return Art
