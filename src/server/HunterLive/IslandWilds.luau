return function(npcs,map,walking,drop,L)
    local raids=L and require(script.Parent.IslandRaids)(L)
    local kinds={
        {"wasp_spitter","wasp_lancer","wasp_hornet_guard","wasp_spitter"},
        {"naga_myrmidon","naga_siren","reef_guard","kraken_spawn"},
        {"naga_tidecaller","wasp_hornet_guard","wasp_spitter","naga_myrmidon"},
        {"ant_worker","ant_soldier","ant_spitter","ant_soldier"},
        {"ashen_lycan","harpy_shrieker","magma_slime","magma_golem"},
        {"ant_royal_guard","dragonkin_knight","inferno_elemental","magma_golem"},
    }
    local packs={{"Saltwind",-221,68,3},{"Saltwind",165,52,4},{"Saltwind",45,-180,6},
        {"Jeju",160,278,3},{"Jeju",-265,115,4},{"Jeju",-140,-176,6}}
    local camps={}
    return function(now)
        local awake,visitors={},{}
        for player,w in walking do
            local ch=player.Character
            local route=ch and not w.dungeon and map.destination(ch:GetPivot().Position)
            if route and (route.id=="Jeju" or route.id=="Saltwind") and not (L and L.duel(player)) then awake[route.id]=route visitors[player]=route end
        end
        if raids then raids.update(visitors,now) end
        local budget=2
        for i,spec in packs do
            local id,x,z,rank=table.unpack(spec)
            local city=awake[id]
            local index=(i-1)%3+1
            for j=1,4 do
                local key=i*10+j
                local c=camps[key] or {next=0}
                camps[key]=c
                local m=c.mob
                if m then
                    local root=m.model.PrimaryPart
                    if not city or not root or m.hum.Health<=0 or (root.Position-m.home).Magnitude>145 then
                        if city and m.hum.Health<=0 and raids then raids.down(city,index,m,now) end
                        if city and root and m.hum.Health<=0 and math.random()<.32 then drop(root.Position,m.rank,root.Position.Y-3) end
                        npcs.removeMonster(m)
                        c.mob=nil c.next=now+(if city then 38 else 2)
                    elseif not m.target and now>=c.move then
                        c.move=now+6
                        m.home=c.start+Vector3.new(math.random(-11,11),0,math.random(-11,11))
                    end
                elseif city and now>=c.next and budget>0 then
                    local u,v=x+math.sin(j*1.57)*18,z+math.cos(j*1.57)*18
                    local y=if id=="Jeju" then require(script.Parent.Jeju).height(u,v) else 4
                    c.start=city.center+Vector3.new(u,y+1,v)
                    c.move=now+4
                    c.mob=npcs.spawnMonster(rank,c.start,-81000-i,kinds[i][j],true)
                    if raids then raids.attach(city,index,c.mob) end
                    c.mob.def.aggro=85
                    c.mob.only=function(kind,p)
                        local ch=kind=="player" and walking[p] and not walking[p].dungeon and not (L and L.duel(p)) and p.Character
                        return ch and (ch:GetPivot().Position-city.places.Station).Magnitude>95 and (ch:GetPivot().Position-c.start).Magnitude<122
                    end
                    budget-=1
                end
            end
        end
    end
end