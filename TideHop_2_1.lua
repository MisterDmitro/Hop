-- Tide Hop 3 • список серверов Blox Fruits
-- Открой «Серверы» в игре и выбери режим здесь. Фильтр необязателен.
-- Подсветка показывает штатную кнопку. Нажми её сам для входа.
-- Используются только уже загруженные строки PlayerGui. Без HTTP и телепорта.
-- Обновление списка и смена моря — через саму игру. F8 возвращает окно.

local Players=game:GetService("Players")
local Input=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local LIMIT=10

local prior = pg:FindFirstChild("TideHop")
if prior then prior:Destroy() end
local function create(class,parent,props)
    local obj = Instance.new(class)
    for k,v in pairs(props) do obj[k]=v end
    obj.Parent=parent
    return obj
end
local gui = create("ScreenGui",pg,{
    Name="TideHop", ResetOnSpawn=false, DisplayOrder=425, ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
})
gui.IgnoreGuiInset=true
gui.ScreenInsets=Enum.ScreenInsets.None
gui.ClipToDeviceSafeArea=false

local revision,drag=0,nil
local detach
local connections={}
local function connect(signal,fn)
    table.insert(connections,signal:Connect(fn))
end
gui.Destroying:Connect(function()
    revision,drag=revision+1,nil
    if detach then detach() end
    for _,c in ipairs(connections) do c:Disconnect() end
end)
-- Локальная графика. До первого выбора режима запросов нет.
local rgb,off = Color3.fromRGB,UDim2.fromOffset
local white,muted,accent=rgb(243,245,247),rgb(171,176,183),rgb(151,213,198)
local bg,card,line=rgb(21,23,26),rgb(33,36,40),rgb(52,55,60)
local pressed=rgb(40,56,55)
local W,H,MIN,HEAD=194,270,120,38
local function ease(obj,props)
    Tween:Create(obj,TweenInfo.new(0.14,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),props):Play()
end
local function box(parent,name,x,y,w,h,color,radius,isButton)
    local obj=create(isButton and "TextButton" or "Frame",parent,{
        Name=name,Position=off(x,y),Size=off(w,h),BorderSizePixel=0,
        BackgroundTransparency=color and 0 or 1,BackgroundColor3=color or bg,
    })
    if isButton then obj.Text,obj.AutoButtonColor="",false end
    if radius then create("UICorner",obj,{CornerRadius=UDim.new(0,radius)}) end
    return obj
end
local bold=Enum.Font.BuilderSansBold
local function label(parent,name,x,y,w,h,msg,size,col,font,align)
    return create("TextLabel",parent,{Name=name,Position=off(x,y),Size=off(w,h),
        Text=msg,TextSize=size,Font=font or Enum.Font.BuilderSansMedium,
        TextColor3=col,BackgroundTransparency=1,TextXAlignment=align or Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd})
end
local function draw(parent,x,y,col,paths)
    for _,p in ipairs(paths) do
        for i=1,#p-2,2 do
            local a,b,c,d=p[i],p[i+1],p[i+2],p[i+3]
            local dx,dy=c-a,d-b
            local l=box(parent,"Line",0,0,math.sqrt(dx*dx+dy*dy)+1,2,col,1)
            l.AnchorPoint=Vector2.new(0.5,0.5)
            l.Position,l.Rotation=off(x+(a+c)/2,y+(b+d)/2),math.deg(math.atan2(dy,dx))
        end
    end
end
local mark=box(gui,"JoinMarker",0,0,1,1,nil,10)
mark.Active=false
mark.Interactable=false
mark.Visible=false
create("UIStroke",mark,{Color=accent,Thickness=2.5})
local panel=box(gui,"Window",0,0,W,H,bg,15)
panel.Active,panel.ClipsDescendants=true,true
create("UIStroke",panel,{Color=line,Thickness=1})
local handle=box(panel,"Grip",0,0,W-68,HEAD,nil,nil,true)
local brand=label(handle,"Brand",12,0,94,HEAD,"Tide Hop",16,white,bold)
local minimize=box(panel,"Fold",W-68,2,33,34,nil,nil,true)
draw(minimize,0,0,muted,{{11,17,22,17}})
local expandMark=box(minimize,"Plus",16,11,2,12,muted,1)
expandMark.Visible=false
local close=box(panel,"Close",W-35,2,32,34,nil,nil,true)
draw(close,0,0,muted,{{11,12,21,22},{11,22,21,12}})
local body=box(panel,"Content",0,HEAD,W,H-HEAD)
local filter=box(body,"Filter",8,0,W-16,32,card,9)
local query=create("TextBox",filter,{
    Name="Search",Position=off(9,0),Size=off(W-54,32),BackgroundTransparency=1,
    Text="",PlaceholderText="Регион, имя или #",TextSize=13,TextColor3=white,
    PlaceholderColor3=muted,ClearTextOnFocus=false,Font=Enum.Font.BuilderSansMedium,
    TextXAlignment=Enum.TextXAlignment.Left,MultiLine=false,
})
local clear=box(filter,"Clear",W-46,0,30,32,nil,nil,true)
draw(clear,0,0,muted,{{11,12,19,20},{11,20,19,12}})
clear.Visible=false
local data={{"Мало игроков","0–2"},{"Самый пустой","до 10"},{"Случайный","до 10"}}
local rows={}
for i,title in ipairs(data) do
    local b=box(body,"Mode"..i,8,39+(i-1)*37,W-16,34,card,9,true)
    if i==1 then
        local ring=box(b,"Head",13,8,7,7,nil,4)
        create("UIStroke",ring,{Color=muted,Thickness=1.6})
        draw(b,7,7,muted,{{3,19,3,16,6,13,13,13,16,16,16,19}})
    elseif i==2 then
        for n=0,2 do box(b,"Bar",10,10+n*6,15-n*4,2,muted,1) end
    else
        draw(b,7,7,muted,{{2,5,5,5,15,15,18,15},{15,12,18,15,15,18},
            {2,15,5,15,8,12},{12,8,15,5,18,5},{15,2,18,5,15,8}})
    end
    label(b,"Title",33,0,103,34,title[1],13,white)
    label(b,"Hint",W-67,0,42,34,title[2],11,muted,nil,Enum.TextXAlignment.Right)
    rows[i]=b
end
local heading=label(body,"Selection",11,149,W-22,19,"Открой «Серверы»",13,white,bold)
local note=label(body,"Details",11,168,W-22,17,"Затем выбери режим",12,muted)
local previous=box(body,"Prev",8,191,41,34,card,10,true)
draw(previous,0,0,muted,{{23,12,18,17,23,22}})
local forward=box(body,"Next",W-49,191,41,34,card,10,true)
draw(forward,0,0,muted,{{18,12,23,17,18,22}})
local counter=label(body,"Counter",50,191,W-100,34,"—",12,muted,bold,Enum.TextXAlignment.Center)
local folded,manual=false,false
local selected,selectionMode,active=0,nil,nil
local picks={}
local watches={}
local function unmark()
    for _,c in ipairs(watches) do c:Disconnect() end
    table.clear(watches)
    mark.Visible=false
    active=nil
end
local function message(a,b)
    heading.Text,note.Text=a,b or ""
    heading.TextColor3=active and accent or white
    counter.Text=selected>0 and (selected.." / "..#picks) or "—"
    brand.Text=folded and (active and (active.n.."/"..active.cap.." чел.") or "Tide Hop") or "Tide Hop"
    brand.TextColor3=active and accent or white
end
local function reset()
    revision+=1
    unmark()
    picks,selected,selectionMode={},0,nil
    for _,b in ipairs(rows) do b.BackgroundColor3=card end
end
local function fit(x,y)
    local area=gui.AbsoluteSize
    local w,h=folded and MIN or W,folded and HEAD or H
    return off(math.clamp(x,0,math.max(0,area.X-w)),math.clamp(y,0,math.max(0,area.Y-h)))
end
local function home()
    drag,manual=nil,false
    panel.Position=fit(6,(gui.AbsoluteSize.Y-H)/2)
end
local function fold(value)
    folded=value
    body.Visible,close.Visible=not value,not value
    expandMark.Visible=value
    handle.Size=off(value and MIN-35 or W-68,HEAD)
    minimize.Position=off(value and MIN-35 or W-68,2)
    brand.TextSize=value and 14 or 16
    message(heading.Text,note.Text)
    local p=panel.Position
    panel.Position=fit(p.X.Offset,p.Y.Offset)
    ease(panel,{Size=value and off(MIN,HEAD) or off(W,H)})
end

detach=unmark
minimize.Activated:Connect(function() fold(not folded) end)
close.Activated:Connect(function() gui:Destroy() end)
local touch,mouse=Enum.UserInputType.Touch,Enum.UserInputType.MouseButton1
handle.InputBegan:Connect(function(i)
    if not drag and (i.UserInputType==touch or i.UserInputType==mouse) then
        drag={input=i,start=i.Position,origin=panel.Position}
    end
end)
connect(Input.InputChanged,function(i)
    if not drag then return end
    if drag.input.UserInputType==touch then
        if drag.input~=i then return end
    elseif i.UserInputType~=Enum.UserInputType.MouseMovement then return end
    local d=i.Position-drag.start
    manual=true
    panel.Position=fit(drag.origin.X.Offset+d.X,drag.origin.Y.Offset+d.Y)
end)
connect(Input.InputEnded,function(i)
    if drag and (drag.input==i or (drag.input.UserInputType==mouse and i.UserInputType==mouse)) then drag=nil end
end)
connect(Input.WindowFocusReleased,function() drag=nil end)
connect(Input.InputBegan,function(i,processed)
    if not processed and i.KeyCode==Enum.KeyCode.F8 then
        if folded then fold(false) end
        home()
    end
end)
connect(gui:GetPropertyChangedSignal("AbsoluteSize"),function()
    drag=nil
    panel.Position=fit(panel.Position.X.Offset,panel.Position.Y.Offset)
end)
home()

-- Сопоставление по содержимому, без привязки к внутренним именам меню.
local alphabet={}
for cp=0x410,0x42F do alphabet[utf8.char(cp)]=utf8.char(cp+32) end
alphabet["Ё"]="ё"
local function lower(s)
    return (s:lower():gsub("[\208\209][\128-\191]",alphabet))
end
local function clean(s)
    return ((s or ""):gsub("<[^>]*>",""):gsub("&nbsp;"," "):gsub("\194\160"," ")
        :gsub("\226\128\175"," "):gsub("%s+"," "):match("^%s*(.-)%s*$"))
end
local aliases={
    ["германия"]="germany",["франкфурт"]="frankfurt",["нидерланды"]="netherlands",
    ["голландия"]="netherlands",["польша"]="poland",["франция"]="france",["англия"]="united kingdom",
    ["великобритания"]="united kingdom",["сша"]="united states",["usa"]="united states",
    ["сингапур"]="singapore",["япония"]="japan",["индия"]="india",["австралия"]="australia",
    ["бразилия"]="brazil",["техас"]="texas",["калифорния"]="california",["токио"]="tokyo",
}
local function visible(o,root)
    while o and o~=root do
        if o:IsA("GuiObject") then
            if not o.Visible or (o:IsA("CanvasGroup") and o.GroupTransparency>=1) then return false end
        elseif o:IsA("LayerCollector") and not o.Enabled then return false end
        o=o.Parent
    end
    return o==root
end
local function usable(b,scroller)
    if not b or not b.Active or not visible(b,pg) or not b:IsDescendantOf(scroller) then return false end
    local p=b
    while p and p~=pg do
        if p:IsA("GuiObject") and p.Interactable==false then return false end
        p=p.Parent
    end
    return b.AbsoluteSize.X>0 and b.AbsoluteSize.Y>0
end
local function fields(node)
    if node:IsA("ImageButton") then return "","" end
    local shown,raw=clean(node.ContentText),clean(node.Text)
    if shown=="" then shown=raw end
    return shown,raw
end
local function record(node,scroll)
    local text,raw=fields(node)
    if node:IsA("TextLabel") and (node.TextTransparency>=1 or (text=="" and raw=="")) then return nil end
    local b=node:IsA("GuiButton") and node or nil
    local p=node.Parent
    while p and p~=scroll do
        if p:IsA("ScrollingFrame") then return nil end
        if not b and p:IsA("GuiButton") then b=p end
        p=p.Parent
    end
    local t=lower(text)
    local words=t
    if text~=raw then words=words.." "..lower(raw) end
    local name
    if text:find("#",1,true) or raw:find("#",1,true) then
        name=text:match("([^:]-#%s*%d+)") or raw:match("([^:]-#%s*%d+)")
    end
    if name then name=clean(name) end
    local n,cap=words:match("(%d+)%s*/%s*(%d+)")
    local current=words:find("your server",1,true) or words:find("current server",1,true)
        or words:find("ваш сервер",1,true) or words:find("текущий сервер",1,true)
        or words:find("вы здесь",1,true)
    local join=b and (words:find("%f[%a]join%f[%A]") or words:find("присоедин",1,true)
        or words:find("войти",1,true) or b.Name:lower():match("^join"))
    return {node=node,text=text,raw=raw,tag=name,n=tonumber(n),cap=tonumber(cap),
        button=join and b or nil,own=current,words=words}
end
local function before(a,b)
    a.xy=a.xy or a.node.AbsolutePosition
    b.xy=b.xy or b.node.AbsolutePosition
    local x,y=a.xy,b.xy
    if x.Y==y.Y then return x.X<y.X end
    return x.Y<y.Y
end
local function readRegion(text)
    local t=lower(text)
    local _,start=t:find("region%s*:%s*")
    if not start then _,start=t:find("регион%s*:%s*") end
    if not start then return nil end
    local stop=t:find("players",start+1,true) or t:find("игрок",start+1,true)
        or t:find("%d+%s*/",start+1)
    local region=text:sub(start+1,(stop or (#text+1))-1)
    region=region:gsub("%s*–%s*$",""):gsub("%s*—%s*$",""):gsub("[%s|%-]+$","")
    return region~="" and region or nil
end
local function parse(records,scroll)
    if not records or #records>32 then return nil end
    local name,n,cap,button,current,region,context
    for _,r in ipairs(records) do
        if r.tag then
            if name and name~=r.tag then return nil end
            name=r.tag
        end
        if r.n then
            if n and (n~=r.n or cap~=r.cap) then return nil end
            n,cap=r.n,r.cap
            region=region or readRegion(r.text) or readRegion(r.raw)
        end
        if r.button then
            if button and button~=r.button then return nil end
            button=r.button
        end
        current=current or r.own
        local w=r.words
        context=context or w:find("server name",1,true) or w:find("название сервера",1,true)
            or w:find("регион",1,true) or w:find("region",1,true)
    end
    if not name or not n or n>cap or cap<1 or cap>100 or not context then return nil end
    if not region then
        local ordered=table.clone(records)
        table.sort(ordered,before)
        local chunks={}
        for _,r in ipairs(ordered) do
            if r.text~="" and not r.button then table.insert(chunks,r.text) end
        end
        region=readRegion(table.concat(chunks," "))
    end
    return {name=name,region=region or "",n=n,cap=cap,button=button,own=current,
        scroll=scroll,records=records,key=lower(name).."|"..lower(region or "")}
end
-- Разбиваем крупные меню на короткие части, чтобы не задерживать отрисовку.
local function budget(ticket)
    local last=os.clock()
    return function(i)
        if i%96==0 and os.clock()-last>0.009 then
            task.wait()
            last=os.clock()
        end
        return revision==ticket and gui.Parent==pg
    end
end
local function readList(scroll,checkpoint)
    local entries,anchors,groups={},{},{}
    for i,node in ipairs(scroll:GetDescendants()) do
        if not checkpoint(i) then return {},0 end
        if (node:IsA("TextLabel") or node:IsA("GuiButton")) and visible(node,scroll) then
            local r=record(node,scroll)
            if r then
                table.insert(entries,r)
                if r.tag then table.insert(anchors,r) end
                local p=node
                while p and p~=scroll do
                    local group=groups[p]
                    if not group then
                        group={}
                        groups[p]=group
                    end
                    if #group<=32 then table.insert(group,r) end
                    p=p.Parent
                end
            end
        end
    end
    local list,seen={},{}
    local function add(s)
        if not s or seen[s.key] then return end
        seen[s.key]=true
        table.insert(list,s)
    end
    local loose=false
    for i,r in ipairs(anchors) do
        if not checkpoint(i) then return {},0 end
        local p=r.node
        local best
        while p and p~=scroll do
            local g=groups[p]
            if g and #g>32 then break end
            local s=parse(g,scroll)
            if s then
                best=s
                if s.own or s.button then break end
            end
            p=p.Parent
        end
        if best and (best.own or best.button) then add(best) else loose=true end
    end
    -- Некоторые меню кладут подписи и кнопки в один плоский список.
    if loose and #anchors>0 then
        table.sort(entries,before)
        table.sort(anchors,before)
        local index=1
        for i,r in ipairs(anchors) do
            local top=r.node.AbsolutePosition.Y-1
            local bottom=anchors[i+1] and anchors[i+1].node.AbsolutePosition.Y-1 or math.huge
            local group={}
            while index<=#entries and entries[index].node.AbsolutePosition.Y<bottom do
                local entry=entries[index]
                if entry.node.AbsolutePosition.Y>=top then table.insert(group,entry) end
                index+=1
            end
            add(parse(group,scroll))
        end
    end
    return list,#anchors
end
local function scan(ticket)
    local best,frame={},nil
    local checkpoint=budget(ticket)
    local containers,tags=0,0
    for i,o in ipairs(pg:GetDescendants()) do
        if not checkpoint(i) then return {},nil,0,0 end
        if o:IsA("ScrollingFrame") and visible(o,pg) and o.AbsoluteWindowSize.Y>0 and o.AbsoluteWindowSize.X>0 then
            local list,count=readList(o,checkpoint)
            containers+=1
            tags+=count
            if #list>#best then best,frame=list,o end
        end
    end
    return best,frame,containers,tags
end
local function matches(s,q)
    return q=="" or s.key:find(q,1,true) or (aliases[q] and s.key:find(aliases[q],1,true))
end
local function eligible(s,mode,q)
    return not s.own and s.n<s.cap and s.n<=LIMIT and (mode~=1 or s.n<3)
        and matches(s,q) and usable(s.button,s.scroll)
end
local function unchanged(s)
    if not usable(s.button,s.scroll) then return false end
    for _,r in ipairs(s.records) do
        if not visible(r.node,s.scroll) then return false end
        local text,raw=fields(r.node)
        if r.text~=text or r.raw~=raw then return false end
    end
    return true
end

-- Перемещается только полоса прокрутки открытого списка. Нажатие остаётся игроку.
local function current(ticket)
    return ticket==revision and gui.Parent==pg
end
local function inView(s)
    local f,b=s.scroll,s.button
    local offset=b.AbsolutePosition-f.AbsolutePosition
    local window=f.AbsoluteWindowSize
    return offset.Y>=-1 and offset.Y+b.AbsoluteSize.Y<=window.Y+1
        and offset.X+b.AbsoluteSize.X>0 and offset.X<window.X
end
local function center(s,ticket)
    local f,b=s.scroll,s.button
    local scale=1
    for _=1,3 do
        if not current(ticket) or not unchanged(s) then return false end
        local pos,top=f.CanvasPosition,b.AbsolutePosition.Y
        local delta=top-f.AbsolutePosition.Y+(b.AbsoluteSize.Y-f.AbsoluteWindowSize.Y)/2
        if math.abs(delta)<2 then break end
        local limit=math.max(0,f.AbsoluteCanvasSize.Y-f.AbsoluteWindowSize.Y)
        local y=math.clamp(pos.Y+delta/scale,0,math.max(limit,limit/scale))
        if math.abs(pos.Y-y)<0.5 then break end
        f.CanvasPosition=Vector2.new(pos.X,y)
        task.wait()
        if not current(ticket) or not unchanged(s) then return false end
        local moved=f.CanvasPosition.Y-pos.Y
        if math.abs(moved)<0.5 then break end
        local measured=(top-b.AbsolutePosition.Y)/moved
        if measured>0.1 and measured<10 then scale=measured end
    end
    return current(ticket) and unchanged(s) and inView(s)
end
local function watch(signal,cb)
    table.insert(watches,signal:Connect(cb))
end
local function highlight(s,ticket)
    local b=s.button
    local function refresh()
        if not current(ticket) then return end
        if not unchanged(s) then
            reset()
            message("Список изменился","Выбери режим ещё раз")
            return
        end
        mark.Visible=inView(s)
        if mark.Visible then
            local xy=b.AbsolutePosition-gui.AbsolutePosition
            mark.Position=off(xy.X-3,xy.Y-3)
            mark.Size=off(b.AbsoluteSize.X+6,b.AbsoluteSize.Y+6)
        end
    end
    active=s
    refresh()
    if not current(ticket) then return end
    local p=b
    while p and p~=pg do
        watch(p.AncestryChanged,refresh)
        if p:IsA("GuiObject") then
            watch(p:GetPropertyChangedSignal("Visible"),refresh)
            watch(p:GetPropertyChangedSignal("Interactable"),refresh)
            if p:IsA("CanvasGroup") then watch(p:GetPropertyChangedSignal("GroupTransparency"),refresh) end
        elseif p:IsA("LayerCollector") then
            watch(p:GetPropertyChangedSignal("Enabled"),refresh)
        end
        p=p.Parent
    end
    for _,r in ipairs(s.records) do
        local node=r.node
        if not node:IsA("ImageButton") then
            watch(node:GetPropertyChangedSignal("Text"),refresh)
            watch(node:GetPropertyChangedSignal("ContentText"),refresh)
        end
        if node~=b then
            watch(node.AncestryChanged,refresh)
            watch(node:GetPropertyChangedSignal("Visible"),refresh)
        end
    end
    watch(b:GetPropertyChangedSignal("Active"),refresh)
    watch(b:GetPropertyChangedSignal("AbsolutePosition"),refresh)
    watch(b:GetPropertyChangedSignal("AbsoluteSize"),refresh)
    watch(s.scroll:GetPropertyChangedSignal("CanvasPosition"),refresh)
    watch(s.scroll:GetPropertyChangedSignal("AbsoluteWindowSize"),refresh)
    watch(b.Activated,function()
        if not current(ticket) then return end
        reset()
        message("Кнопка нажата","Вход выполняет игра")
    end)
    local country=s.region:match("^[^,]+") or ""
    message(s.name,("%d/%d"):format(s.n,s.cap)..(country~="" and (" · "..country) or " · Вход в игре"))
end
local function dock(s)
    if folded or manual then return end
    local x=s.scroll.AbsolutePosition.X-gui.AbsolutePosition.X
    local y=(gui.AbsoluteSize.Y-H)/2
    if x>=W+9 then
        panel.Position=fit(math.min(12,x-W-9),y)
    elseif gui.AbsoluteSize.X-(x+s.scroll.AbsoluteWindowSize.X)>W+12 then
        panel.Position=fit(gui.AbsoluteSize.X-W-6,y)
    else
        panel.Position=fit(3,y)
        if s.button.AbsolutePosition.X-gui.AbsolutePosition.X<W+10 then fold(true) end
    end
end
local function focus(ticket,index)
    local s=picks[index]
    if not s or not current(ticket) then return end
    if not unchanged(s) then
        reset()
        message("Список изменился","Повтори поиск")
        return
    end
    selected=index
    dock(s)
    local reached=center(s,ticket)
    if not current(ticket) then return end
    if reached then
        highlight(s,ticket)
    elseif unchanged(s) then
        message(s.name,"Найди по имени в игре")
    else
        reset()
        message("Строка обновилась","Повтори поиск")
    end
end
local function sortResults(list,mode)
    if mode==3 then
        for i=#list,2,-1 do
            local j=math.random(i)
            list[i],list[j]=list[j],list[i]
        end
    else
        table.sort(list,function(a,b)
            if a.n~=b.n then return a.n<b.n end
            return a.key<b.key
        end)
    end
end
local function search(ticket,mode)
    local q=lower(clean(query.Text))
    local list,scroll,containers,tags=scan(ticket)
    if not current(ticket) then return end
    if not scroll then
        if tags>0 then
            message("Не распознаны строки",("Списков %d · имён %d"):format(containers,tags))
        else
            message("Открой «Серверы»","Обнови список в игре")
        end
        return
    end
    local options={}
    local any,closest,buttons=false,nil,0
    local checkpoint=budget(ticket)
    for i,s in ipairs(list) do
        if not checkpoint(i) then return end
        if s.button then buttons+=1 end
        if not s.own and matches(s,q) then
            any=true
            if eligible(s,2,q) then
                closest=math.min(closest or LIMIT,s.n)
                if mode~=1 or s.n<3 then table.insert(options,s) end
            end
        end
    end
    if #options==0 then
        if closest and mode==1 then
            message("Нет с 0–2 игроками","Меньше всего — "..closest.." чел.")
        elseif buttons==0 and #list>1 then
            message("Не вижу кнопку входа","Распознано строк "..#list)
        elseif not any and q~="" then
            message("Нет совпадений","Смени или очисти фильтр")
        else
            message("Нет доступных до 10","Нажми «Обновить» в игре")
        end
        return
    end
    sortResults(options,mode)
    message("Сверяю строки…","В списке "..#list)
    task.wait(0.18)
    if not current(ticket) then return end
    if not visible(scroll,pg) then
        message("Список закрыт","Открой «Серверы»")
        return
    end
    local checked={}
    for i,s in ipairs(options) do
        if not checkpoint(i) then return end
        if unchanged(s) then table.insert(checked,s) end
    end
    picks=checked
    if #picks==0 then
        message("Список изменился","Повтори поиск")
        return
    end
    selectionMode=mode
    focus(ticket,1)
end
local function runAction(ticket,fn,...)
    local args={...}
    task.spawn(function()
        local ok=pcall(fn,ticket,table.unpack(args))
        if not ok and current(ticket) then
            reset()
            message("Не вижу строки","Обнови список в игре")
        end
    end)
end
local function choose(mode)
    reset()
    local ticket=revision
    rows[mode].BackgroundColor3=pressed
    message("Ищу в списке…","")
    runAction(ticket,search,mode)
end
local function step(direction)
    if not selectionMode or #picks==0 then
        message("Выбери режим","Стрелки листают варианты")
        return
    end
    revision+=1
    unmark()
    local index=(selected-1+direction)%#picks+1
    runAction(revision,focus,index)
end
for mode,b in ipairs(rows) do
    b.Activated:Connect(function() choose(mode) end)
end
previous.Activated:Connect(function() step(-1) end)
forward.Activated:Connect(function() step(1) end)
query:GetPropertyChangedSignal("Text"):Connect(function()
    reset()
    clear.Visible=#query.Text>0
    message("Выбери режим",clear.Visible and "Фильтр включён" or "Все регионы")
end)
clear.Activated:Connect(function() query.Text="" end)
query.FocusLost:Connect(function(enterPressed)
    if enterPressed and gui.Parent==pg then choose(2) end
end)

