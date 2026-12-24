-- IBIS HUB | RAGE | Instalador para la barra de comandos de Roblox Studio
-- 1. Detén la partida y pega TODO el archivo en Command Bar, en modo edición.
-- 2. Prueba con dos jugadores o añade en Workspace un rig llamado IbisDummy.
-- 3. En una experiencia publicada solo el propietario individual y ADMINS tienen acceso.
-- Si usas otro panel IbisTarget, desactiva su LocalScript para evitar duplicados.
-- Para desinstalar, elimina los dos scripts creados. No se descargan dependencias.
do
local run=game:GetService("RunService")
assert(run:IsStudio() and not run:IsRunning(),"Ejecuta el instalador en Studio, con la prueba detenida.")
local server=game:GetService("ServerScriptService")
local client=game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
assert(not server:FindFirstChild("IbisRageServer") and not client:FindFirstChild("IbisRageClient")
    and not game:GetService("ReplicatedStorage"):FindFirstChild("IbisRageAction"),
    "Hay objetos IBIS con el mismo nombre. Revisa la instalación anterior. No se ha cambiado nada.")
local s=Instance.new("Script")
local c=Instance.new("LocalScript")
s.Name="IbisRageServer"
c.Name="IbisRageClient"
s.Source=[==[
-- IBIS HUB | Servidor. Ajusta estos valores para tu experiencia.
local DAMAGE = 20
local COOLDOWN = 0.45
local OFFSET = 4
local RANGE = 80
local ADMINS = {
    -- [123456789] = true,  -- Tu UserId si el juego pertenece a un grupo
}

local Players = game:GetService("Players")
local Studio = game:GetService("RunService"):IsStudio()
local Replicated = game:GetService("ReplicatedStorage")
local remote = Instance.new("RemoteEvent")
remote.Name = "IbisRageAction"
local nextAction = {}
local function allowed(p)
    return Studio or ADMINS[p.UserId] == true
        or (game.CreatorType == Enum.CreatorType.User and game.CreatorId == p.UserId)
end
local function init(p)
    p:SetAttribute("IbisRageEnabled", allowed(p))
end
Players.PlayerAdded:Connect(init)
for _, p in ipairs(Players:GetPlayers()) do init(p) end
Players.PlayerRemoving:Connect(function(p) nextAction[p] = nil end)

local function alive(model)
    if not model or not model:IsA("Model") or not model:IsDescendantOf(workspace) then return end
    local h = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
    if h and h.Health > 0 and root and root:IsA("BasePart") then return root, h end
end

local function destination(character, root, h, enemy, eroot)
    local cast = RaycastParams.new()
    cast.FilterType = Enum.RaycastFilterType.Exclude
    cast.FilterDescendantsInstances = {character, enemy}
    cast.RespectCanCollide = true
    local from, target = root.Position, eroot.Position
    if workspace:Raycast(from, target-from, cast) then return nil, "Hay un obstáculo." end
    local look = eroot.CFrame.LookVector
    local dir = Vector3.new(look.X, 0, look.Z)
    if dir.Magnitude < 0.01 then return nil, "Objetivo inclinado." end
    local back = target - dir.Unit * OFFSET
    local floor = workspace:Raycast(back + Vector3.new(0,2,0), Vector3.new(0,-10,0), cast)
    if not floor or floor.Normal.Y < 0.7 then return nil, "Sin suelo detrás." end
    local legs = 0
    if h.RigType == Enum.HumanoidRigType.R6 then
        local leg = character:FindFirstChild("Left Leg")
        legs = leg and leg.Size.Y or 2
    end
    local height = root.Size.Y/2 + h.HipHeight + legs
    local pos = floor.Position + Vector3.new(0, height + 0.1, 0)
    if math.abs(pos.Y-target.Y) > 3 or (pos-from).Magnitude > RANGE + OFFSET then
        return nil, "Desnivel o distancia excesivos."
    end
    if workspace:Raycast(target,pos-target,cast) or workspace:Raycast(from,pos-from,cast) then
        return nil, "Paso bloqueado."
    end
    local facing = CFrame.lookAt(pos, pos + dir.Unit)
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    overlap.FilterDescendantsInstances = {character,enemy}
    overlap.RespectCanCollide = true
    overlap.MaxParts = 1
    local size = Vector3.new(math.max(2.4,root.Size.X),height+1.6,2)
    local center = facing + Vector3.new(0, size.Y/2 - height + 0.1, 0)
    if #workspace:GetPartBoundsInBox(center,size,overlap) > 0 then return nil,"Sin espacio detrás." end
    return facing
end

local function act(p, attack, selected)
    local char = p.Character
    local root, h = alive(char)
    if not root or root.Anchored or h.Sit or h.PlatformStand then return "Espera a poder moverte." end
    if attack and char:FindFirstChildOfClass("ForceField") then return "Espera a que acabe tu escudo." end
    local options = {}
    local reason = "Sin rivales al alcance."
    local function consider(model, name)
        if not model or model == char then return end
        local eroot, eh = alive(model)
        if not eroot then reason="Objetivo no disponible." return end
        if model:FindFirstChildOfClass("ForceField") then reason="Objetivo protegido." return end
        local d = (eroot.Position-root.Position).Magnitude
        if d <= RANGE then
            table.insert(options,{model=model,root=eroot,h=eh,d=d,name=name})
        else reason="Fuera de alcance ("..RANGE..")." end
    end
    for _,other in ipairs(Players:GetPlayers()) do
        if other ~= p and (selected == nil or selected == other.UserId) then
            if p.Team and not p.Neutral and not other.Neutral and p.Team == other.Team then
                reason="Es de tu equipo."
            else
                consider(other.Character, "@"..other.Name)
            end
        end
    end
    if Studio and (selected==nil or selected=="dummy") then
        local dummy=workspace:FindFirstChild("IbisDummy")
        if dummy and dummy:IsA("Model") and not Players:GetPlayerFromCharacter(dummy) then
            consider(dummy,"IbisDummy")
        end
    end
    table.sort(options,function(a,b) return a.d < b.d end)
    for _,o in ipairs(options) do
        local cf, why = destination(char,root,h,o.model,o.root)
        if cf then
            char:PivotTo(cf * root.CFrame:ToObjectSpace(char:GetPivot()))
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            if not attack then return "TP detrás de "..o.name end
            if (root.Position-o.root.Position).Magnitude > OFFSET+2 then return "Fuera de alcance." end
            local before = o.h.Health
            o.h:TakeDamage(DAMAGE)
            if o.h.Health <= 0 then return "KO · "..o.name end
            return o.name.."   −"..math.floor(before-o.h.Health).." HP"
        end
        reason=why
    end
    if selected==nil and #options==0 then return "Buscando rival a "..RANGE.." studs…" end
    return reason
end

remote.OnServerEvent:Connect(function(p,mode,selected,ticket)
    if not allowed(p) or (mode~="rage" and mode~="tp") then return end
    if type(ticket)~="number" then return end
    if selected~=nil and type(selected)~="number" and not (Studio and selected=="dummy") then return end
    local now = os.clock()
    if now < (nextAction[p] or 0) then return end
    nextAction[p] = now + COOLDOWN
    remote:FireClient(p,ticket,act(p,mode=="rage",selected))
end)
remote:SetAttribute("Interval", COOLDOWN + 0.05)
remote.Parent = Replicated
]==]
c.Source=[==[
-- IBIS HUB | Interfaz para ratón y pantalla táctil.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Studio = game:GetService("RunService"):IsStudio()
local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")
local remote = game:GetService("ReplicatedStorage"):WaitForChild("IbisRageAction",15)
if not remote then warn("IBIS HUB: revisa el script del servidor.") return end
while me:GetAttribute("IbisRageEnabled")==nil do
    me:GetAttributeChangedSignal("IbisRageEnabled"):Wait()
end
if not me:GetAttribute("IbisRageEnabled") then return end
local interval = remote:GetAttribute("Interval") or 0.5
local DELAY = 1.5
local chosen,auto,expanded,mini,rage=nil,false,false,false,false
local version,connections=0,{}
local previous=playerGui:FindFirstChild("IbisTarget")
if previous then previous:Destroy() end

local rgb, pt = Color3.fromRGB, UDim2.fromOffset
local white, muted, red = rgb(249,249,250), rgb(172,172,184), rgb(255,53,71)
local ink, tile, line = rgb(13,13,16), rgb(27,27,32), rgb(53,53,61)
local function make(class,parent,attrs)
    local obj=Instance.new(class)
    for k,v in pairs(attrs) do obj[k]=v end
    obj.Parent=parent
    return obj
end
local gui=make("ScreenGui",playerGui,{
    Name="IbisTarget",ResetOnSpawn=false,DisplayOrder=20,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling
})
local function listen(event,callback)
    table.insert(connections,event:Connect(callback))
end
gui.Destroying:Connect(function()
    rage=false
    version=version+1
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
        TextColor3=color,TextSize=size,Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment=align or Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd
    })
end
local center=Enum.TextXAlignment.Center
local viewport=box(gui,"Viewport",0,0,1,1,nil)
viewport.Size=UDim2.fromScale(1,1)
local panel=box(viewport,"Panel",18,55,264,282,ink,14)
border(panel,rgb(144,32,45))
local head=box(panel,"Drag",0,0,146,44,nil)
head.Active=true
local ring=box(head,"Sight",17,15,14,14,nil,8)
border(ring,red,2)
box(head,"Dot",22,20,4,4,red,2)
for _,a in ipairs({{23,11,2,6},{23,27,2,6},{13,21,6,2},{29,21,6,2}}) do
    box(head,"Tick",a[1],a[2],a[3],a[4],red)
end
label(head,"IBIS",44,0,38,44,16,white,true)
label(head,"HUB",82,0,46,44,16,red,true)
local stop=box(panel,"Stop",146,7,70,30,rgb(196,24,46),7,true)
label(stop,"STOP",0,0,70,30,12,white,true,center)
local minimize=box(panel,"Minimize",220,2,40,40,nil,nil,true)
box(minimize,"Minus",14,19,12,2,muted,1)
local plus=box(minimize,"Plus",19,14,2,12,muted,1)
local body=box(panel,"Body",0,44,264,236,nil)
local target=box(body,"Target",13,0,238,38,tile,8,true)
local edge=border(target,line)
label(target,"Target",12,0,53,38,13,white,true)
local value=label(target,"Más cercano",68,0,139,38,12,muted,false,Enum.TextXAlignment.Right)
local arrow=box(target,"Arrow",215,14,12,10,nil)
box(arrow,"L",0,4,8,2,red,1).Rotation=45
box(arrow,"R",5,4,8,2,red,1).Rotation=-45
local list=make("ScrollingFrame",body,{
    Name="Players",Position=pt(13,44),Size=pt(238,0),CanvasSize=pt(0,0),
    ScrollBarThickness=3,ScrollBarImageColor3=red,ScrollingDirection=Enum.ScrollingDirection.Y,
    BackgroundColor3=tile,BorderSizePixel=0,ClipsDescendants=true
})
round(list,8)
local footer=box(body,"Controls",13,46,238,186,nil)
local reset=box(footer,"Reset Target",0,0,238,34,rgb(39,18,23),8,true)
border(reset,rgb(106,34,45))
label(reset,"Reset Target",0,0,238,34,13,rgb(255,101,114),true,center)
local function switch(name,y)
    local button=box(footer,name,0,y,238,38,nil,nil,true)
    label(button,name,3,0,135,38,13,white,true)
    local state=label(button,"OFF",142,0,45,38,12,muted,true,Enum.TextXAlignment.Right)
    local track=box(button,"Switch",196,8,40,22,line,11)
    local dot=box(track,"Knob",3,3,16,16,white,8)
    return button,function(on)
        state.Text=on and "ON" or "OFF"
        state.TextColor3=on and red or muted
        track.BackgroundColor3=on and red or line
        dot.Position=pt(on and 21 or 3,3)
    end
end
local rageButton,showRage=switch("Ragebot",39)
local toggle,showAuto=switch("Auto TP",79)
local manual=box(footer,"TP Behind",0,122,238,36,rgb(216,24,46),8,true)
label(manual,"TP BEHIND",0,0,238,36,13,white,true,center)
local status=label(footer,"",0,159,238,26,12,muted,false,center)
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
    local height=mini and 44 or 282+extra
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
    value.Text=chosen=="dummy" and "IbisDummy" or (chosen and "@"..chosen.Name or "Más cercano")
    value.TextColor3=chosen and white or muted
    showAuto(auto)
    showRage(rage)
    stop.Visible=rage or auto
    status.Text=message
end
local function halt(message,clear)
    version=version+1
    rage,auto,expanded=false,false,false
    if clear then chosen=nil end
    sync(message)
    layout()
end
local function populate(leaving)
    for _,row in ipairs(items) do row:Destroy() end
    items={}
    local function add(p,name,icon)
        local selected=p==chosen
        local row=box(list,"Option",3,#items*34+1,231,32,selected and rgb(65,23,31) or tile,6,true)
        local badge=box(row,"Badge",7,5,22,22,rgb(75,26,35),11)
        label(badge,icon,0,0,22,22,12,red,true,center)
        label(row,name,38,0,173,32,12,white,false)
        if selected then box(row,"Selected",214,13,6,6,red,3) end
        row.Activated:Connect(function()
            if p and p~="dummy" and p.Parent~=Players then return end
            chosen,expanded=p,false
            version=version+1
            sync(p and "Objetivo seleccionado." or "Selección automática.")
            layout()
        end)
        table.insert(items,row)
    end
    add(nil,"Más cercano","A")
    if Studio and workspace:FindFirstChild("IbisDummy") then add("dummy","IbisDummy","D") end
    local others={}
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=me and p~=leaving then table.insert(others,p) end
    end
    table.sort(others,function(a,b) return a.Name:lower()<b.Name:lower() end)
    for _,p in ipairs(others) do add(p,"@"..p.Name,p.Name:sub(1,1):upper()) end
    list.CanvasSize=pt(0,#items*34)
    layout()
end
target.Activated:Connect(function()
    expanded=not expanded
    if expanded then list.CanvasPosition=Vector2.new(0,0) populate() else layout() end
end)
reset.Activated:Connect(function() halt("Objetivo borrado.",true) end)
stop.Activated:Connect(function() halt("Automatismos detenidos.",false) end)
minimize.Activated:Connect(function()
    mini,expanded=not mini,false
    layout()
end)
local function request(mode)
    local id=chosen=="dummy" and "dummy" or (chosen and chosen.UserId)
    remote:FireServer(mode,id,version)
end
listen(remote.OnClientEvent,function(ticket,message)
    if ticket==version then sync(message) end
end)
local nextSend=0
rageButton.Activated:Connect(function()
    version=version+1
    rage,expanded=not rage,false
    sync(rage and "Rage activado." or "Rage desactivado.")
    layout()
end)
toggle.Activated:Connect(function()
    version=version+1
    auto,expanded=not auto,false
    sync(auto and "TP al reaparecer." or "Auto TP desactivado.")
    layout()
end)
manual.Activated:Connect(function()
    expanded=false
    layout()
    if rage then sync("Rage ya incluye TP.") return end
    if os.clock()<nextSend then sync("Espera un instante.") return end
    version=version+1
    nextSend=os.clock()+interval
    sync("Buscando objetivo…")
    request("tp")
end)
listen(me.CharacterRemoving,function()
    version=version+1
    rage=false
    sync(auto and "TP al reaparecer." or "Rage detenido al morir.")
end)
listen(me.CharacterAdded,function(character)
    if not auto then return end
    local ticket=version
    task.delay(DELAY,function()
        if gui.Parent and version==ticket and auto and not rage and me.Character==character then
            nextSend=os.clock()+interval
            request("tp")
        end
    end)
end)
listen(Players.PlayerAdded,function() if expanded then populate() end end)
listen(Players.PlayerRemoving,function(p)
    if chosen==p then halt("El jugador ha salido.",true)
    elseif expanded then populate(p) end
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
sync("Elige un rival o activa Rage.")
layout()
-- Una petición por golpe. STOP corta los siguientes envíos incluso minimizado.
listen(game:GetService("RunService").Heartbeat,function()
    if not rage or not gui.Enabled or not gui.Parent then return end
    local now=os.clock()
    if now>=nextSend then
        nextSend=now+interval
        request("rage")
    end
end)
]==]
s.Parent=server
c.Parent=client
print("IBIS HUB listo. Inicia la prueba con dos jugadores o usa un rig IbisDummy.")
end
