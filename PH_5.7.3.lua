-- IBIS HUB | RAGE V3 | Instalador para la barra de comandos de Roblox Studio
-- 1. Detén la partida y pega TODO el archivo en Command Bar, en modo edición.
-- 2. Prueba con dos jugadores o añade en Workspace un rig llamado IbisDummy.
-- 3. En una experiencia publicada solo el propietario individual y ADMINS tienen acceso.
-- Si usas otro panel IbisTarget, desactiva su LocalScript para evitar duplicados.
-- Si ya tenías otra versión, se guarda en ServerStorage. Revisa ADMINS si personalizaste los permisos.
-- Para desinstalar, elimina los dos scripts creados. No se descargan dependencias.
do
local run=game:GetService("RunService")
assert(run:IsStudio() and not run:IsRunning(),"Ejecuta el instalador en Studio, con la prueba detenida.")
local server=game:GetService("ServerScriptService")
local client=game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local oldS=server:FindFirstChild("IbisRageServer")
local oldC=client:FindFirstChild("IbisRageClient")
local storage=game:GetService("ServerStorage")
assert(not game:GetService("ReplicatedStorage"):FindFirstChild("IbisRageAction"),"Existe un objeto IbisRageAction. Revisa el juego.")
if oldS or oldC then
    assert(oldS and oldC and oldS:IsA("Script") and oldC:IsA("LocalScript")
        and oldS.Source:find("IBIS HUB | Servidor",1,true)
        and oldC.Source:find("IBIS HUB | Interfaz",1,true),
        "Hay otros scripts con estos nombres. No se ha modificado nada.")

end
local s=Instance.new("Script")
local c=Instance.new("LocalScript")
s.Name="IbisRageServer"
c.Name="IbisRageClient"
s.Source=[==[
-- IBIS HUB | Servidor. Ajusta estos valores para tu experiencia.
local DAMAGE = 20
local COOLDOWN = 0.50 -- segundos entre golpes, independiente del movimiento
local STEP = 0.040 -- seguimiento, 40 ms
local NEAR = 1
local RADIUS = 3
local LIFT = 1.25
local PERIOD = 0.5 -- segundos por vuelta
local run = game:GetService("RunService")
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
local nextAction, sessions, gates = {}, {}, {}
local function allowed(p)
    return Studio or ADMINS[p.UserId] == true
        or (game.CreatorType == Enum.CreatorType.User and game.CreatorId == p.UserId)
end
local readyAt={}
local function init(p)
    local seen=p.Character~=nil
    p.CharacterAdded:Connect(function()
        if seen then readyAt[p]=os.clock()+1.5 end
        seen=true
    end)
    p.CharacterRemoving:Connect(function()
        seen=true
        readyAt[p]=math.huge
    end)
    p:SetAttribute("IbisRageEnabled", allowed(p))
end
Players.PlayerAdded:Connect(init)
for _, p in ipairs(Players:GetPlayers()) do init(p) end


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

-- El anclaje es temporal. Se restaura incluso si se pierde el cliente.
local function release(state)
    if not state or not state.saved then return end
    local saved = state.saved
    state.saved = nil
    for part,collidable in pairs(saved.parts) do
        if part.Parent then part.CanCollide=collidable end
    end
    if saved.h.Parent then
        saved.h.AutoRotate=saved.rotate
        saved.h.EvaluateStateMachine=saved.machine
    end
    if saved.root.Parent then
        saved.root.AssemblyLinearVelocity=Vector3.zero
        saved.root.AssemblyAngularVelocity=Vector3.zero
        saved.root.Anchored=saved.anchored
    end
end
local function finish(p)
    local state=sessions[p]
    sessions[p]=nil
    release(state)
end
Players.PlayerRemoving:Connect(function(p)
    finish(p)
    nextAction[p],gates[p],readyAt[p]=nil,nil,nil
end)

local function hold(state,char,root,h)
    if state.saved then return end
    local saved={root=root,h=h,rotate=h.AutoRotate,machine=h.EvaluateStateMachine,
        anchored=root.Anchored,parts={}}
    state.saved=saved
    root.Anchored=true
    h.AutoRotate=false
    h.EvaluateStateMachine=false
    for _,part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            saved.parts[part]=true
            part.CanCollide=false
        end
    end
end

local function targets(p,selected,char,root,range)
    local options = {}
    local reason = "Sin rivales al alcance."
    local function consider(model, name)
        if not model or model == char then return end
        local eroot, eh = alive(model)
        if not eroot then reason="Objetivo no disponible." return end
        if model:FindFirstChildOfClass("ForceField") then reason="Objetivo protegido." return end
        local d = (eroot.Position-root.Position).Magnitude
        if d <= range then
            table.insert(options,{model=model,root=eroot,h=eh,d=d,name=name})
        else reason="Fuera de alcance ("..range..")." end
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
    return options,reason
end

local function flight(state, char,root,o,now)
    local target=o.root.Position
    local look=o.root.CFrame.LookVector
    local flat=Vector3.new(look.X,0,look.Z)
    if flat.Magnitude<0.01 then return nil,"Objetivo inclinado." end
    local back=flat.Unit * -1
    local pos=target + back*NEAR
    local head=o.model:FindFirstChild("Head")
    if not head or not head:IsA("BasePart") then return nil,"Falta la cabeza del rival." end
    if state.mode=="orbit" then
        local first=state.enemy~=o.model
        local base=first and back or state.back
        local t=first and 0 or now-state.start
        local a=2*math.pi*t/PERIOD
        local side=Vector3.new(base.Z,0,-base.X)
        local offset=base*math.cos(a)+side*math.sin(a)
        pos=target+offset*RADIUS+Vector3.new(0,LIFT*math.min(1,t/0.25),0)
    end
    local cast=RaycastParams.new()
    cast.FilterType=Enum.RaycastFilterType.Exclude
    cast.FilterDescendantsInstances={char,o.model}
    cast.RespectCanCollide=true
    local from=root.Position
    local function blocked(a,b)
        return (b-a).Magnitude>0.001 and workspace:Raycast(a,b-a,cast)
    end
    if blocked(from,target) or blocked(target,pos) or blocked(from,pos) then
        return nil,"Paso bloqueado."
    end
    if blocked(pos+Vector3.new(0,1.5,0),head.Position) then
        return nil,"Cabeza fuera de vista."
    end
    local cf=CFrame.lookAt(pos,Vector3.new(target.X,pos.Y,target.Z))
    local box=OverlapParams.new()
    box.FilterType=Enum.RaycastFilterType.Exclude
    box.FilterDescendantsInstances={char,o.model}
    box.RespectCanCollide=true
    box.MaxParts=1
    local size=Vector3.new(math.max(2,root.Size.X),3.6,1.5)
    if #workspace:GetPartBoundsInBox(cf,size,box)>0 then return nil,"Sin espacio." end
    if state.enemy~=o.model then
        state.start,state.back,state.enemy=now,back,o.model
    end
    return cf
end

local function move(char,root,cf)
    char:PivotTo(cf * root.CFrame:ToObjectSpace(char:GetPivot()))
    root.AssemblyLinearVelocity=Vector3.zero
    root.AssemblyAngularVelocity=Vector3.zero
end

local function send(p,state,msg,model,now)
    if state.lastMsg~=msg or state.lastModel~=model or now>=state.report then
        remote:FireClient(p,state.ticket,msg,model,false,state.start,state.back)
        state.lastMsg,state.lastModel,state.report=msg,model,now+0.4
    end
end
local function pause(p,state,msg,now)
    release(state)
    state.enemy=nil
    state.retry=now+0.20
    send(p,state,msg,nil,now)
end
local function update(p,state,now)
    local char=p.Character
    local root,h=alive(char)
    if char~=state.char or not root then
        finish(p)
        remote:FireClient(p,state.ticket,"Esperando a reaparecer…",nil,"spawn")
        return
    end
    if h.Sit or h.PlatformStand or
        (root.Anchored and not state.saved) or
        (state.saved and (root~=state.saved.root or h~=state.saved.h)) then
        finish(p)
        remote:FireClient(p,state.ticket,"Movimiento detenido.",nil,true)
        return
    end
    if now<state.retry then return end
    -- Al reaparecer se permite el movimiento, pero el escudo impide atacar.
    local protected=char:FindFirstChildOfClass("ForceField")~=nil
    local options,reason=targets(p,state.selected,char,root,state.range)
    -- Mantener el rival elegido durante la vuelta, sin saltar entre jugadores.
    for i,o in ipairs(options) do
        if state.enemy==o.model then options[1],options[i]=o,options[1] break end
    end
    for _,o in ipairs(options) do
        local cf,why=flight(state,char,root,o,workspace:GetServerTimeNow())
        if cf then
            hold(state,char,root,h)
            move(char,root,cf)
            if not protected and now>=(nextAction[p] or 0) and (root.Position-o.root.Position).Magnitude<=RADIUS+1 then
                nextAction[p]=now+COOLDOWN
                o.h:TakeDamage(DAMAGE)
            end
            if o.h.Health<=0 then
                pause(p,state,"KO · "..o.name,now)
            elseif protected then
                send(p,state,"Escudo activo · sin daño",o.model,now)
            else
                send(p,state,o.name.." · "..math.ceil(o.h.Health).." HP",o.model,now)
            end
            return
        end
        reason=why
    end
    pause(p,state,#options==0 and not state.selected and "Buscando rival…" or reason,now)
end

local function tp(p,selected)
    local char=p.Character
    local root,h=alive(char)
    if not root or root.Anchored or h.Sit or h.PlatformStand then return "Espera a poder moverte." end
    local options,reason=targets(p,selected,char,root,RANGE)
    for _,o in ipairs(options) do
        local cf,why=destination(char,root,h,o.model,o.root)
        if cf then move(char,root,cf) return "TP detrás de "..o.name end
        reason=why
    end
    return reason
end

remote.OnServerEvent:Connect(function(p,mode,selected,ticket,avatar,range)
    if mode=="stop" then finish(p) return end
    if not allowed(p) or type(ticket)~="number" then return end
    if selected~=nil and type(selected)~="number" and not (Studio and selected=="dummy") then return end
    local now=os.clock()
    if avatar~=p.Character or not avatar or now<(readyAt[p] or 0) then return end
    if type(range)~="number" or range~=range then range=RANGE end
    range=math.clamp(math.floor(range),10,RANGE)
    if mode=="tp" then
        if sessions[p] or now<(gates[p] or 0) then return end
        gates[p]=now+COOLDOWN
        remote:FireClient(p,ticket,tp(p,selected))
        return
    end
    if mode~="follow" and mode~="orbit" then return end
    local state=sessions[p]
    if not state or state.ticket~=ticket or state.mode~=mode or state.selected~=selected then
        finish(p)
        state={char=p.Character,mode=mode,selected=selected,ticket=ticket,report=0,retry=0,due=nil}
        sessions[p]=state
    end
    state.range=range
    state.expires=now+1.1
end)
run.Heartbeat:Connect(function()
    local now=os.clock()
    for p,state in pairs(sessions) do
        if now>=state.expires or p.Parent~=Players or not allowed(p) then
            finish(p)
        elseif not state.due or now>=state.due then
            -- Compensa la fracción de fotograma sin repetir varios movimientos de golpe.
            if state.mode=="orbit" then state.due=now
            else
                local nextDue=(state.due or now)+STEP
                state.due=nextDue>now and nextDue or now+STEP
            end
            local ok,err=pcall(update,p,state,now)
            if not ok then
                finish(p)
                warn("IbisRageServer",err)
                remote:FireClient(p,state.ticket,"Error de movimiento.",nil,true)
            end
        end
    end
end)
script.Destroying:Connect(function() for p in pairs(sessions) do finish(p) end end)
remote:SetAttribute("Interval",COOLDOWN)
remote:SetAttribute("Period",PERIOD)
remote:SetAttribute("Radius",RADIUS)
remote:SetAttribute("Lift",LIFT)
remote.Parent=Replicated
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
do
    local deadline = os.clock() + 12
    while me:GetAttribute("IbisRageEnabled") == nil and os.clock() < deadline do
        task.wait(0.1)
    end
    if me:GetAttribute("IbisRageEnabled") ~= true then
        warn("El servidor no ha confirmado el permiso.")
        return
    end
end
local interval = remote:GetAttribute("Interval") or 0.5
local DELAY = 1.5
local chosen,auto,expanded,mini,rage=nil,false,false,false,false
local version,connections=0,{}
local previous=playerGui:FindFirstChild("IbisTarget")
if previous then previous:Destroy() end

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
local run=game:GetService("RunService")
local mode="follow"
local period=remote:GetAttribute("Period") or 0.5
local radius=remote:GetAttribute("Radius") or 3
local lift=remote:GetAttribute("Lift") or 1.25
local orbitStart,orbitBack
local range=80
local seenCharacter=me.Character~=nil
local waiting=false
local untilTime=0
local pendingTP=false
local function ready()
    local char=me.Character
    local h=char and char:FindFirstChildOfClass("Humanoid")
    return char and h and h.Health>0 and char:FindFirstChild("Head") and char:FindFirstChild("HumanoidRootPart")
end
local nextSend=0
local nextControl=0
local focus,camState,validUntil=nil,nil,0
local sight=make("ScreenGui",playerGui,{
    Name="IbisOrbitSight",ResetOnSpawn=false,Enabled=false,DisplayOrder=19,
    ScreenInsets=Enum.ScreenInsets.None
})
local point=box(sight,"Center",0,0,6,6,white,3)
point.AnchorPoint=Vector2.new(0.5,0.5)
point.Position=UDim2.fromScale(0.5,0.5)
border(point,red,2)
local function restore()
    sight.Enabled=false
    local old=camState
    if not old then return end
    camState=nil
    if old.connection then old.connection:Disconnect() end
    for part,v in pairs(old.parts) do
        if part.Parent then part.LocalTransparencyModifier=v end
    end
    local camera=old.camera
    if camera.Parent and camera.CameraType==Enum.CameraType.Scriptable then
        camera.CFrame=old.cf
        camera.Focus=old.focus
        camera.CameraType=old.kind
    end
end
local function resetView()
    focus=nil
    restore()
end
local function render()
    local cam=workspace.CurrentCamera
    local char=me.Character
    local eye=char and char:FindFirstChild("Head")
    local head=focus and focus:FindFirstChild("Head")
    local victim=focus and focus:FindFirstChildOfClass("Humanoid")
    if not rage or waiting or not gui.Enabled or not gui.Parent or not cam or
       os.clock()>validUntil or not eye or not head or not victim or victim.Health<=0 or
       not focus:IsDescendantOf(workspace) or not head:IsA("BasePart") then
        if camState then restore() end
        return
    end
    local delta=head.Position-eye.Position
    if delta.Magnitude<0.1 or delta.Magnitude>9 then restore() return end
    if camState and (camState.camera~=cam or camState.char~=char) then restore() end
    if not camState then
        local saved={camera=cam,kind=cam.CameraType,cf=cam.CFrame,focus=cam.Focus,parts={},char=char}
        camState=saved
        local function hide(part)
            if part:IsA("BasePart") and saved.parts[part]==nil then
                saved.parts[part]=part.LocalTransparencyModifier
                part.LocalTransparencyModifier=1
            end
        end
        for _,part in ipairs(char:GetDescendants()) do hide(part) end
        saved.connection=char.DescendantAdded:Connect(hide)
        cam.CameraType=Enum.CameraType.Scriptable
        sight.Enabled=true
    end
    -- La fase comparte reloj con el servidor para mantener el giro entre actualizaciones.
    local origin=eye.Position
    local pivot=focus:FindFirstChild("HumanoidRootPart")
    if mode=="orbit" and orbitBack and orbitStart and pivot then
        local t=math.max(0,workspace:GetServerTimeNow()-orbitStart)
        local a=2*math.pi*t/period
        local side=Vector3.new(orbitBack.Z,0,-orbitBack.X)
        origin=pivot.Position+(orbitBack*math.cos(a)+side*math.sin(a))*radius
            +Vector3.new(0,1.5+lift*math.min(1,t/0.25),0)
    end
    cam.CFrame=CFrame.lookAt(origin,head.Position)
    cam.Focus=CFrame.new(head.Position)
end
local renderName="IbisOrbitCamera"
run:BindToRenderStep(renderName,Enum.RenderPriority.Camera.Value+1,render)
local function request(action)
    local id=chosen=="dummy" and "dummy" or (chosen and chosen.UserId)
    remote:FireServer(action,id,version,me.Character,range)
end
local function cancel()
    resetView()
    if remote.Parent then remote:FireServer("stop") end
end
local function refresh()
    version=version+1
    resetView()
    if rage and not waiting and ready() then
        nextControl=os.clock()+0.25
        request(mode)
    else
        cancel()
    end
end
listen(gui:GetPropertyChangedSignal("Enabled"),function()
    if not gui.Enabled then cancel() end
end)
gui.Destroying:Connect(function()
    run:UnbindFromRenderStep(renderName)
    cancel()
    sight:Destroy()
end)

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
label(head,"·  Interface",50,0,72,40,12,muted,false)
local tag=box(head,"Version",126,10,31,20,rgb(34,20,32),5)
label(tag,"V3",0,0,31,20,11,red,true,center)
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
title(left,"Combate","Ragebot")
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
local rageButton,showRage=check(left,"Ragebot","Activar Ragebot",41)
local toggle,showAuto=check(respawn,"Auto TP","Auto TP sin Rage",40)
local help=label(respawn,"",14,68,231,24,11,muted,false)
label(left,"Objetivo",14,75,137,19,11,muted,false)
local reset=box(left,"Reset Target",151,70,94,27,nil,nil,true)
label(reset,"Reset Target",0,0,94,27,11,red,false,right)
local target=box(left,"Target",14,99,231,32,field,5,true)
local edge=border(target,line)
local value=label(target,"",10,0,189,32,12,white,false)
local arrow=box(target,"Arrow",208,11,12,10,nil)
box(arrow,"L",0,4,7,2,muted,1).Rotation=45
box(arrow,"R",4,4,7,2,muted,1).Rotation=-45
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
slider(left,"Alcance de Rage",143,10,80,80," studs",function(v) range=v end)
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
local manual=box(left,"TP Behind",14,198,231,32,field,5,true)
border(manual,line)
label(manual,"TP Behind",0,0,231,32,12,white,true,center)
label(left,"Solo enemigos visibles",14,231,231,25,11,muted,false,center)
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
local list=make("ScrollingFrame",left,{
    Name="Players",Position=pt(14,134),Size=pt(231,117),CanvasSize=pt(0,0),
    ScrollBarThickness=3,ScrollBarImageColor3=red,ScrollingDirection=Enum.ScrollingDirection.Y,
    BackgroundColor3=field,BorderSizePixel=0,ClipsDescendants=true,ZIndex=5,Active=true
})
round(list,5)
border(list,line)
local items={}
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
    list.Visible=expanded
    panel.Size=pt(w,h)
    edge.Color=expanded and red or line
    arrow.Rotation=expanded and 180 or 0
    if v.X>8 and v.Y>8 then
        scale.Scale=math.min(1,(v.X-8)/w,(v.Y-8)/h)
        move(panel.Position.X.Offset,panel.Position.Y.Offset)
    end
end
local function sync(message)
    value.Text=chosen=="dummy" and "IbisDummy" or (chosen and "@"..chosen.Name or "Más cercano")
    showAuto(auto)
    showRage(rage)
    stop.Visible=rage or auto
    local orbit=mode=="orbit"
    followButton.BackgroundTransparency=orbit and 1 or 0
    orbitButton.BackgroundTransparency=orbit and 0 or 1
    followText.TextColor3=orbit and muted or white
    orbitText.TextColor3=orbit and white or muted
    description.Text=orbit and "Órbita continua   ·   0,5 s por vuelta" or "Seguimiento   ·   cada 40 ms"
    distance.Text=orbit and "3 studs" or "1 stud"
    help.Text=rage and "Rage retoma el modo elegido." or (auto and "Un TP después de reaparecer." or "Activa Rage para repetir el modo.")
    led.BackgroundColor3=waiting and (rage or auto) and red or (rage and rgb(90,198,145) or muted)
    if message then status.Text=message end
    count.Text=mode=="orbit" and "2 vueltas/s" or "25 ajustes/s"
end
local function halt(message,clear)
    version=version+1
    rage,auto,expanded,pendingTP=false,false,false,false
    cancel()
    if clear then chosen=nil end
    sync(message)
    layout()
end
local function populate(leaving)
    for _,row in ipairs(items) do row:Destroy() end
    items={}
    local function add(p,name,icon)
        local selected=p==chosen
        local row=box(list,"Option",3,#items*34+1,222,32,selected and rgb(50,27,42) or field,6,true)
        local badge=box(row,"Badge",7,5,22,22,chip,11)
        label(badge,icon,0,0,22,22,12,red,true,center)
        label(row,name,38,0,173,32,12,white,false)
        if selected then box(row,"Selected",208,13,6,6,red,3) end
        row.Activated:Connect(function()
            if p and p~="dummy" and p.Parent~=Players then return end
            chosen,expanded=p,false
            refresh()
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
listen(remote.OnClientEvent,function(ticket,message,model,ended,start,back)
    if ticket~=version or waiting then return end
    if ended then
        version=version+1
        cancel()
        if ended~="spawn" then rage=false end
    elseif rage and model then
        focus,orbitStart,orbitBack=model,start,back
        validUntil=os.clock()+1.1
    else
        resetView()
    end
    sync(message)
end)
local function selectMode(name)
    if mode~=name then
        mode=name
        if rage then refresh() end
    end
    expanded=false
    sync(name=="follow" and "Detrás · 1 stud / 40 ms" or "Órbita · 3 studs / 0,5 s")
    layout()
end
followButton.Activated:Connect(function() selectMode("follow") end)
orbitButton.Activated:Connect(function() selectMode("orbit") end)
rageButton.Activated:Connect(function()
    rage,expanded=not rage,false
    if rage then pendingTP=false end
    refresh()
    sync(rage and "Rage activado." or "Rage desactivado.")
    layout()
end)
toggle.Activated:Connect(function()
    auto,expanded=not auto,false
    pendingTP=auto and waiting and not rage
    sync(auto and "Auto TP al reaparecer sin Rage." or "Auto TP desactivado.")
    layout()
end)
manual.Activated:Connect(function()
    expanded=false
    layout()
    if waiting or not ready() then sync("Espera a reaparecer.") return end
    if rage then sync("Rage ya incluye TP.") return end
    if os.clock()<nextSend then sync("Espera un instante.") return end
    version=version+1
    nextSend=os.clock()+interval
    sync("Buscando objetivo…")
    request("tp")
end)
-- Un único contador para el avatar actual. STOP borra las acciones pendientes.
listen(me.CharacterRemoving,function()
    version=version+1
    seenCharacter=true
    waiting,untilTime,pendingTP=true,math.huge,false
    cancel()
    sync("Esperando a reaparecer…")
end)
listen(me.CharacterAdded,function()
    local respawned=seenCharacter
    seenCharacter=true
    if not respawned then return end
    version=version+1
    cancel()
    waiting,untilTime,pendingTP=true,os.clock()+DELAY,auto and not rage
    sync("Reaparición · 1,5 s")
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
listen(run.Heartbeat,function()
    if not gui.Parent then return end
    local now=os.clock()
    if waiting then
        if untilTime==math.huge then return end
        if now<untilTime or not ready() then
            if rage or pendingTP then
                status.Text=now<untilTime and ("Reanudando en "..string.format("%.1f",untilTime-now):gsub("%.",",").." s") or "Cargando personaje…"
            end
            return
        end
        waiting=false
        nextControl=0
        local once=pendingTP and auto and not rage
        pendingTP=false
        sync(rage and "Retomando el modo…" or "Personaje listo.")
        if once and gui.Enabled then
            nextSend=now+interval
            request("tp")
        end
    end
    if not rage or not gui.Enabled or not ready() then return end
    if now>=nextControl then
        nextControl=now+0.25
        request(mode)
    end
end)
]==]
if oldS then
    local backup=Instance.new("Folder")
    local name,index="IbisRage_Backup",1
    while storage:FindFirstChild(name) do
        index=index+1
        name="IbisRage_Backup_"..index
    end
    backup.Name=name
    backup.Parent=storage
    oldS.Parent=backup
    oldC.Parent=backup
    print("Copia en ServerStorage > "..name..". Revisa ADMINS si usabas una lista personalizada.")
end
s.Parent=server
c.Parent=client
print("IBIS HUB listo. Inicia la prueba con dos jugadores o usa un rig IbisDummy.")
end
