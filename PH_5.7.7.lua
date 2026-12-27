-- IBIS HUB | Detrás + Órbita | Instalador para tu propia experiencia de Roblox.
-- Roblox Studio, con la partida detenida: pega TODO en Command Bar y ejecútalo una vez.
-- Prueba con Server & Clients y 2 jugadores. X detiene el seguimiento.
-- En Studio funciona para todos. En producción, por defecto solo para el creador individual.
-- En juegos de grupo, añade tu UserId a ALLOWED en el script del servidor.
-- Para desinstalar, borra IbisMotionServer e IbisMotionClient desde el Explorador.
local run = game:GetService("RunService")
assert(run:IsStudio() and not run:IsRunning(),"Ejecuta el instalador en Studio, en modo edición.")
local ss = game:GetService("ServerScriptService")
local sp = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
assert(not ss:FindFirstChild("IbisMotionServer") and not sp:FindFirstChild("IbisMotionClient")
    and not game:GetService("ReplicatedStorage"):FindFirstChild("IbisMotionV2"),
    "Ya hay una instalación de IBIS Motion o un nombre ocupado. No se ha modificado nada.")
local server = Instance.new("Script")
server.Name="IbisMotionServer"
server.Source=[==[
-- IBIS HUB | Servidor. Configuración de la habilidad
local EVERYONE = false -- true para dar la habilidad a todos en tu experiencia publicada
local ALLOWED = { -- Añade aquí los UserId de administradores, especialmente en juegos de grupo.
    -- [123456789] = true,
}
local INTERVAL, DELAY, PERIOD = 0.04, 1.5, 0.5
local BEHIND, RADIUS = 1, 3
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Rep = game:GetService("ReplicatedStorage")
local remote = Instance.new("RemoteEvent")
remote.Name = "IbisMotionV2"
local states = {}

local function allowed(p)
    return Run:IsStudio() or EVERYONE or ALLOWED[p.UserId] == true
        or (game.CreatorType == Enum.CreatorType.User and game.CreatorId == p.UserId)
end

local function enemy(p,q)
    return typeof(q)=="Instance" and q:IsA("Player") and q.Parent==Players and p~=q
        and (p.Neutral or q.Neutral or p.Team==nil or p.Team~=q.Team)
end

local function rig(p)
    local c = p and p.Character
    if not c or not c:IsDescendantOf(workspace) then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    local root,head = c:FindFirstChild("HumanoidRootPart"),c:FindFirstChild("Head")
    if h and h.Health>0 and root and root:IsA("BasePart") and head and head:IsA("BasePart") then
        return root,h,head
    end
end

-- Proyección horizontal de +Z local. No inclina al avatar si la cabeza está más alta.
local function back(root)
    local f = root.CFrame.LookVector
    local v = Vector3.new(-f.X,0,-f.Z)
    return v.Magnitude>0.0001 and v.Unit or Vector3.new(0,0,1)
end

local function place(root,other,head,dir,distance)
    local pos=other.Position + dir*distance
    local aim=Vector3.new(head.Position.X,pos.Y,head.Position.Z)
    if (pos-aim).Magnitude<0.001 then aim=pos-dir end
    root.CFrame=CFrame.lookAt(pos,aim)
end

local function report(p,s,code)
    if s.last==code then return end
    s.last=code
    remote:FireClient(p,s.id,code)
end

local function release(s)
    if not s.root then return end
    if s.touch then s.touch:Disconnect() end
    for part,old in pairs(s.parts) do
        if part.Parent then part.CanCollide=old end
    end
    if s.h.Parent then s.h.AutoRotate=s.rotate end
    if s.root.Parent then
        s.root.Anchored=false
        s.root.AssemblyLinearVelocity=Vector3.zero
        s.root.AssemblyAngularVelocity=Vector3.zero
    end
    s.root,s.h,s.parts,s.touch,s.other=nil,nil,nil,nil,nil
end

local function stop(p,s,code)
    release(s)
    s.target,s.mode=nil,nil
    report(p,s,code)
end

local function hold(s,root,h)
    s.root,s.h,s.rotate=root,h,h.AutoRotate
    h.AutoRotate=false
    root.Anchored=true
    local parts={}
    s.parts=parts
    local function remember(part)
        if part:IsA("BasePart") and parts[part]==nil then
            parts[part]=part.CanCollide
            part.CanCollide=false
        end
    end
    for _,part in ipairs(root.Parent:GetDescendants()) do remember(part) end
    s.touch=root.Parent.DescendantAdded:Connect(remember)
end

local function joined(p)
    if states[p] then return end
    local s={ready=0, id=0, count=0, window=0}
    states[p]=s
    local function spawned(c)
        if s.character==c then return end
        release(s)
        s.character=c
        s.ready=os.clock()+DELAY
        if s.mode then report(p,s,"delay") end
    end
    s.add=p.CharacterAdded:Connect(spawned)
    s.remove=p.CharacterRemoving:Connect(function(c)
        if s.character~=c then return end
        s.character=nil
        release(s)
        if s.mode then report(p,s,"dead") end
    end)
    if p.Character then spawned(p.Character) end
    p:SetAttribute("IbisCanUseV2",allowed(p))
end

Players.PlayerAdded:Connect(joined)
for _,p in ipairs(Players:GetPlayers()) do joined(p) end
Players.PlayerRemoving:Connect(function(p)
    local s=states[p]
    if s then
        s.add:Disconnect()
        s.remove:Disconnect()
        release(s)
        states[p]=nil
    end
    for actor,a in pairs(states) do
        if a.target==p then stop(actor,a,"left") end
    end
end)

local function cycle(p,q)
    while q do
        if p==q then return true end
        q=states[q] and states[q].target
    end
    return false
end

remote.OnServerEvent:Connect(function(p,id,mode,q)
    local s=states[p]
    if not s or type(id)~="number" or id%1~=0 or math.abs(id)>1e12 then return end
    local now=os.clock()
    if now-s.window>=1 then s.count,s.window=0,now end
    s.count=s.count+1
    s.id,s.last=id,nil
    if mode=="off" then return stop(p,s,"off") end
    if s.count>12 then return stop(p,s,"busy") end
    if not allowed(p) or not enemy(p,q) then return stop(p,s,"invalid") end
    if mode~="behind" and mode~="orbit" and mode~="once" then return stop(p,s,"invalid") end
    if cycle(p,q) then return stop(p,s,"cycle") end
    if mode=="once" then
        release(s)
        s.target,s.mode=nil,nil
        local root,h=rig(p)
        local other,_,head=rig(q)
        if not root or not other or h.SeatPart or root.Anchored or now<s.ready then
            return report(p,s,"unavailable")
        end
        root.AssemblyLinearVelocity=Vector3.zero
        place(root,other,head,back(other),BEHIND)
        return report(p,s,"done")
    end
    s.mode,s.target,s.other=mode,q,nil
end)

local function update(p,s,now)
    local q=s.target
    if not enemy(p,q) then return stop(p,s,"invalid") end
    local root,h=rig(p)
    local other,_,head=rig(q)
    if s.root and (root~=s.root or h~=s.h or s.other~=other) then release(s) end
    if not root or p.Character~=s.character then return report(p,s,"dead") end
    if now<s.ready then return report(p,s,"delay") end
    if not other then return report(p,s,"waiting") end
    if h.SeatPart or (not s.root and root.Anchored) then return stop(p,s,"blocked") end
    if not s.root then
        hold(s,root,h)
        s.other=other
        s.start,s.next=now,now
        s.initial=back(other)
    end
    -- El Humanoid puede reactivar colisiones entre pasos físicos.
    for part,old in pairs(s.parts) do
        if not part:IsDescendantOf(root.Parent) then
            if part.Parent then part.CanCollide=old end
            s.parts[part]=nil
        elseif part.CanCollide then part.CanCollide=false end
    end
    if s.mode=="orbit" then
        -- La dirección inicial se fija una vez. Girar el objetivo no reinicia la vuelta.
        local angle=((now-s.start)%PERIOD)*2*math.pi/PERIOD
        local dir=CFrame.Angles(0,angle,0):VectorToWorldSpace(s.initial)
        place(root,other,head,dir,RADIUS)
    elseif now>=s.next then
        place(root,other,head,back(other),BEHIND)
        s.next=now+INTERVAL-((now-s.next)%INTERVAL)
    end
    report(p,s,"active")
end

Run.PreSimulation:Connect(function()
    local now=os.clock()
    for p,s in pairs(states) do
        if s.mode then update(p,s,now) end
    end
end)
script.Destroying:Connect(function()
    for _,s in pairs(states) do release(s) end
    remote:Destroy()
end)
remote.Parent=Rep
]==]
local client = Instance.new("LocalScript")
client.Name="IbisMotionClient"
client.Source=[==[
-- IBIS HUB | Panel y cámara. El servidor decide los desplazamientos.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local me=Players.LocalPlayer
local remote = game:GetService("ReplicatedStorage"):WaitForChild("IbisMotionV2", 15)
if not remote then warn("Falta el componente del servidor.") return end
do
    local deadline = os.clock() + 12
    while me:GetAttribute("IbisCanUseV2") == nil and os.clock() < deadline do
        task.wait(0.1)
    end
    if me:GetAttribute("IbisCanUseV2") ~= true then
        warn("El servidor no ha confirmado el permiso.")
        return
    end
end
local pg=me:WaitForChild("PlayerGui")
if pg:FindFirstChild("IbisTargetV2") then return end
local chosen,auto,expanded,mini=nil,false,false,false
local mode,id,active="behind",0,false
local connections,items={},{}
local rgb,pt=Color3.fromRGB,UDim2.fromOffset
local white,muted,red=rgb(249,249,250),rgb(172,172,184),rgb(255,53,71)
local ink,tile,line=rgb(13,13,16),rgb(27,27,32),rgb(53,53,61)
local crimson=rgb(211,24,46)
local function listen(event,fn) table.insert(connections,event:Connect(fn)) end
local function make(class,parent,attrs)
    local obj=Instance.new(class)
    for k,v in pairs(attrs) do obj[k]=v end
    obj.Parent=parent
    return obj
end
local gui=make("ScreenGui",pg,{Name="IbisTargetV2",ResetOnSpawn=false,DisplayOrder=20,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local function round(obj,r) make("UICorner",obj,{CornerRadius=UDim.new(0,r)}) end
local function border(obj,color,t)
    return make("UIStroke",obj,{Color=color,Thickness=t or 1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function box(parent,name,x,y,w,h,color,r,button)
    local o=make(button and "TextButton" or "Frame",parent,{Name=name,Position=pt(x,y),
        Size=pt(w,h),BorderSizePixel=0,BackgroundColor3=color or ink,BackgroundTransparency=color and 0 or 1})
    if button then o.Text="" end
    if r then round(o,r) end
    return o
end
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local function label(parent,s,x,y,w,h,size,color,bold,align)
    return make("TextLabel",parent,{BackgroundTransparency=1,Position=pt(x,y),Size=pt(w,h),
        Text=s,TextColor3=color,TextSize=size,Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment=align or Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
end
local viewport=box(gui,"Viewport",0,0,1,1)
viewport.Size=UDim2.fromScale(1,1)
local panel=box(viewport,"Panel",18,55,264,285,ink,14)
border(panel,rgb(144,32,45))
local head=box(panel,"Drag",0,0,220,44)
head.Active=true
local ring=box(head,"Sight",17,15,14,14,nil,8)
border(ring,red,2)
box(head,"Dot",22,20,4,4,red,2)
for _,a in ipairs({{23,11,2,6},{23,27,2,6},{13,21,6,2},{29,21,6,2}}) do
    box(head,"Tick",a[1],a[2],a[3],a[4],red)
end
label(head,"IBIS",44,0,38,44,16,white,true)
label(head,"HUB",82,0,46,44,16,red,true)
local badge=label(head,"RAGEBOT",127,0,83,44,11,muted,true,right)
local minimize=box(panel,"Minimize",220,2,40,40,nil,nil,true)
box(minimize,"Minus",14,19,12,2,muted,1)
local plus=box(minimize,"Plus",19,14,2,12,muted,1)
local body=box(panel,"Body",0,44,264,241)
local target=box(body,"Target",13,0,238,38,tile,8,true)
local edge=border(target,line)
label(target,"Target",12,0,53,38,13,white,true)
local value=label(target,"Elegir jugador",68,0,139,38,12,muted,false,right)
local arrow=box(target,"Arrow",215,14,12,10)
box(arrow,"L",0,4,8,2,red,1).Rotation=45
box(arrow,"R",5,4,8,2,red,1).Rotation=-45
local list=make("ScrollingFrame",body,{Name="Players",Position=pt(13,44),Size=pt(238,0),
    CanvasSize=pt(0,0),ScrollBarThickness=3,ScrollBarImageColor3=red,ScrollingDirection=Enum.ScrollingDirection.Y,
    BackgroundColor3=tile,BorderSizePixel=0,ClipsDescendants=true})
round(list,8)
local footer=box(body,"Controls",13,46,238,192)
local function tab(name,title,sub,x)
    local t=box(footer,name,x,0,115,48,tile,8,true)
    label(t,title,0,4,115,21,13,white,true,center)
    local desc=label(t,sub,0,24,115,18,11,muted,false,center)
    return {button=t,desc=desc,edge=border(t,line)}
end
local tabs={behind=tab("Behind","1  DETRÁS","1 stud · 40 ms",0),
    orbit=tab("Orbit","2  ÓRBITA","3 studs · 0,5 s",123)}
local toggle=box(footer,"Ragebot",0,52,238,42,nil,nil,true)
label(toggle,"Ragebot",3,0,116,42,13,white,true)
local state=label(toggle,"OFF",142,0,45,42,12,muted,true,right)
local track=box(toggle,"Switch",196,10,40,22,line,11)
local dot=box(track,"Knob",3,3,16,16,white,8)
local manual=box(footer,"TP Behind",0,98,238,34,crimson,8,true)
local caption=label(manual,"TP BEHIND",0,0,238,34,13,white,true,center)
local reset=box(footer,"Reset Target",0,139,238,29,rgb(39,18,23),8,true)
border(reset,rgb(106,34,45))
label(reset,"Reset Target",0,0,238,29,12,rgb(255,101,114),true,center)
local status=label(footer,"Elige un jugador para empezar.",0,169,238,24,11,muted,false,center)
local scale=make("UIScale",panel,{Scale=1})

-- La mira usa el centro de la pantalla completa, independiente de la barra superior.
local sight=make("ScreenGui",pg,{Name="IbisSightV2",ResetOnSpawn=false,DisplayOrder=19,
    ScreenInsets=Enum.ScreenInsets.None,ClipToDeviceSafeArea=false,Enabled=false})
local reticle=box(sight,"Crosshair",0,0,20,20)
reticle.Position=UDim2.fromScale(0.5,0.5)
reticle.AnchorPoint=Vector2.new(0.5,0.5)
for _,a in ipairs({{9,0,2,5},{9,15,2,5},{0,9,5,2},{15,9,5,2},{8,8,4,4}}) do
    border(box(reticle,"Mark",a[1],a[2],a[3],a[4],white,1),ink,1)
end
local saved
local function restore()
    sight.Enabled=false
    if not saved then return end
    local c=saved.camera
    if c.Parent and c.CameraType==Enum.CameraType.Scriptable then
        local subject=saved.subject
        if not subject or not subject.Parent then
            subject=me.Character and me.Character:FindFirstChildOfClass("Humanoid")
        end
        if subject then c.CameraSubject=subject end
        if saved.kind==Enum.CameraType.Scriptable then
            c.CFrame=saved.pose
            c.Focus=saved.focus
        end
        c.CameraType=saved.kind
    end
    saved=nil
end
local function pause()
    active=false
    restore()
end
local function live(p,part)
    local c=p and p.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    if h and h.Health>0 then return c:FindFirstChild(part) end
end
local binding="IbisCameraV2"
Run:BindToRenderStep(binding,Enum.RenderPriority.Camera.Value+1,function()
    if not active or not auto then return end
    local c=workspace.CurrentCamera
    local root=live(me,"HumanoidRootPart")
    local aim=live(chosen,"Head")
    if not c or not root or not aim then restore() return end
    if saved and saved.camera~=c then restore() end
    if not saved then
        saved={camera=c,kind=c.CameraType,subject=c.CameraSubject,pose=c.CFrame,focus=c.Focus}
    end
    c.CameraType=Enum.CameraType.Scriptable
    local diff=root.Position-aim.Position
    local flat=Vector3.new(diff.X,0,diff.Z)
    local dir=flat.Magnitude>0.01 and flat.Unit or -root.CFrame.LookVector
    local eye=root.Position+dir*2.35+Vector3.new(0,4.7,0)
    if (eye-aim.Position).Magnitude<0.01 then eye=eye+Vector3.new(0,0,1) end
    c.CFrame=CFrame.lookAt(eye,aim.Position)
    c.Focus=CFrame.new(aim.Position)
    sight.Enabled=true
end)
local function move(x,y)
    local v,s=viewport.AbsoluteSize,panel.AbsoluteSize
    panel.Position=pt(math.clamp(x,4,math.max(4,v.X-s.X-4)),math.clamp(y,4,math.max(4,v.Y-s.Y-4)))
end
local function layout()
    local v=viewport.AbsoluteSize
    local h=expanded and math.min(4,math.max(1,#items))*34 or 0
    local extra=expanded and h+6 or 0
    local height=mini and 44 or 285+extra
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
local function sync(msg)
    value.Text=chosen and "@"..chosen.Name or "Elegir jugador"
    value.TextColor3=chosen and white or muted
    state.Text=auto and "ON" or "OFF"
    state.TextColor3=auto and red or muted
    track.BackgroundColor3=auto and red or line
    dot.Position=pt(auto and 21 or 3,3)
    badge.Text=auto and (mode=="orbit" and "ÓRBITA · ON" or "DETRÁS · ON") or "RAGEBOT"
    badge.TextColor3=auto and red or muted
    caption.Text=auto and "DETENER" or "TP BEHIND"
    for name,t in pairs(tabs) do
        t.edge.Color=name==mode and red or line
        t.button.BackgroundColor3=name==mode and rgb(65,23,31) or tile
        t.desc.TextColor3=name==mode and rgb(255,155,167) or muted
    end
    if msg then status.Text=msg end
end
local function send(action)
    id=id+1
    pause()
    remote:FireServer(id,action,chosen)
end
local function clear(msg)
    chosen,auto,expanded=nil,false,false
    send("off")
    sync(msg)
    layout()
end
local messages={delay="Reaparición · espera de 1,5 s",dead="Esperando a que reaparezcas…",
    waiting="Esperando al objetivo…",invalid="Objetivo no válido o aliado.",left="El jugador ha salido.",
    done="TP realizado.",blocked="Sal del asiento o libera tu avatar.",busy="Pulsa más despacio.",
    cycle="Seguimiento circular bloqueado.",unavailable="Espera a que ambos estéis listos."}
listen(remote.OnClientEvent,function(ticket,code)
    if ticket~=id or code=="off" then return end
    if code=="active" and auto then
        active=true
        sync(mode=="orbit" and "Órbita · 2 vueltas por segundo" or "Detrás · seguimiento activo")
        return
    end
    pause()
    if code~="dead" and code~="delay" and code~="waiting" then auto=false end
    if code=="left" or code=="invalid" then chosen=nil end
    sync(messages[code])
end)
local function populate(leaving)
    for _,row in ipairs(items) do row:Destroy() end
    items={}
    local others={}
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=me and p~=leaving and (me.Neutral or p.Neutral or not me.Team or p.Team~=me.Team) then
            table.insert(others,p)
        end
    end
    table.sort(others,function(a,b) return a.Name:lower()<b.Name:lower() end)
    for i,p in ipairs(others) do
        local selected=p==chosen
        local row=box(list,p.Name,3,(i-1)*34+1,231,32,selected and rgb(65,23,31) or tile,6,true)
        local avatar=box(row,"Badge",7,5,22,22,rgb(75,26,35),11)
        label(avatar,p.Name:sub(1,1):upper(),0,0,22,22,12,red,true,center)
        label(row,"@"..p.Name,38,0,173,32,12,white,false)
        if selected then box(row,"Selected",214,13,6,6,red,3) end
        row.Activated:Connect(function()
            if p.Parent~=Players then return end
            chosen,expanded=p,false
            if auto then send(mode) end
            sync(auto and "Conectando…" or "Objetivo seleccionado.")
            layout()
        end)
        table.insert(items,row)
    end
    if #others==0 then
        items[1]=label(list,"No hay rivales disponibles.",0,0,238,34,12,muted,false,center)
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
for name,t in pairs(tabs) do
    t.button.Activated:Connect(function()
        if mode==name then return end
        mode,expanded=name,false
        if auto then send(mode) end
        sync(auto and "Cambiando modo…" or "Modo seleccionado.")
        layout()
    end)
end
local function press(once)
    if not chosen then
        sync("Elige primero un jugador.")
        expanded=true
        populate()
        return
    end
    expanded=false
    if auto then
        auto=false
        send("off")
        sync("Seguimiento desactivado.")
    else
        auto=not once
        send(once and "once" or mode)
        sync("Conectando…")
    end
    layout()
end
toggle.Activated:Connect(function() press(false) end)
manual.Activated:Connect(function() press(true) end)
listen(Players.PlayerAdded,function() if expanded then populate() end end)
listen(Players.PlayerRemoving,function(p)
    if chosen==p then clear("El jugador ha salido.")
    elseif expanded then populate(p) end
end)
listen(me.CharacterRemoving,function() pause() end)
listen(UIS.InputBegan,function(input,used)
    if not used and input.KeyCode==Enum.KeyCode.X and auto then press(false) end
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
gui.Destroying:Connect(function()
    Run:UnbindFromRenderStep(binding)
    for _,c in ipairs(connections) do c:Disconnect() end
    pause()
    sight:Destroy()
    if remote.Parent then remote:FireServer(id+1,"off") end
end)
sync()
layout()
]==]
server.Parent=ss
client.Parent=sp
print("IBIS HUB instalado. Prueba Server & Clients con 2 jugadores.")
