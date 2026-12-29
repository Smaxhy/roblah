-- One guard per boss. Only weapon hits that actually took health contribute.
local Guard={}
function Guard.hit(inst,m,player,points,now)
    local b=inst and inst.boss
    if not b or b.m~=m or inst.done or inst.game or inst.players[player]~="in" then return false end
    if m.hum.Health<=0 or m.gameShield or (m.shieldHp or 0)>0 or (m.inertUntil or 0)>now then return false end
    if points<=0 or (b.recover or 0)>now then return false end
    b.lastGuard=b.lastGuard or {}
    if (b.lastGuard[player] or -1)+.32>now then return false end
    b.lastGuard[player]=now
    if not b.guardMax then
        local n=0
        for _,state in inst.players do if state=="in" then n+=1 end end
        b.guardMax=(if b.mid then 6 else 8)+math.min(7,n-1)*2
    end
    b.guardPoints=(b.guardPoints or 0)+points
    if b.guardPoints<b.guardMax then return false end
    b.guardPoints=0
    b.open=now+3.2
    b.recover=now+7
    m.busyUntil=math.max(m.busyUntil or 0,now+1.35)
    b.nextPattern=math.max(b.nextPattern or 0,now+2)
    m.breakUntil=b.open
    return true
end
function Guard.read(b,now)
    if now<(b.open or 0) then return 100,"open" end
    if now<(b.recover or 0) then return 0,"rest" end
    return math.floor(100*(b.guardPoints or 0)/(b.guardMax or 8)),"ready"
end
return Guard
