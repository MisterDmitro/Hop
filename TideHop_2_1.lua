-- Tide Hop 2.1 • клиентский Luau, один файл
-- Автовход / Обзор — нажми для смены режима до поиска. При отказе в доступе остаётся Обзор.
-- В обзоре сравниваются сразу три режима. Справа указаны игроки/места и пинг.
-- Данные обзора действуют 10 с. Перед автовходом каталог всегда проверяется заново.
-- Нажми режим для поиска. Перенос за шапку, сворачивание по минусу, F8 для возврата.
-- Нужны HTTP GET публичного каталога Roblox и разрешённые переходы между серверами.
-- Обычный LocalScript сам по себе не имеет доступа к games.roblox.com.
-- Проверяется страница до 100 серверов. Пинг каталога не равен личной задержке.
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Teleport = game:GetService("TeleportService")
local Input = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local PLACE, HERE = game.PlaceId, game.JobId
local LIMIT, DELAY, MAX_TRIES = 10, 1.5, 3
local PREVIEW_TTL, RECENT_TTL = 10, 45
local seas = {[2753915549]=1,[4442272183]=2,[7449423635]=3}
local sea = seas[PLACE]
local placeName = sea and (sea.."-е море") or "Серверы"
local endpoint = "https://games.roblox.com/v1/games/"..tostring(PLACE)
    .."/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"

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

local job,drag
local connections={}
local function connect(signal,fn)
    table.insert(connections,signal:Connect(fn))
end
gui.Destroying:Connect(function()
    job,drag=nil,nil
    for _,c in ipairs(connections) do c:Disconnect() end
end)
local function valid(j) return j==job and gui.Parent==pg end

-- Локальная графика. До первого выбора режима запросов нет.
local rgb,off = Color3.fromRGB,UDim2.fromOffset
local white,muted,accent=rgb(243,245,247),rgb(171,176,183),rgb(151,213,198)
local bg,card,line=rgb(21,23,26),rgb(33,36,40),rgb(52,55,60)
local hover,pressed=rgb(42,45,50),rgb(49,54,59)
local W,H,MIN,HEAD=248,224,132,44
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
local panel=box(gui,"Window",0,0,W,H,bg,16)
panel.Active,panel.ClipsDescendants=true,true
create("UIStroke",panel,{Color=line,Thickness=1})
local handle=box(panel,"Grip",0,0,166,HEAD,nil,nil,true)
local brand=label(handle,"Brand",14,0,78,HEAD,"Tide Hop",17,white,bold)
local subtitle=label(handle,"Place",102,1,64,HEAD,placeName,12,muted)
local minimize=box(panel,"Fold",168,2,38,40,nil,nil,true)
draw(minimize,0,0,muted,{{13,20,25,20}})
local expandMark=box(minimize,"Plus",18,14,2,13,muted,1)
expandMark.Visible=false
local close=box(panel,"Close",206,2,38,40,nil,nil,true)
draw(close,0,0,muted,{{14,15,24,25},{14,25,24,15}})
local body=box(panel,"Content",0,HEAD,W,H-HEAD)
local items={{"Случайный","до 10 чел."},{"Мало игроков","0–2 чел."},{"Низкий пинг","до 10 чел."}}
local rows,hints={},{}
for i,entry in ipairs(items) do
    local b=box(body,"Mode"..i,8,(i-1)*42,W-16,40,card,9,true)
    if i==1 then
        draw(b,11,10,muted,{{2,5,5,5,15,15,18,15},{15,12,18,15,15,18},
            {2,15,5,15,8,12},{12,8,15,5,18,5},{15,2,18,5,15,8}})
    elseif i==2 then
        local circle=box(b,"Head",17,10,8,8,nil,4)
        create("UIStroke",circle,{Color=muted,Thickness=1.6})
        draw(b,11,10,muted,{{3,19,3,16,6,13,14,13,17,16,17,19}})
    else
        for n=0,3 do box(b,"Signal",13+n*5,28-n*4,2,2+n*4,muted,1) end
    end
    label(b,"Title",41,0,115,40,entry[1],15,white)
    hints[i]=label(b,"Hint",156,0,63,40,entry[2],12,muted,nil,Enum.TextXAlignment.Right)
    hints[i].TextWrapped=true
    rows[i]=b
end
local status=label(body,"Status",13,129,137,45,"Две проверки\nперед входом",12,muted)
status.TextWrapped=true
local function action(name,caption)
    local b=box(body,name,155,131,85,40,card,9,true)
    local t=label(b,"Caption",0,0,85,40,caption,13,white,bold,Enum.TextXAlignment.Center)
    b.Visible=false
    return b,t
end
local cancel=action("Cancel","Отмена")
local auto,caption=action("Auto","Автовход")
local guide=action("Guide","Как войти")
local indicator=box(auto,"Indicator",28,31,29,2,accent,1)
local autoJoin=true
local denied,folded=nil,false
local snapshot
local function resetHints()
    for i,h in ipairs(hints) do
        h.Text,h.TextColor3=items[i][2],muted
        if not job or job.mode~=i then rows[i].BackgroundColor3=card end
    end
end
local function updateMini()
    if not folded then return end
    local text=autoJoin and "Автовход" or "Обзор"
    if job then
        text=job.attempt and "Вход…" or "Поиск…"
    elseif denied then
        text="Только обзор"
    end
    subtitle.Text=text
    brand.TextColor3=job and accent or white
end

-- Обзор показывает только результат поиска, без вызова TeleportService.
local function report(msg,color,canCancel)
    status.Text,status.TextColor3=msg,color or muted
    cancel.Visible=canCancel==true
    auto.Visible=not job and not denied
    guide.Visible=not job and denied~=nil
    indicator.Visible=autoJoin
    caption.Text=autoJoin and "Автовход" or "Обзор"
    updateMini()
end
auto.Activated:Connect(function()
    if job or denied then return end
    autoJoin=not autoJoin
    resetHints()
    report(autoJoin and "Две проверки\nперед входом" or "Только поиск\nбез перехода")
end)
local help=box(body,"Help",0,0,W,H-HEAD)
help.Visible=false
help.Active=true
label(help,"Title",14,0,220,25,"Ручной вход",16,white,bold)
local instructions=sea and "На странице Blox Fruits в Roblox открой «Серверы» и выбери доступный сервер. Сменить море можно в самой игре."
    or "Открой страницу игры в Roblox. В разделе «Серверы» выбери доступный публичный сервер."
local steps=label(help,"Steps",14,25,220,99,instructions,14,muted)
steps.TextWrapped=true
local back=box(help,"Back",10,130,W-20,40,card,9,true)
label(back,"Caption",0,0,W-20,40,"К поиску",14,white,bold,Enum.TextXAlignment.Center)
local function showHelp(value)
    help.Visible=value
    for _,b in ipairs(rows) do b.Visible=not value end
    status.Visible=not value
    guide.Visible=not value and denied~=nil
end
guide.Activated:Connect(function() if denied and not job then showHelp(true) end end)
back.Activated:Connect(function() showHelp(false) end)
report(status.Text)
local function fit(x,y)
    local area=gui.AbsoluteSize
    local w,h=folded and MIN or W,folded and HEAD or H
    return off(math.clamp(x,0,math.max(0,area.X-w)),math.clamp(y,0,math.max(0,area.Y-h)))
end
local function home()
    drag=nil
    panel.Position=fit((gui.AbsoluteSize.X-W)/2,(gui.AbsoluteSize.Y-H)/2)
end
local function fold(value)
    folded=value
    body.Visible,close.Visible=not value,not value
    brand.Position=off(14,value and 3 or 0)
    brand.Size=off(78,value and 21 or HEAD)
    brand.TextSize=value and 15 or 17
    subtitle.Position=value and off(14,22) or off(102,1)
    subtitle.Size=value and off(80,17) or off(64,HEAD)
    subtitle.TextSize=value and 11 or 12
    subtitle.Text=placeName
    expandMark.Visible=value
    brand.TextColor3=white
    updateMini()
    handle.Size=off(value and 90 or 166,HEAD)
    minimize.Position=off(value and 90 or 168,2)
    local p=panel.Position
    panel.Position=fit(p.X.Offset,p.Y.Offset)
    ease(panel,{Size=value and off(MIN,HEAD) or off(W,H)})
end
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

-- Читаем только открытый список текущего места. Никаких внешних скриптов.
local send = request or http_request or (type(http)=="table" and http.request)
local remaining,resetAt=nil,0
local reading
local function readList()
    local args={Url=endpoint,Method="GET",Headers={Accept="application/json",["Cache-Control"]="no-cache"}}
    if type(send)=="function" then return send(args) end
    local ok,get=pcall(function() return game.HttpGet end)
    if ok and type(get)=="function" then return get(game,endpoint,true) end
    return Http:RequestAsync(args)
end
local function finish(j,msg,color)
    if not j or not valid(j) then return end
    job=nil
    ease(rows[j.mode],{BackgroundColor3=card})
    report(msg,color or muted,false)
end
local function pause(j,seconds)
    local untilTime=os.clock()+seconds
    while valid(j) and os.clock()<untilTime do
        task.wait(math.clamp(untilTime-os.clock(),0.02,0.12))
    end
    return valid(j)
end
local function quota(res,code)
    local headers={}
    local raw=res.Headers or res.headers
    for k,v in pairs(type(raw)=="table" and raw or {}) do
        local number=tostring(v):match("^%s*(%d+)")
        if number then headers[string.lower(tostring(k))]=tonumber(number) end
    end
    local left=headers["x-ratelimit-remaining"]
    if code==429 then left=0 end
    if left then
        remaining=left
        resetAt=os.clock()+math.max(1,headers["retry-after"] or headers["x-ratelimit-reset"] or 60)+1
    end
end
local function waitSlot(j,need)
    if remaining and remaining<need and os.clock()<resetAt then
        if resetAt-os.clock()>65 then
            return false,"Лимит Roblox · повтори позже"
        end
        while valid(j) and os.clock()<resetAt do
            report("Лимит Roblox · "..math.ceil(resetAt-os.clock()).." с",muted,true)
            if not pause(j,math.min(1,resetAt-os.clock())) then return false end
        end
    end
    if os.clock()>=resetAt then remaining=nil end
    return valid(j)
end
local function fetch(j)
    if j.reads==2 and j.latest and remaining==0 and resetAt-j.latest.at>=15 then
        return nil,"Список изменился · повтори позже"
    end
    -- Отмена не прерывает системный GET. Учитываем его лимит до нового запроса.
    while reading and os.clock()-reading.at<12 do
        report("Жду ответ Roblox…",muted,true)
        if not pause(j,0.12) then return nil end
    end
    local ready,reason=waitSlot(j,j.reads==0 and 2 or 1)
    if not ready then return nil,reason end
    j.reads+=1
    report(({"Ищу серверы…","Повторная проверка…","Сверяю ещё раз…"})[j.reads],accent,true)
    local done,ok,res=false,false,nil
    local start=os.clock()
    local ticket={at=start}
    reading=ticket
    task.spawn(function()
        ok,res=pcall(readList)
        if reading==ticket then
            reading=nil
            if ok and type(res)=="table" then
                quota(res,tonumber(res.StatusCode or res.status_code or res.Status))
            end
        end
        done=true
    end)
    while valid(j) and not done and os.clock()-start<12 do task.wait(0.08) end
    if not valid(j) then return nil end
    if not done or os.clock()-start>=12 then return nil,"Roblox долго не отвечает" end
    if not ok then return nil,"Нет доступа к списку Roblox" end
    if type(res)=="string" then res={Body=res,StatusCode=200} end
    if type(res)~="table" then return nil,"Не удалось получить список" end
    local code=tonumber(res.StatusCode or res.status_code or res.Status)
    if code==429 then return nil,"Лимит Roblox · ещё "..math.ceil(resetAt-os.clock()).." с" end
    if code and code~=200 then return nil,"Список временно недоступен" end
    local parsed,data=pcall(function() return Http:JSONDecode(res.Body or res.body) end)
    if not parsed or type(data)~="table" or type(data.data)~="table" then
        return nil,"Roblox прислал неверный список"
    end
    local list,seen={},{}
    for _,s in ipairs(data.data) do
        if type(s)=="table" and type(s.id)=="string" and #s.id<=80 and s.id:match("^[%w_%-]+$") and s.id~=HERE then
            local n,cap,ms=s.playing,s.maxPlayers,s.ping
            if seen[s.id] then
                list[s.id]=nil
            elseif (s.placeId==nil or tonumber(s.placeId)==PLACE)
                and s.canJoin~=false and s.isPrivate~=true and s.isReserved~=true
                and type(n)=="number" and n%1==0 and n>=0 and n<=LIMIT
                and type(cap)=="number" and cap%1==0 and cap>n then
                if type(ms)~="number" or not (ms>0 and ms<math.huge) then ms=nil end
                list[s.id]={id=s.id,count=n,cap=cap,ping=ms}
            end
            seen[s.id]=true
        end
    end
    return {servers=list,at=os.clock()}
end

-- Сведения о своих переходах нужны для поздних ответов Roblox.
local recent={}
local function cleanupRecent()
    local now=os.clock()
    for id,a in pairs(recent) do
        if now-a.at>=RECENT_TTL then recent[id]=nil end
    end
end
local function eligible(s,mode)
    return (mode~=2 or s.count<3) and (mode~=3 or s.ping~=nil)
        and not (recent[s.id] and recent[s.id].unavailable)
end
-- В двух ответах должны совпадать ID, вместимость и онлайн.
-- Значение пинга берём из последнего ответа.
local function selectServer(j,mode)
    mode=mode or j.mode
    local best,total=nil,0
    for id,s in pairs(j.latest.servers) do
        local old=j.previous.servers[id]
        if old and old.count==s.count and old.cap==s.cap and not j.failed[id]
            and eligible(s,mode) then
            total+=1
            if mode==1 then
                if math.random(total)==1 then best=s end
            elseif mode==2 then
                if not best or s.count<best.count or (s.count==best.count
                    and (s.ping or math.huge)<(best.ping or math.huge)) then best=s end
            elseif not best or s.ping<best.ping or (s.ping==best.ping and s.count<best.count) then
                best=s
            end
        end
    end
    return best,total
end

local result=Enum.TeleportResult
local states=Enum.TeleportState

-- В каталоге нет прав конкретного игрока. При отказе прекращаем все
-- автоматические попытки на время работы этой панели, оставляем только обзор.
local function deniedReason(why,detail)
    local text=string.lower(tostring(detail or ""))
    -- Не перепутать "script:773: ..." или идентификатор запроса с кодом Roblox.
    if text:match("^%s*773%s*$") or text:find("%f[%a]code%s*[:=]?%s*773%f[%W]")
        or text:find("Код ошибки%s*[:=]?%s*773%f[%W]") or text:find("код ошибки%s*[:=]?%s*773%f[%W]")
        or text:find("%(773%)") then
        return "773 · Вход ограничен"
    end
    if why==result.Unauthorized or text:find("%f[%a]restricted%f[%A]")
        or text:find("%f[%a]unauthorized%f[%A]") or text:find("not authorized",1,true)
        or text:find("permission denied",1,true) or text:find("access denied",1,true)
        or text:find("оступ ограничен",1,true) or text:find("месту ограничен",1,true)
        or text:find("Нет доступа",1,true) or text:find("нет доступа",1,true) then
        return "Roblox не разрешил вход"
    end
    return nil
end
local function restrict(reason)
    if denied or gui.Parent~=pg then return end
    denied,autoJoin,snapshot=reason,false,nil
    resetHints()
    if job then
        finish(job,reason.."\nТолько обзор",white)
    else
        report(reason.."\nТолько обзор",white)
    end
end
local function classify(a,why,detail)
    local reason=deniedReason(why,detail)
    if reason then
        restrict(reason)
    elseif why==result.Flooded or why==result.IsTeleporting then
        finish(job,why==result.Flooded and "Слишком часто · повтори позже" or "Переход уже выполняется")
    elseif why==result.GameFull or why==result.GameEnded or why==result.GameNotFound then
        a.failure=why
        a.unavailable=true
    else
        -- Сигнал Failed без причины не означает, что сервер заполнен.
        a.failedAt=a.failedAt or os.clock()
    end
end
connect(Teleport.TeleportInitFailed,function(who,why,detail,where,options)
    if who~=player or gui.Parent~=pg then return end
    if where~=PLACE and where~=0 and where~=nil then return end
    local id
    if options then
        local ok,value=pcall(function() return options.ServerInstanceId end)
        if not ok then return end
        id=value
    end
    local a=job and (job.attempt or job.lastAttempt)
    if id and id~="" then
        cleanupRecent()
        local own=recent[id]
        if not own then return end
        if own~=a then
            -- После отмены или смены сервера принимаем только подтверждённый
            -- отказ в доступе, привязанный к нашему предыдущему запросу.
            local reason=deniedReason(why,detail)
            if reason then restrict(reason) end
            return
        end
    elseif where~=PLACE then
        return
    end
    if a then classify(a,why,detail) end
end)
connect(player.OnTeleport,function(state,where)
    local a=job and job.attempt
    if not a or where~=PLACE then return end
    if state==states.Failed then
        a.failedAt=a.failedAt or os.clock()
    elseif state==states.InProgress then
        report("Переход на сервер…",accent,false)
    end
end)
local function info(s)
    local text=("%d/%d"):format(s.count,s.cap)
    if s.ping then text..=(" · %d мс"):format(math.round(s.ping)) end
    return text
end
local function join(j,s)
    if not valid(j) or j.preview or denied or not autoJoin then return false end
    if game.PlaceId~=PLACE or game.JobId~=HERE or s.id==HERE then
        finish(j,"Игра сменилась.\nОбнови панель")
        return false
    end
    local a={id=s.id,at=os.clock()}
    recent[s.id]=a
    j.attempt,j.lastAttempt=a,nil
    report("Вход · "..info(s),accent,false)
    local start=os.clock()
    local sent,detail=pcall(function()
        Teleport:TeleportToPlaceInstance(PLACE,s.id,player)
    end)
    if valid(j) and not sent then classify(a,nil,detail) end
    while valid(j) and not a.failure and os.clock()-start<20 do
        -- Уточняющее событие может прийти позже общего отказа.
        if a.failedAt and os.clock()-a.failedAt>=2 then break end
        task.wait(0.1)
    end
    j.attempt=nil
    if not valid(j) then return false end
    if a.unavailable then
        j.failed[s.id]=true
        j.lastAttempt=a
        return true
    else
        -- При неясном результате не дублируем запрос.
        autoJoin=false
        finish(j,a.failedAt and "Переход недоступен\nВключён обзор" or "Нет подтверждения\nВключён обзор")
    end
    return false
end

-- Снимок обзора общий для трёх режимов. Для автовхода он годится
-- только как первая проверка, вторая всегда делается через сеть.
local function showComparison(j,chosen,count)
    local saved={previous=j.previous,latest=j.latest}
    snapshot=saved
    local description=chosen and info(chosen) or (j.mode==2 and "Нет с 0–2 игроками" or "Нет пинга")
    finish(j,("Обзор · найдено %d\n%s"):format(count,description),white)
    for i,h in ipairs(hints) do
        local candidate
        if i==j.mode then candidate=chosen else candidate=selectServer(j,i) end
        if candidate then
            local ms=candidate.ping and (math.round(candidate.ping).." мс") or "— мс"
            h.Text=("%d/%d\n%s"):format(candidate.count,candidate.cap,ms)
        else
            h.Text="Нет"
        end
        h.TextColor3=i==j.mode and accent or muted
    end
    task.delay(math.max(0,PREVIEW_TTL-(os.clock()-saved.latest.at)),function()
        if snapshot~=saved or gui.Parent~=pg or os.clock()-saved.latest.at<PREVIEW_TTL then return end
        snapshot=nil
        if not job and not autoJoin then
            resetHints()
            status.Text,status.TextColor3="Данные устарели\nПовтори поиск",muted
        end
    end)
end
local function hasPopulation(page,mode)
    for _,s in pairs(page.servers) do
        if mode~=2 or s.count<3 then return true end
    end
    return false
end
local function search(j)
    local tries=0
    if snapshot and os.clock()-snapshot.latest.at<PREVIEW_TTL then
        if j.preview then
            j.previous,j.latest=snapshot.previous,snapshot.latest
            j.fromPreview=true
        elseif os.clock()-snapshot.latest.at<6 and (not remaining or remaining>0 or os.clock()>=resetAt) then
            j.latest=snapshot.latest
            j.reads=1
        end
    end
    if not j.preview then snapshot=nil end
    while valid(j) do
        local chosen,count
        if j.previous and (j.fromPreview or os.clock()-j.latest.at<6) and j.latest.at-j.previous.at<15 then
            cleanupRecent()
            chosen,count=selectServer(j)
            if j.preview and not chosen and j.mode~=1 and selectServer(j,1) then
                showComparison(j,nil,0)
                return
            end
        end
        if chosen then
            if j.preview or denied then
                showComparison(j,chosen,count)
                return
            end
            tries+=1
            if not join(j,chosen) then return end
            if tries>=MAX_TRIES then return finish(j,"Не удалось войти · повтори позже") end
            report("Пробую другой сервер…",accent,true)
            if not pause(j,1.3) then return end
        else
            if j.fromPreview or j.reads>=3 or (j.reads==2 and not hasPopulation(j.latest,j.mode)) then
                local hintsForMode={"Нет свободных до 10 игроков","Нет серверов с 0–2 игроками","Нет подходящих данных о пинге"}
                if tries>0 then return finish(j,"Нет других проверенных серверов") end
                if hasPopulation(j.latest,j.mode) and j.mode~=3 then
                    return finish(j,"Онлайн меняется · повтори поиск")
                end
                return finish(j,hintsForMode[j.mode])
            end
            if j.latest then
                report("Проверяю ещё раз…",accent,true)
                if not pause(j,math.max(0,DELAY-(os.clock()-j.latest.at))) then return end
            end
            local page,reason=fetch(j)
            if not page then return finish(j,reason or "Поиск прерван") end
            j.previous,j.latest=j.latest,page
        end
    end
    return
end
cancel.Activated:Connect(function()
    if job and not job.attempt then finish(job,"Поиск отменён",muted) end
end)
for mode,b in ipairs(rows) do
    b.MouseEnter:Connect(function()
        if not job then ease(b,{BackgroundColor3=hover}) end
    end)
    b.MouseLeave:Connect(function()
        if not job or job.mode~=mode then ease(b,{BackgroundColor3=card}) end
    end)
    b.Activated:Connect(function()
        if job or help.Visible or gui.Parent~=pg then return end
        cleanupRecent()
        resetHints()
        local j={mode=mode,reads=0,failed={},preview=not autoJoin or denied~=nil}
        job=j
        ease(b,{BackgroundColor3=pressed})
        task.spawn(function()
            local ok=pcall(search,j)
            if not ok then finish(j,"Поиск прерван · попробуй снова") end
        end)
    end)
end
