-- One score per encounter. Server and camera use the same timing and palette.
local Art={}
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
local titles={"Breaker","Needle Gate","Earthsplitter","Fang Fan","Starfall","Undertow","Scissors","Crown of Ash"}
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
 local p={key=key,form=form,hue=(hues[palette]+v*.039)%1,arc=.32+.58*v,
    sign=if math.floor(seed/8)%2==0 then 1 else -1,variant=v,
    speed=1.54-.06*(rank or 4)+(seed%11)*.023,spread=15+math.floor(seed/31)%9,
    title=if type(move)=="string" then move else titles[form],rays=3+math.floor(seed/83)%5}
 model:SetAttribute("Overture",workspace:GetServerTimeNow())
 model:SetAttribute("ScoreForm",form)
 model:SetAttribute("ScoreTurn",p.sign*p.arc)
 return p
end
-- Each mark is locked before the wind-up. Later hits leave a route out of the first.
function Art.cast(p,here,there,dir,emit)
 local f,s,t=p.form,p.spread+p.variant*2,p.speed
 -- Skew the cast relative to the marked target, consistently for this opponent.
 local offset=(p.variant-.5)*.32
 dir=(dir+Vector3.new(-dir.Z,0,dir.X)*offset).Unit
 local side=Vector3.new(-dir.Z,0,dir.X)*p.sign
 local function line(origin,v,len,width,delay)
    emit("line",origin,{dir=v,length=len,width=width},t+delay)
 end
 local function pool(at,r,delay) emit("circle",at,{radius=r},t+delay) end
 local function band(at,r,delay) emit("ring",at,{inner=r,radius=r+8},t+delay) end
 if f==1 then
    pool(there,s*.58,0)
    band(there,s*.82,.87)
 elseif f==2 then
    for i=-1,1 do line(here+side*i*s,dir,88,7,(i+1)*.27) end
 elseif f==3 then
    line(there-dir*35,dir,70,10,0)
    for i=-1,1,2 do pool(there+side*s*i,8,.72) end
 elseif f==4 then
    for i=-1,1 do line(here,(dir+side*i*p.arc).Unit,84,6,math.abs(i)*.54) end
 elseif f==5 then
    for i=0,3 do
        local a=p.arc+i*math.pi/2
        pool(there+(dir*math.cos(a)+side*math.sin(a))*s,7,i*.22)
    end
    pool(there,8,1.12)
 elseif f==6 then
    band(here,s+10,0)
    band(here,s-1,.73)
    pool(here,s-6,1.38)
 elseif f==7 then
    for i=-1,1,2 do
        local v=(dir+side*i*(.6+p.arc)).Unit
        line(there-v*40,v,80,8,(i+1)*.39)
    end
    pool(there+side*s,7,1.23)
 else
    band(there,s,0)
    line(there-side*34,side,68,8,.84)
    line(there-dir*34,dir,68,8,1.45)
 end
end
return Art
