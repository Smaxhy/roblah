-- Snapshot once at spawn. Party size is handled separately by raidScale.
return function(sessions,lifeOf,rankOf,weaponMult,combatOf)
    return function(m,players,rank)
        if m.pressure then return end
        local values={}
        for _,p in players do
            local s=sessions[p]
            local life=lifeOf(s)
            if not life then continue end
            local stats=life.stats or {}
            local core=math.max(stats.strength or 0,stats.intelligence or 0,stats.agility or 0,stats.willpower or 0,stats.vitality or 0)
            local combat=combatOf(life)
            local output=weaponMult(life)*combat.attack*(1+core/250)/math.max(.7,combat.haste)
            local ratio=output/(1+.27*rank)
            table.insert(values,math.clamp(.48*(ratio-1)+.14*(rankOf(s)-rank),0,1.35))
        end
        if #values==0 then return end
        table.sort(values)
        local bonus=(values[math.ceil(#values/2)]+values[math.floor(#values/2)+1])/2
        m.pressure=bonus
        -- B/A/S ranks can answer a prolonged attack with a marked counter.
        if rank>=4 then
            m.veteran=rank
            m.def=table.clone(m.def)
            m.def.cd=(m.def.cd or 1.5)*(1-.055*(rank-2))
            m.def.dmg*=1+.055*(rank-2)
        end
        if bonus<=0 then return end
        m.hum.MaxHealth*=1+bonus
        m.hum.Health=m.hum.MaxHealth
        m.def=table.clone(m.def)
        m.def.dmg*=1+.14*bonus
    end
end
