-- IBIS HUB | Práctica local. Roblox Studio > StarterPlayer > StarterPlayerScripts > LocalScript.
-- Pega todo y usa F5. Se puede cerrar y volver a abrir con la tecla I.
-- Los dos modelos y la cámara viven en un ViewportFrame dentro de PlayerGui.
if typeof(script) ~= "Instance" or not script:IsA("LocalScript") then
    warn("Se necesita un LocalScript en StarterPlayerScripts.")
    return
end
local run=game:GetService("RunService")
if not run:IsStudio() or not run:IsClient() then return end
local me=game:GetService("Players").LocalPlayer
local playerGui=me:WaitForChild("PlayerGui")
local UIS=game:GetService("UserInputService")
local previous=playerGui:FindFirstChild("IbisPractice")
if previous then previous:Destroy() end
local connections={}
local rage,mini,auto=false,false,true
local mode="follow"
local pace=3
local elapsed,delay=0,0
local waiting=false
local first=true
local hp,hit,phase,step=200,0,0,0
local rgb, pt = Color3.fromRGB, UDim2.fromOffset
local white, muted, red = rgb(233,231,237), rgb(157,153,167), rgb(224,90,166)
local ink, tile, line = rgb(10,10,14), rgb(17,17,22), rgb(41,40,49)
local function make(class,parent,attrs)
    local obj=Instance.new(class)
    for k,v in pairs(attrs) do obj[k]=v end
    obj.Parent=parent
    return obj
end
local gui=make("ScreenGui",playerGui,{
    Name="IbisPractice",ResetOnSpawn=false,DisplayOrder=20,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling
})
local function listen(event,callback)
    table.insert(connections,event:Connect(callback))
end
gui.Destroying:Connect(function()
    rage=false
    for _,c in ipairs(connections) do c:Disconnect() end
end)
local function round(obj,r)
    make("UICorner",obj,{CornerRadius=UDim.new(0,r)})
end
local function border(obj,color,thickness)
    return make("UIStroke",obj,{Color=color,Thickness=thickness or 1,
        ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function box(parent,name,x,y,w,h,color,r,button)
    local o=make(button and "TextButton" or "Frame",parent,{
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
        TextColor3=color,TextSize=size,Font=bold and Enum.Font.SourceSansBold or Enum.Font.SourceSans,
        TextXAlignment=align or Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd
    })
end
local scene=make("ViewportFrame",gui,{
    Name="Práctica",Size=UDim2.fromScale(1,1),BorderSizePixel=0,
    BackgroundColor3=rgb(23,21,34),Ambient=rgb(174,167,196),
    LightColor=rgb(255,235,254),LightDirection=Vector3.new(-1,-2,-1)
})
local camera=make("Camera",scene,{Name="PracticeCamera",FieldOfView=70})
scene.CurrentCamera=camera
local world=make("WorldModel",scene,{Name="Arena"})
local V=Vector3.new
local function block(parent,name,x,y,z,w,h,d,color)
    return make("Part",parent,{Name=name,Size=V(w,h,d),CFrame=CFrame.new(x,y,z),
        Anchored=true,CanCollide=false,Color=color,Material=Enum.Material.SmoothPlastic})
end
block(world,"Suelo",0,-0.2,0,66,0.4,66,rgb(51,48,68))
for i=-10,10 do
    local tone=i==0 and rgb(144,72,117) or rgb(76,72,94)
    block(world,"X",i*3,0.01,0,0.035,0.02,62,tone)
    block(world,"Z",0,0.01,i*3,62,0.02,0.035,tone)
end
for n=1,24 do
    local theta=n*math.pi/12
    local x,z=22*math.sin(theta),22*math.cos(theta)
    block(world,"Pilar",x,4,z,1,8,1,rgb(70,63,92))
    block(world,"Luz",x,7.7,z,1.1,0.4,1.1,n%3==0 and red or white)
end
local cyan=rgb(101,218,244)
local function rig(name,accent)
    local model=make("Model",world,{Name=name})
    local r=block(model,"Centro",0,0,0,0.1,0.1,0.1,ink)
    r.Transparency=1
    model.PrimaryPart=r
    local dark=rgb(34,31,53)
    block(model,"Torso",0,0,0,1.45,1.7,0.67,dark)
    block(model,"Pecho",0,0.37,-0.35,1.25,0.26,0.06,accent)
    local face=block(model,"Casco",0,1.45,0,1.14,1.12,0.91,accent)
    block(model,"Visor",0,1.5,-0.46,0.98,0.36,0.08,dark)
    block(model,"Detalle",0,1.5,-0.51,0.65,0.055,0.04,white)
    block(model,"Nuca",0,1.45,0.46,0.52,0.1,0.04,white)
    for _,sign in ipairs({-1,1}) do
        block(model,"Brazo",sign*1,0,0,0.48,1.65,0.58,accent)
        block(model,"Pierna",sign*0.39,-1.59,0,0.65,1.52,0.61,dark)
        block(model,"Pie",sign*0.39,-2.36,-0.09,0.68,0.28,0.76,accent)
    end
    return model,face
end
local dummy,helmet=rig("IbisDummy",red)
local bot=rig("IbisAzul",cyan)
local point=box(gui,"Mira",0,0,6,6,white,3)
point.AnchorPoint=Vector2.new(0.5,0.5)
point.Position=UDim2.fromScale(0.5,0.5)
point.Visible=false
border(point,red,2)
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local field,chip=rgb(22,22,28),rgb(30,29,36)
local viewport=box(gui,"Viewport",0,0,1,1,nil)
viewport.Size=UDim2.fromScale(1,1)
local panel=box(viewport,"Panel",16,42,556,391,ink,10)
border(panel,line)
local scale=make("UIScale",panel,{Scale=1})
local head=box(panel,"Drag",0,0,160,40,nil)
head.Active=true
label(head,"IBIS",16,0,33,40,13,red,true)
label(head,"·  Práctica",50,0,72,40,12,muted,false)
local tag=box(head,"Version",126,10,31,20,rgb(34,20,32),5)
label(tag,"3D",0,0,31,20,11,red,true,center)
local stop=box(panel,"Stop",438,7,66,26,rgb(42,21,34),6,true)
label(stop,"STOP",0,0,66,26,11,red,true,center)
local minimize=box(panel,"Minimize",510,2,40,36,nil,nil,true)
box(minimize,"Minus",14,17,12,2,muted,1)
local plus=box(minimize,"Plus",19,12,2,12,muted,1)
local body=box(panel,"Body",0,40,556,351,nil)
box(body,"Line",0,0,556,1,rgb(26,25,32))
local function tab(name,title,x)
    local button=box(body,name,x,10,84,27,chip,13,true)
    local text=label(button,title,0,0,84,27,12,white,true,center)
    return button,text
end
local followButton,followText=tab("Follow","Detrás",14)
local orbitButton,orbitText=tab("Orbit","Órbita",102)
local description=label(body,"",191,8,349,30,11,muted,false,right)
local left=box(body,"Combat",14,46,259,262,tile,7)
local motion=box(body,"Motion",283,46,259,151,tile,7)
local respawn=box(body,"Respawn",283,207,259,101,tile,7)
local function title(card,a,b)
    label(card,a,14,2,112,34,12,red,true)
    label(card,b,126,2,119,34,11,muted,false,right)
    box(card,"Rule",14,35,231,1,rgb(29,28,35))
end
title(left,"Práctica","Solo local")
title(motion,"Movimiento","Cámara")
title(respawn,"Reaparición","1,5 s")
local function check(card,name,text,y)
    local btn=box(card,name,14,y,231,29,nil,nil,true)
    local mark=box(btn,"Check",0,6,17,17,chip,4)
    local edge=border(mark,line)
    local inner=box(mark,"Fill",4,4,9,9,red,2)
    label(btn,text,25,0,169,29,12,white,false)
    local badge=box(btn,"State",193,5,38,19,chip,6)
    local state=label(badge,"",0,0,38,19,10,muted,true,center)
    return btn,function(on)
        inner.Visible=on
        edge.Color=on and red or line
        state.Text=on and "ON" or "OFF"
        state.TextColor3=on and red or muted
    end
end
local rageButton,showRage=check(left,"Ragebot","Activar práctica",41)
local toggle,showAuto=check(respawn,"Auto TP","Reanudar al volver",40)
local help=label(respawn,"",14,68,231,24,11,muted,false)
label(left,"Objetivo",14,75,137,19,11,muted,false)
local reset=box(left,"Reset Target",151,70,94,27,nil,nil,true)
label(reset,"Restaurar HP",0,0,94,27,11,red,false,right)
local target=box(left,"Dummy",14,99,231,32,field,5)
border(target,line)
label(target,"IbisDummy",10,0,160,32,13,white,true)
label(target,"LOCAL",168,0,52,32,11,red,true,right)
local sliderDrag
local function slider(card,name,y,min,max,default,unit,apply)
    label(card,name,14,y,150,22,11,muted,false)
    local readout=label(card,"",149,y,96,22,11,white,true,right)
    local area=box(card,name,14,y+19,231,24,nil,nil,true)
    area.AutoButtonColor=false
    box(area,"Rail",0,10,231,4,chip,2)
    local fill=box(area,"Fill",0,10,1,4,rgb(151,57,114),2)
    local knob=box(area,"Knob",0,7,10,10,white,5)
    local function set(v)
        local x=math.floor(221*(v-min)/(max-min)+0.5)
        readout.Text=tostring(v)..unit
        fill.Size=pt(x+5,4)
        knob.Position=pt(x,7)
        apply(v)
    end
    local function update(x)
        local f=math.clamp((x-area.AbsolutePosition.X)/math.max(1,area.AbsoluteSize.X),0,1)
        set(math.floor(min+f*(max-min)+0.5))
    end
    area.InputBegan:Connect(function(input)
        local t=input.UserInputType
        if t==Enum.UserInputType.MouseButton1 or t==Enum.UserInputType.Touch then
            sliderDrag={input=input,update=update}
            update(input.Position.X)
        end
    end)
    set(default)
end
slider(left,"Velocidad del muñeco",143,0,8,3,"",function(v) pace=v end)
slider(motion,"Tamaño de la mira",96,2,12,6," px",function(v)
    point.Size=pt(v,v)
end)
listen(UIS.InputChanged,function(input)
    local d=sliderDrag
    if d and (input==d.input or (d.input.UserInputType==Enum.UserInputType.MouseButton1 and
        input.UserInputType==Enum.UserInputType.MouseMovement)) then d.update(input.Position.X) end
end)
listen(UIS.InputEnded,function(input)
    if sliderDrag and sliderDrag.input==input then sliderDrag=nil end
end)
local manual=box(left,"Cambiar cámara",14,198,231,32,field,5,true)
border(manual,line)
label(manual,"Cambiar cámara",0,0,231,32,12,white,true,center)
label(left,"Rosa · muñeco    /    Azul · práctica",14,231,231,25,11,muted,false,center)
local function row(name,y)
    label(motion,name,14,y,123,24,12,muted,false)
    return label(motion,"",132,y,113,24,12,white,true,right)
end
local distance=row("Distancia",42)
row("Punto de mira",67).Text="Cabeza"
box(body,"Divider",0,320,556,1,rgb(26,25,32))
local led=box(body,"LED",16,333,6,6,muted,3)
local status=label(body,"",30,321,387,29,11,muted,false)
local count=label(body,"",420,321,120,29,11,muted,false,right)
local function move(x,y)
    local v,s=viewport.AbsoluteSize,panel.AbsoluteSize
    panel.Position=pt(math.clamp(x,4,math.max(4,v.X-s.X-4)),math.clamp(y,4,math.max(4,v.Y-s.Y-4)))
end
local function layout()
    local v=viewport.AbsoluteSize
    local w,h=mini and 276 or 556,mini and 40 or 391
    body.Visible=not mini
    plus.Visible=mini
    stop.Position=pt(w-118,7)
    minimize.Position=pt(w-46,2)
    panel.Size=pt(w,h)
    if v.X>8 and v.Y>8 then
        scale.Scale=math.min(1,(v.X-8)/w,(v.Y-8)/h)
        move(panel.Position.X.Offset,panel.Position.Y.Offset)
    end
end
local bar=box(viewport,"Bar",0,0,314,63,ink,9)
bar.AnchorPoint=Vector2.new(0.5,1)
bar.Position=UDim2.new(0.5,0,1,-12)
local health=label(bar,"",11,2,292,22,12,white,true)
box(bar,"Base",11,24,292,3,chip,1)
local meter=box(bar,"Vida",11,24,292,3,red,1)
local function control(name,x,w,s)
    local button=box(bar,name,x,32,w,25,field,5,true)
    local text=label(button,s,0,0,w,25,12,white,true,center)
    return button,text
end
local viewBtn,viewText=control("Vista",9,114,"Vista externa")
local restart=control("Reaparecer",129,98,"Reaparecer")
local close=control("Cerrar",233,72,"Cerrar · I")
local function sync(msg)
    local orbit=mode=="orbit"
    showRage(rage)
    showAuto(auto)
    followButton.BackgroundTransparency=orbit and 1 or 0
    orbitButton.BackgroundTransparency=orbit and 0 or 1
    followText.TextColor3=orbit and muted or white
    orbitText.TextColor3=orbit and white or muted
    distance.Text=orbit and "3 studs" or "1 stud"
    description.Text=orbit and "Órbita continua   ·   0,5 s por vuelta" or "Seguimiento   ·   40 ms"
    help.Text=auto and "Retoma el modo si estaba activo." or "Se detiene al reaparecer."
    stop.Visible=rage or delay>0 or waiting
    led.BackgroundColor3=rage and cyan or muted
    count.Text=orbit and "2 vueltas/s" or "25 ajustes/s"
    viewText.Text=first and "Vista externa" or "Primera persona"
    if msg then status.Text=msg end
end
local function restartMode(name)
    mode=name
    phase,step=0,0
    sync(mode=="orbit" and "Órbita seleccionada." or "Seguimiento seleccionado.")
end
local function halt()
    rage,waiting,delay,phase,step=false,false,0,0,0
    mini=false
    sync("Práctica detenida.")
    layout()
end
local function respawn()
    waiting=false
    delay=1.5
    phase,step=0,0
    if not auto then rage=false end
    sync("Reapareciendo…")
end
local function changeView()
    first=not first
    sync()
end
local function toggleWindow()
    halt()
    gui.Enabled=not gui.Enabled
end
listen(me.CharacterRemoving,function()
    if not auto then rage=false end
    waiting=true
    sync("Esperando al personaje…")
end)
local spawned=me.Character~=nil
listen(me.CharacterAdded,function()
    if spawned or waiting then respawn() end
    spawned=true
end)
followButton.Activated:Connect(function() restartMode("follow") end)
orbitButton.Activated:Connect(function() restartMode("orbit") end)
rageButton.Activated:Connect(function()
    if rage then halt() return end
    rage,mini=true,true
    phase,step,hit=0,0,0
    sync("Práctica activa.")
    layout()
end)
stop.Activated:Connect(halt)
minimize.Activated:Connect(function() mini=not mini layout() end)
toggle.Activated:Connect(function()
    auto=not auto
    if not auto and (delay>0 or waiting) then rage=false end
    sync()
end)
manual.Activated:Connect(changeView)
viewBtn.Activated:Connect(changeView)
restart.Activated:Connect(respawn)
close.Activated:Connect(toggleWindow)
reset.Activated:Connect(function() hp=200 hit=0 sync("Vida restaurada.") end)
listen(UIS.InputBegan,function(input,handled)
    if not handled and input.KeyCode==Enum.KeyCode.I then toggleWindow() end
end)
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
local bluePos=V(0,2.5,8)
local lift=V(0,1.45,0)
local flash=0
local function frame(dt)
    if not gui.Enabled then return end
    elapsed=elapsed+dt*pace
    local x=math.sin(elapsed*0.22)*4
    local z=math.cos(elapsed*0.18)*1.25
    local pos=V(x,2.5,z)
    local back=V(0,0,1)
    dummy:PivotTo(CFrame.new(pos))
    if delay>0 and not waiting then
        delay=math.max(0,delay-dt)
        if delay==0 then sync(rage and "Práctica activa." or "Preparado.") end
    end
    local active=rage and not waiting and delay==0
    if active then
        if mode=="orbit" then
            local angle=phase*math.pi*4
            bluePos=pos+V(math.sin(angle)*3,math.min(1,phase*4)*1.25,math.cos(angle)*3)
            phase=phase+dt
        else
            if step<=0 then
                bluePos=pos+back
                step=step+0.040
                if step<=0 then step=0.040 end
            end
            step=step-dt
        end
        hit=hit-dt
        if hit<=0 then
            hp=hp<=0 and 200 or hp-20
            flash=0.07
            hit=0.5
        end
    else
        bluePos=V(0,2.5,8)
    end
    flash=math.max(0,flash-dt)
    helmet.Color=flash>0 and white or red
    local aim=pos+lift
    local pov=first and active
    point.Visible=pov
    bot:PivotTo(CFrame.lookAt(bluePos,V(pos.X,bluePos.Y,pos.Z)))
    if pov then
        if bot.Parent then bot.Parent=nil end
        camera.CFrame=CFrame.lookAt(bluePos+lift,aim)
    else
        if not bot.Parent then bot.Parent=world end
        camera.CFrame=CFrame.lookAt(pos+V(9,8,11),pos+V(0,0,1))
    end
    meter.Size=pt(292*hp/200,3)
    if waiting then health.Text="Esperando a que reaparezcas…"
    elseif delay>0 then health.Text="Reaparición · "..string.format("%.1f",delay).." s"
    else health.Text="IBIS DUMMY   ·   "..hp.." HP    /    "..(active and (mode=="orbit" and "Órbita" or "Detrás") or "En pausa") end
end
gui.Destroying:Connect(function() if not bot.Parent then bot:Destroy() end end)
listen(script.Destroying,function() if gui.Parent then gui:Destroy() end end)
sync("Elige el modo y activa la práctica.")
layout()
frame(0)
listen(run.RenderStepped,frame)
