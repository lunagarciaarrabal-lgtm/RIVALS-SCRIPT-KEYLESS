local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")
local OFFSET, DELAY = 4, 1.5
local chosen, auto, expanded, mini = nil, false, false, false
local version, connections = 0, {}
local previous = playerGui:FindFirstChild("IbisTarget")
if previous then previous:Destroy() end

local rgb, pt = Color3.fromRGB, UDim2.fromOffset
local white, muted, red = rgb(249,249,250), rgb(172,172,184), rgb(255,53,71)
local ink, tile, line = rgb(13,13,16), rgb(27,27,32), rgb(53,53,61)
local function make(class, parent, attrs)
    local obj = Instance.new(class)
    for k,v in pairs(attrs) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local gui = make("ScreenGui", playerGui, {
    Name="IbisTarget", ResetOnSpawn=false, DisplayOrder=20,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling
})
local function listen(event, callback)
    table.insert(connections, event:Connect(callback))
end
gui.Destroying:Connect(function()
    version = version + 1
    for _, c in ipairs(connections) do c:Disconnect() end
end)
local function round(obj,r)
    make("UICorner",obj,{CornerRadius=UDim.new(0,r)})
end
local function border(obj,color,thickness)
    return make("UIStroke",obj,{Color=color, Thickness=thickness or 1,
        ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function box(parent,name,x,y,w,h,color,r,button)
    local o = make(button and "TextButton" or "Frame",parent,{
        Name=name,Position=pt(x,y),Size=pt(w,h),BorderSizePixel=0,
        BackgroundColor3=color or ink,BackgroundTransparency=color and 0 or 1
    })
    if button then o.Text="" end
    if r then round(o,r) end
    return o
end
local function label(parent,s,x,y,w,h,size,color,bold,align)
    return make("TextLabel",parent,{
        BackgroundTransparency=1,Position=pt(x,y),Size=pt(w,h),Text=s,
        TextColor3=color,TextSize=size,Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment=align or Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd
    })
end
local center = Enum.TextXAlignment.Center
local viewport = box(gui,"Viewport",0,0,1,1,nil)
viewport.Size=UDim2.fromScale(1,1)
local panel = box(viewport,"Panel",18,55,264,228,ink,14)
border(panel,rgb(144,32,45))
local head = box(panel,"Drag",0,0,220,44,nil)
head.Active=true
local ring=box(head,"Sight",17,15,14,14,nil,8)
border(ring,red,2)
box(head,"Dot",22,20,4,4,red,2)
for _,a in ipairs({{23,11,2,6},{23,27,2,6},{13,21,6,2},{29,21,6,2}}) do
    box(head,"Tick",a[1],a[2],a[3],a[4],red)
end
label(head,"IBIS",44,0,38,44,16,white,true)
label(head,"HUB",82,0,46,44,16,red,true)
local minimize = box(panel,"Minimize",220,2,40,40,nil,nil,true)
box(minimize,"Minus",14,19,12,2,muted,1)
local plus=box(minimize,"Plus",19,14,2,12,muted,1)
local body=box(panel,"Body",0,44,264,184,nil)
local target=box(body,"Target",13,0,238,38,tile,8,true)
local edge=border(target,line)
label(target,"Target",12,0,53,38,13,white,true)
local value=label(target,"Elegir jugador",68,0,139,38,12,muted,false,Enum.TextXAlignment.Right)
local arrow=box(target,"Arrow",215,14,12,10,nil)
box(arrow,"L",0,4,8,2,red,1).Rotation=45
box(arrow,"R",5,4,8,2,red,1).Rotation=-45
local list=make("ScrollingFrame",body,{
    Name="Players",Position=pt(13,44),Size=pt(238,0),CanvasSize=pt(0,0),
    ScrollBarThickness=3,ScrollBarImageColor3=red,ScrollingDirection=Enum.ScrollingDirection.Y,
    BackgroundColor3=tile,BorderSizePixel=0,ClipsDescendants=true
})
round(list,8)
local footer=box(body,"Controls",13,46,238,138,nil)
local reset=box(footer,"Reset Target",0,0,238,34,rgb(39,18,23),8,true)
border(reset,rgb(106,34,45))
label(reset,"Reset Target",0,0,238,34,13,rgb(255,101,114),true,center)
local toggle=box(footer,"Auto TP",0,40,238,38,nil,nil,true)
label(toggle,"Auto TP",3,0,116,38,13,white,true)
local state=label(toggle,"OFF",142,0,45,38,12,muted,true,Enum.TextXAlignment.Right)
local track=box(toggle,"Switch",196,8,40,22,line,11)
local dot=box(track,"Knob",3,3,16,16,white,8)
local manual=box(footer,"TP Behind",0,84,238,36,rgb(216,24,46),8,true)
label(manual,"TP BEHIND",0,0,238,36,13,white,true,center)
local status=label(footer,"Elige un jugador para empezar.",0,121,238,26,12,muted,false,center)
local scale=make("UIScale",panel,{Scale=1})
local items={}
local function move(x,y)
    local v,s=viewport.AbsoluteSize,panel.AbsoluteSize
    panel.Position=pt(math.clamp(x,4,math.max(4,v.X-s.X-4)),math.clamp(y,4,math.max(4,v.Y-s.Y-4)))
end
local function layout()
    local v=viewport.AbsoluteSize
    local h=expanded and math.min(4,math.max(1,#items))*34 or 0
    local extra=expanded and h+6 or 0
    local height=mini and 44 or 238+extra
    body.Visible=not mini
    plus.Visible=mini
    list.Visible=expanded
    list.Size=pt(238,h)
    footer.Position=pt(13,46+extra)
    panel.Size=pt(264,height)
    edge.Color=expanded and red or line
    arrow.Rotation=expanded and 180 or 0
    if v.X>8 and v.Y>8 then
        scale.Scale=math.min(1,(v.X-8)/264,(v.Y-8)/height)
        move(panel.Position.X.Offset,panel.Position.Y.Offset)
    end
end
local function sync(message)
    value.Text=chosen and "@"..chosen.Name or "Elegir jugador"
    value.TextColor3=chosen and white or muted
    state.Text=auto and "ON" or "OFF"
    state.TextColor3=auto and red or muted
    track.BackgroundColor3=auto and red or line
    dot.Position=pt(auto and 21 or 3,3)
    status.Text=message
end
local function clear(message)
    version=version+1
    chosen,auto,expanded=nil,false,false
    sync(message)
    layout()
end
local function populate(leaving)
    for _,row in ipairs(items) do row:Destroy() end
    items={}
    local others={}
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=me and p~=leaving then table.insert(others,p) end
    end
    table.sort(others,function(a,b) return a.Name:lower()<b.Name:lower() end)
    for i,p in ipairs(others) do
        local selected=p==chosen
        local row=box(list,p.Name,3,(i-1)*34+1,231,32,selected and rgb(65,23,31) or tile,6,true)
        local badge=box(row,"Badge",7,5,22,22,rgb(75,26,35),11)
        label(badge,p.Name:sub(1,1):upper(),0,0,22,22,12,red,true,center)
        label(row,"@"..p.Name,38,0,173,32,12,white,false)
        if selected then box(row,"Selected",214,13,6,6,red,3) end
        row.Activated:Connect(function()
            if p.Parent~=Players then return end
            if chosen~=p then version=version+1 end
            chosen,expanded=p,false
            sync(auto and "Auto TP al reaparecer." or "Objetivo seleccionado.")
            layout()
        end)
        table.insert(items,row)
    end
    if #others==0 then
        items[1]=label(list,"No hay otros jugadores.",0,0,238,34,12,muted,false,center)
    end
    list.CanvasSize=pt(0,#items*34)
    layout()
end
target.Activated:Connect(function()
    expanded=not expanded
    if expanded then
        list.CanvasPosition=Vector2.new(0,0)
        populate()
    else layout() end
end)
reset.Activated:Connect(function() clear("Objetivo borrado.") end)
minimize.Activated:Connect(function()
    mini,expanded=not mini,false
    layout()
end)
toggle.Activated:Connect(function()
    if not chosen then
        sync("Elige primero un jugador.")
        expanded=true
        populate()
        return
    end
    version=version+1
    auto,expanded=not auto,false
    sync(auto and "Auto TP al reaparecer." or "Auto TP desactivado.")
    layout()
end)

-- Conserva el desplazamiento del fragmento de la foto (+Z local).
local function liveRoot(p)
    local character=p and p.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health>0 then
        return character:FindFirstChild("HumanoidRootPart")
    end
end
local function teleportBehind()
    if not chosen then sync("Elige primero un jugador.") return end
    local enemyRoot=liveRoot(chosen)
    if not enemyRoot then sync("El objetivo no está disponible.") return end
    if not liveRoot(me) then sync("Espera a reaparecer.") return end
    local destination=enemyRoot.CFrame*CFrame.new(0,0,OFFSET)
    me.Character:PivotTo(destination)
    sync("TP solicitado.")
end
manual.Activated:Connect(function()
    version=version+1
    expanded=false
    layout()
    teleportBehind()
end)
listen(me.CharacterAdded,function(character)
    if not auto or not chosen then return end
    version=version+1
    local ticket=version
    task.delay(DELAY,function()
        if gui.Parent and version==ticket and auto and me.Character==character then
            teleportBehind()
        end
    end)
end)
listen(Players.PlayerAdded,function() if expanded then populate() end end)
listen(Players.PlayerRemoving,function(p)
    if chosen==p then clear("El jugador ha salido.")
    elseif expanded then populate(p) end
end)

-- Arrastra la cabecera con ratón o con el dedo.
local drag,origin,start
head.InputBegan:Connect(function(input)
    local kind=input.UserInputType
    if kind==Enum.UserInputType.MouseButton1 or kind==Enum.UserInputType.Touch then
        drag,origin,start=input,input.Position,panel.Position
    end
end)
listen(UIS.InputChanged,function(input)
    if not drag then return end
    if input==drag or (drag.UserInputType==Enum.UserInputType.MouseButton1 and
        input.UserInputType==Enum.UserInputType.MouseMovement) then
        local d=input.Position-origin
        move(start.X.Offset+d.X,start.Y.Offset+d.Y)
    end
end)
listen(UIS.InputEnded,function(input) if drag==input then drag=nil end end)
listen(viewport:GetPropertyChangedSignal("AbsoluteSize"),layout)
layout()
