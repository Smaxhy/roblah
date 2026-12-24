-- Two city stories. A destination uses the same direction arrow as the map.
local Audio=require(script.Parent.WorldSfx)
local M={}
local Theme=require(script.Parent.UI.Theme)
local Kit=require(script.Parent.UI.Kit)
local C=Theme.colors
local active
function M.close()
    if active then local w=active active=nil w.close() end
end
function M.open(gui,call,toast,route,start)
    if active then M.close() if not start then return end end
    if active then M.close() end
    local w
    w=Kit.window({parent=gui,name="CityStories",title="City stories",size=Vector2.new(440,470),zIndex=93,onClose=function() if active==w then active=nil end end})
    active=w
    local list=w.body
    local head=w.title
    local who=Kit.new("TextLabel",{Name="Who",BackgroundTransparency=1,Size=UDim2.new(1,0,0,18),Text="",FontFace=Theme.fonts.display,TextSize=14,TextColor3=C.accent,TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=1,ZIndex=list.ZIndex+1,Parent=list})
    local words=Kit.note(list,"",2,C.text)
    words.Name="Words" words.TextSize=14 words.LineHeight=1.15
    local hint=Kit.note(list,"",3)
    hint.Name="Hint"
    local buttons={}
    local version=0
    local function reset()
        version+=1
        for _,b in buttons do b:Destroy() end
        table.clear(buttons)
        hint.Text=""
    end
    local function option(i,text,cb)
        local b=Kit.button({name="Option"..i,text=text,plain=true,textSize=14,size=UDim2.new(1,0,0,48),order=10+i,zIndex=list.ZIndex+1,parent=list,onClick=cb})
        buttons[i]=b
        return b
    end
    local menu,show
    local function ask(data)
        local r=call("hwStories",data)
        if active~=w then return nil end
        if not r or not r.ok then
            if r and r.error then hint.Text=r.error elseif data.answer then hint.Text="No answer. Try again." else words.Text="The stories didn't load." end
            -- (an answer that went wrong keeps its choices; a page that never came can be asked for again)
            if not data.answer then option(1,"Try again",function() if data.id then show(data.id) else menu() end end).Name="TryAgain" end
            return nil
        end
        return r
    end
    function menu()
        reset()
        local r=ask({})
        if not r then return end
        head.Text="City stories"
        who.Text="After hours in Seoul"
        words.Text="Pick a story. Follow the arrow to meet someone, then open Stories again. You can leave and come back without ageing up."
        for i,row in r.list do
            option(i,row.name..(if row.ending then ": read the ending" else ": "..row.place..", part "..row.n.." of "..row.total),function()show(i)end)
        end
    end
    function show(id)
        reset()
        local r=ask({id=id})
        if not r then return end
        head.Text=r.name
        if r.ending then
            who.Text="Your ending" words.Text=r.ending
            option(1,"Other stories",menu)
            return
        end
        who.Text=r.who..", part "..r.n.." of 6"
        words.Text=r.text
        if not r.here then
            hint.Text="In Seoul, follow the arrow and open Stories again."
            option(1,"Show route to "..r.place,function()
                route(r.place,r.point,id)
                M.close()
            end)
            option(2,"Other stories",menu)
            return
        end
        route(nil)
        local answer=""
        local locked=false
        local rev=version
        local function tone(k)
            Audio.play(if r.notes then "bell.chime" else "bell.hit",nil,{volume=.65,pitch=({.76,.96,1.21})[k]})
            local b=buttons[k]
            b.BackgroundColor3=C.accent
            task.delay(.28,function()if b.Parent then b.BackgroundColor3=C.panelHi end end)
        end
        local function demo()
            if not r.notes then return end
            locked=true
            hint.Text="Watch and listen."
            for j=1,#r.notes do
                task.wait(.54)
                if active~=w or version~=rev then return end
                tone(tonumber(r.notes:sub(j,j)))
            end
            task.wait(.35)
            if active~=w or version~=rev then return end
            hint.Text=if r.n==4 then "Your turn. Play it backwards." else "Your turn. Repeat the melody."
            locked=false
        end
        for k,label in r.choices do
            option(k,label,function()
                if locked then return end
                if r.length then
                    tone(k)
                    answer..=tostring(k)
                    hint.Text="Played "..#answer.." of "..r.length
                    if #answer<r.length then return end
                end
                locked=true
                local result=ask({id=id,n=r.n,answer=if r.length then answer else k})
                if not result then
                    answer="" locked=false
                    if r.notes then locked=true task.wait(1) if active==w and rev==version then demo() end end
                    return
                end
                reset()
                Audio.play("holy.chime",nil,{volume=.55})
                words.Text=result.note
                who.Text=if result.done then "Your ending" else r.who
                if result.done then option(1,"Other stories",menu)
                else option(1,"Continue",function()show(id)end) option(2,"Other stories",menu) end
            end)
        end
        demo()
    end
    if start then show(start) else menu() end
end
return M
