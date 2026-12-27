-- IBIS HUB V8 - UN SOLO SCRIPT
-- Base: RIVALS PRIVATE V7 + AutoShot, miras, TP Behind, RightShift
-- NOTA: Funciones de disparo avanzadas requieren el sistema de armas de tu propio juego.
-- No garantiza cambios de daño, teletransporte ni disparos en RIVALS original.

local Players = game:GetService('Players')
local RunService = game:GetService('RunService')
local UIS = game:GetService('UserInputService')
local RS = game:GetService('ReplicatedStorage')
local me = Players.LocalPlayer
local pg = me:WaitForChild('PlayerGui')

if type(_G.RivalsV3Cleanup) == 'function' then pcall(_G.RivalsV3Cleanup) end
if type(_G.RivalsV6Cleanup) == 'function' then pcall(_G.RivalsV6Cleanup) end
if type(_G.IBISHubCleanup) == 'function' then pcall(_G.IBISHubCleanup) end
local oldGui = pg:FindFirstChild('IBISHubV8') or pg:FindFirstChild('RivalsPrivateV6')
if oldGui then oldGui:Destroy() end

local active, lastShot, lastTriggerShot, espClock = true, 0, 0, 0
local connections, espObjects = {}, {}
local chosen, flyA, flyV = nil, nil, nil
local S = {
  Aimbot=false, ESP=false, SilentAim=false, TargetLock=false,
  Fly=false, NoClip=false, AutoFire=false, AutoShot=false,
  Ragebot=false, AutoTP=false, ShowFOV=true,
  FOV=150, FlySpeed=70, Smoothness=0.35
}
local gunCooldown = {Pistol=0.25, AK47=0.10, Sniper=1.4}
local folder = RS:FindFirstChild('RP_Remotes')
local shoot = folder and folder:FindFirstChild('Shoot')
local adminShot = folder and folder:FindFirstChild('AdminShot')
local function camera() return workspace.CurrentCamera end
local function alive(p)
  if not p or p == me then return false end
  local c=p.Character
  local hum=c and c:FindFirstChildOfClass('Humanoid')
  return hum and hum.Health > 0 and c:FindFirstChild('Head') ~= nil
end
local function insideFOV(p)
  if not alive(p) then return false end
  local cam=camera()
  if not cam then return false end
  local pt, visible=cam:WorldToViewportPoint(p.Character.Head.Position)
  if not visible or pt.Z <= 0 then return false end
  local center=cam.ViewportSize/2
  return (Vector2.new(pt.X,pt.Y)-center).Magnitude <= S.FOV
end
local function targetInCircle()
  if S.TargetLock then
    return insideFOV(chosen) and chosen or nil
  end
  local cam=camera()
  if not cam then return nil end
  local center=cam.ViewportSize/2
  local closest, nearest=nil,S.FOV
  for _,p in ipairs(Players:GetPlayers()) do
    if alive(p) then
      local pt,visible=cam:WorldToViewportPoint(p.Character.Head.Position)
      if visible and pt.Z > 0 then
        local distance=(Vector2.new(pt.X,pt.Y)-center).Magnitude
        if distance < nearest then closest,nearest=p,distance end
      end
    end
  end
  return closest
end
local function lineOfSight(p,origin)
  if not alive(p) then return false end
  local myChar=me.Character
  local delta=p.Character.Head.Position-origin
  if delta.Magnitude < .01 then return false end
  local params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances=myChar and {myChar} or {}
  local hit=workspace:Raycast(origin,delta,params)
  return not hit or hit.Instance:IsDescendantOf(p.Character)
end
-- Para integrar con tus propias armas que calculan la direccion antes de disparar:
local function shotDirection(origin,direction)
  if not (S.Ragebot or S.SilentAim) then return direction end
  local p=targetInCircle()
  if not p or typeof(origin) ~= 'Vector3' or typeof(direction) ~= 'Vector3' then return direction end
  if not lineOfSight(p,origin) then return direction end
  local delta=p.Character.Head.Position-origin
  return delta.Unit * direction.Magnitude
end
_G.IBISHubShotDirection=shotDirection

-- UI
local gui=Instance.new('ScreenGui')
gui.Name='IBISHubV8';gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true
gui.Parent=pg
local ring=Instance.new('Frame')
ring.Name='FOVCircle';ring.AnchorPoint=Vector2.new(.5,.5)
ring.Position=UDim2.fromScale(.5,.5);ring.BackgroundTransparency=1
ring.Parent=gui
Instance.new('UICorner',ring).CornerRadius=UDim.new(1,0)
local ringStroke=Instance.new('UIStroke',ring)
ringStroke.Thickness=2;ringStroke.Color=Color3.fromRGB(255,70,95)
ringStroke.Transparency=.1
local function updateRing()
  ring.Size=UDim2.fromOffset(S.FOV*2,S.FOV*2)
  ring.Visible=S.ShowFOV
end
updateRing()

local panel=Instance.new('Frame',gui)
panel.Name='Menu';panel.Size=UDim2.fromOffset(286,510)
panel.Position=UDim2.new(.05,0,.13,0)
panel.BackgroundColor3=Color3.fromRGB(19,19,28)
panel.Active=true
Instance.new('UICorner',panel).CornerRadius=UDim.new(0,12)
local border=Instance.new('UIStroke',panel)
border.Color=Color3.fromRGB(255,55,90);border.Thickness=2
local title=Instance.new('TextLabel',panel)
title.Size=UDim2.new(1,-46,0,44);title.BackgroundTransparency=1
title.Text='IBIS HUB V3.4';title.TextSize=22
title.TextColor3=Color3.fromRGB(255,45,85)
title.Font=Enum.Font.GothamBlack;title.Active=true
title.TextXAlignment=Enum.TextXAlignment.Center

-- Cerrar solo la ventana, no las funciones activas
local closeButton=Instance.new('TextButton',panel)
closeButton.Name='CloseButton';closeButton.Size=UDim2.fromOffset(34,34)
closeButton.Position=UDim2.new(1,-39,0,5)
closeButton.BackgroundColor3=Color3.fromRGB(195,35,65)
closeButton.Text='X';closeButton.TextSize=18
closeButton.Font=Enum.Font.GothamBold
closeButton.TextColor3=Color3.new(1,1,1)
Instance.new('UICorner',closeButton).CornerRadius=UDim.new(0,8)
table.insert(connections,closeButton.MouseButton1Click:Connect(function()
  panel.Visible=false
end))
table.insert(connections,UIS.InputBegan:Connect(function(input,processed)
  if not processed and input.KeyCode==Enum.KeyCode.RightShift then
    panel.Visible=not panel.Visible
  end
end))

local scroll=Instance.new('ScrollingFrame',panel)
scroll.Position=UDim2.fromOffset(9,48)
scroll.Size=UDim2.new(1,-18,1,-57)
scroll.BackgroundTransparency=1;scroll.ScrollBarThickness=4
scroll.CanvasSize=UDim2.fromOffset(0,0)
scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
local lay=Instance.new('UIListLayout',scroll)
lay.Padding=UDim.new(0,6)

local function btn(label,fn)
  local b=Instance.new('TextButton',scroll)
  b.Size=UDim2.new(1,-7,0,34)
  b.Text=label;b.Font=Enum.Font.GothamBold;b.TextSize=13
  b.TextColor3=Color3.new(1,1,1)
  b.BackgroundColor3=Color3.fromRGB(44,44,57)
  Instance.new('UICorner',b).CornerRadius=UDim.new(0,7)
  table.insert(connections,b.MouseButton1Click:Connect(function() fn(b) end))
  return b
end
local function toggle(label,key)
  local b=btn(label..' : OFF',function(self)
    S[key]=not S[key]
    self.Text=label .. (S[key] and ' : ON' or ' : OFF')
    self.BackgroundColor3=S[key] and Color3.fromRGB(158,39,73) or Color3.fromRGB(44,44,57)
    if key=='ShowFOV' then updateRing() end
  end)
  return b
end
local status=Instance.new('TextLabel',scroll)
status.Size=UDim2.new(1,-6,0,42)
status.BackgroundTransparency=1;status.TextWrapped=true
status.Font=Enum.Font.Gotham;status.TextSize=11
status.TextColor3=Color3.fromRGB(255,200,150)
status.Text='Las funciones de disparo requieren armas compatibles de tu juego.'

toggle('AIMBOT','Aimbot')
toggle('ESP','ESP')
toggle('SILENT AIM','SilentAim')
toggle('TARGET LOCK','TargetLock')
toggle('FLY','Fly')
toggle('NOCLIP','NoClip')
toggle('AUTO FIRE','AutoFire')
toggle('AUTO SHOT','AutoShot')
toggle('AUTO TP','AutoTP')
toggle('RAGEBOT HEADSHOT','Ragebot')
toggle('MOSTRAR FOV','ShowFOV')

-- MIRAS PREDEFINIDAS (son solo visuales)
local crosshair=Instance.new('Frame',gui)
crosshair.Name='Crosshair';crosshair.Size=UDim2.fromOffset(100,100)
crosshair.AnchorPoint=Vector2.new(.5,.5)
crosshair.Position=UDim2.fromScale(.5,.5)
crosshair.BackgroundTransparency=1
crosshair.ZIndex=4
local green=Color3.fromRGB(80,255,130)
local function crossLine(x,y,w,h,rounded)
  local part=Instance.new('Frame',crosshair)
  part.AnchorPoint=Vector2.new(.5,.5)
  part.Position=UDim2.new(.5,x,.5,y)
  part.Size=UDim2.fromOffset(w,h)
  part.BorderSizePixel=0;part.BackgroundColor3=green
  part.ZIndex=5
  if rounded then
    Instance.new('UICorner',part).CornerRadius=UDim.new(1,0)
  end
end
local function drawCrosshair(style)
  crosshair:ClearAllChildren()
  crosshair.Visible=(style~='OFF')
  if style=='PUNTO' then
    crossLine(0,0,6,6,true)
  elseif style=='CRUZ' or style=='TACTICA' then
    local d=(style=='TACTICA') and 18 or 15
    crossLine(0,-d,3,12)
    crossLine(0,d,3,12)
    crossLine(-d,0,12,3)
    crossLine(d,0,12,3)
    if style=='TACTICA' then crossLine(0,0,5,5,true) end
  elseif style=='CIRCULO' then
    local circle=Instance.new('Frame',crosshair)
    circle.AnchorPoint=Vector2.new(.5,.5)
    circle.Position=UDim2.fromScale(.5,.5)
    circle.Size=UDim2.fromOffset(35,35)
    circle.BackgroundTransparency=1
    Instance.new('UICorner',circle).CornerRadius=UDim.new(1,0)
    local outline=Instance.new('UIStroke',circle)
    outline.Color=green;outline.Thickness=2
    crossLine(0,0,4,4,true)
  end
end
for _,style in ipairs({'PUNTO','CRUZ','CIRCULO','TACTICA','OFF'}) do
  btn('MIRA: '..style,function() drawCrosshair(style) end)
end
drawCrosshair('CRUZ')

local radius=Instance.new('TextLabel',scroll)
radius.Size=UDim2.new(1,-6,0,27)
radius.BackgroundTransparency=1
radius.TextColor3=Color3.new(1,1,1)
radius.Font=Enum.Font.GothamBold
radius.TextSize=14
local function setRadius(num)
  S.FOV=math.clamp(math.floor(num),30,500)
  radius.Text='FOV: '.. S.FOV..' px (radio)'
  updateRing()
end
setRadius(S.FOV)
local radiusRow=Instance.new('Frame',scroll)
radiusRow.Size=UDim2.new(1,-7,0,38)
radiusRow.BackgroundTransparency=1
local function radiusButton(label,x,change)
  local b=Instance.new('TextButton',radiusRow)
  b.Size=UDim2.new(.48,0,1,0)
  b.Position=UDim2.new(x,0,0,0)
  b.Text=label;b.TextColor3=Color3.new(1,1,1)
  b.Font=Enum.Font.GothamBold;b.TextSize=14
  b.BackgroundColor3=Color3.fromRGB(63,45,78)
  Instance.new('UICorner',b).CornerRadius=UDim.new(0,7)
  table.insert(connections,b.MouseButton1Click:Connect(function() setRadius(S.FOV+change) end))
end
radiusButton('FOV -10',0,-20)
radiusButton('FOV +10',.52,20)
local radiusInput=Instance.new('TextBox',scroll)
radiusInput.Size=UDim2.new(1,-7,0,34)
radiusInput.BackgroundColor3=Color3.fromRGB(37,37,51)
radiusInput.TextColor3=Color3.new(1,1,1)
radiusInput.PlaceholderText='FOV exacto: 30 a 500'
radiusInput.Text='150';radiusInput.ClearTextOnFocus=false
radiusInput.Font=Enum.Font.Gotham;radiusInput.TextSize=14
Instance.new('UICorner',radiusInput).CornerRadius=UDim.new(0,7)
table.insert(connections,radiusInput.FocusLost:Connect(function()
  setRadius(tonumber(radiusInput.Text) or S.FOV)
  radiusInput.Text=tostring(S.FOV)
end))

local targetButton
targetButton=btn('TARGET: AUTO',function(self)
  local options={}
  for _,p in ipairs(Players:GetPlayers()) do
    if p~=me then table.insert(options,p) end
  end
  table.sort(options,function(a,b) return a.Name < b.Name end)
  if #options==0 then self.Text='TARGET: NO PLAYERS';chosen=nil;return end
  local index=0
  for i,p in ipairs(options) do if p==chosen then index=i;break end end
  chosen=options[index%#options+1]
  S.TargetLock=true
  self.Text='TARGET: '..chosen.DisplayName
end)
btn('TARGET: AUTO / RESET',function()
  chosen=nil;S.TargetLock=false;targetButton.Text='TARGET: AUTO'
end)
-- Teletransporte local detrás del jugador elegido en TARGET
-- El servidor puede revertirlo. No detecta el inicio exacto de una ronda.
local function teleportBehind()
  if not chosen or not alive(chosen) then
    status.Text='Elige un jugador con TARGET antes de usar TP BEHIND.'
    return
  end
  local mine=me.Character
  local enemyRoot=chosen.Character:FindFirstChild('HumanoidRootPart')
  local myRoot=mine and mine:FindFirstChild('HumanoidRootPart')
  if not mine or not enemyRoot or not myRoot then return end
  local destination=enemyRoot.CFrame*CFrame.new(0,0,4)
  mine:PivotTo(destination)
  status.Text='TP BEHIND solicitado (el servidor puede corregirlo).'
end
btn('TP BEHIND ENEMY',teleportBehind)
table.insert(connections,me.CharacterAdded:Connect(function()
  task.delay(1.5,function()
    if active and S.AutoTP then teleportBehind() end
  end)
end))

local flyButton=btn('FLY SPEED: 70',function(self)
  S.FlySpeed=S.FlySpeed+20
  if S.FlySpeed>300 then S.FlySpeed=20 end
  self.Text='FLY SPEED: '..S.FlySpeed
end)

-- Arrastrar panel desde el titulo (raton o tactil)
local dragging=false;local startPoint,startPos
local function pointerStart(input)
  if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
    dragging=true;startPoint=input.Position;startPos=panel.Position
  end
end
table.insert(connections,title.InputBegan:Connect(pointerStart))
table.insert(connections,UIS.InputChanged:Connect(function(input)
  if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
    local d=input.Position-startPoint
    panel.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
  end
end))
table.insert(connections,UIS.InputEnded:Connect(function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false end
end))

-- ESP
local function updateESP()
  for _,p in ipairs(Players:GetPlayers()) do
    if p~=me then
      local c=p.Character
      local h=espObjects[p]
      if h and h.Parent~=c then h:Destroy();espObjects[p]=nil end
      if S.ESP and c and not espObjects[p] then
        local esp=Instance.new('Highlight')
        esp.FillColor=Color3.fromRGB(255,60,100)
        esp.FillTransparency=.55
        esp.OutlineColor=Color3.new(1,1,1)
        esp.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
        esp.Parent=c;espObjects[p]=esp
      elseif not S.ESP and espObjects[p] then
        espObjects[p]:Destroy();espObjects[p]=nil
      end
    end
  end
  for p,h in pairs(espObjects) do
    if not p.Parent then h:Destroy();espObjects[p]=nil end
  end
end
-- Fly
local function stopFly()
  if flyV then flyV:Destroy();flyV=nil end
  if flyA then flyA:Destroy();flyA=nil end
end
local function flyStep()
  local c=me.Character
  local root=c and c:FindFirstChild('HumanoidRootPart')
  local hum=c and c:FindFirstChildOfClass('Humanoid')
  local cam=camera()
  if not (S.Fly and root and hum and cam) then stopFly();return end
  if not flyA or flyA.Parent~=root then
    stopFly()
    flyA=Instance.new('Attachment',root)
    flyV=Instance.new('LinearVelocity',root)
    flyV.Attachment0=flyA;flyV.MaxForce=1e9
    flyV.RelativeTo=Enum.ActuatorRelativeTo.World
  end
  local dir=hum.MoveDirection
  if UIS:IsKeyDown(Enum.KeyCode.Space) then dir+=Vector3.yAxis end
  if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir-=Vector3.yAxis end
  flyV.VectorVelocity=dir.Magnitude>0 and dir.Unit*S.FlySpeed or Vector3.zero
end

-- NOCLIP: solo afecta a las colisiones de tu personaje en el cliente.
-- El servidor del juego puede corregir tu posicion o rechazar el movimiento.
local savedCollisions = {}
local noclipCharacter = nil
local function restoreCollisions()
  for part, oldCanCollide in pairs(savedCollisions) do
    if part and part.Parent then
      pcall(function() part.CanCollide = oldCanCollide end)
    end
    savedCollisions[part] = nil
  end
  noclipCharacter = nil
end

table.insert(connections, RunService.Stepped:Connect(function()
  if not active then return end
  if not S.NoClip then
    if next(savedCollisions) then restoreCollisions() end
    return
  end
  local char = me.Character
  if char ~= noclipCharacter then
    restoreCollisions()
    noclipCharacter = char
  end
  if not char then return end
  for _, part in ipairs(char:GetDescendants()) do
    if part:IsA('BasePart') then
      if savedCollisions[part] == nil then
        savedCollisions[part] = part.CanCollide
      end
      part.CanCollide = false
    end
  end
end))

-- Hook opcional. Solo modifica las llamadas FireServer a RP_Remotes/Shoot
-- y requiere que el ejecutor admita hookmetamethod/getnamecallmethod.
local hookReady=false
local insideHook=false
if shoot and adminShot and type(hookmetamethod)=='function' and type(getnamecallmethod)=='function' then
  local oldNamecall
  local ok=pcall(function()
    oldNamecall=hookmetamethod(game,'__namecall',function(self,...)
      local method=getnamecallmethod()
      if active and not insideHook and self==shoot and method=='FireServer' and S.Ragebot then
        local args={...}
        if typeof(args[1])=='string' and typeof(args[2])=='Vector3' and typeof(args[3])=='Vector3' then
          local t=targetInCircle()
          if t and lineOfSight(t,args[2]) then
            insideHook=true
            local sent=pcall(function()
              adminShot:FireServer(args[1],args[2],args[3],t.UserId)
            end)
            insideHook=false
            if sent then return nil end
          end
        end
      end
      return oldNamecall(self,...)
    end)
  end)
  hookReady=ok
end

if hookReady then
  status.Text='Ragebot: conexion opcional con RP V2 (solo admins).'
else
  status.Text='Ragebot y Silent Aim requieren integracion con armas propias.'
end

local function autoFire(t)
  if not alive(t) then return end
  local c=me.Character
  local tool=c and c:FindFirstChildOfClass('Tool')
  if not tool or not gunCooldown[tool.Name] then return end
  local cam=camera()
  if not cam or not shoot or not shoot:IsA('RemoteEvent') then return end
  local now=os.clock()
  if now-lastShot < gunCooldown[tool.Name] then return end
  local origin=cam.CFrame.Position
  if not lineOfSight(t,origin) then return end
  local delta=t.Character.Head.Position-origin
  if delta.Magnitude<.01 then return end
  lastShot=now
  if S.Ragebot and adminShot and adminShot:IsA('RemoteEvent') then
    adminShot:FireServer(tool.Name,origin,cam.CFrame.LookVector,t.UserId)
  else
    shoot:FireServer(tool.Name,origin,shotDirection(origin,delta.Unit))
  end
end

-- AUTO SHOT: Tool:Activate() si la mira toca un jugador visible
-- No garantiza disparos con armas que no utilicen Tool:Activate().
local function autoShot()
  if not S.AutoShot then return end
  local cam=camera()
  local character=me.Character
  local tool=character and character:FindFirstChildOfClass('Tool')
  if not cam or not character or not tool then return end
  local delaySeconds=gunCooldown[tool.Name] or .18
  if os.clock()-lastTriggerShot<delaySeconds then return end
  local params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances={character}
  local result=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*1000,params)
  if not result then return end
  local hitCharacter=result.Instance:FindFirstAncestorOfClass('Model')
  if not hitCharacter then return end
  local enemy=Players:GetPlayerFromCharacter(hitCharacter)
  if not alive(enemy) then return end
  lastTriggerShot=os.clock()
  tool:Activate()
end

table.insert(connections,RunService.RenderStepped:Connect(function(dt)
  if not active then return end
  espClock+=dt
  if espClock>=.25 then espClock=0;updateESP() end
  local cam=camera()
  if cam then
    local t=targetInCircle()
    if t and (S.Aimbot or S.AutoFire) then
      cam.CFrame=cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position,t.Character.Head.Position),S.AutoFire and .6 or S.Smoothness)
    end
    if t and S.AutoFire then autoFire(t) end
    autoShot()
  end
  flyStep()
end))

_G.IBISHubCleanup=function()
  active=false
  stopFly()
  restoreCollisions()
  for _,con in ipairs(connections) do con:Disconnect() end
  for _,h in pairs(espObjects) do h:Destroy() end
  gui:Destroy()
  _G.IBISHubShotDirection=nil
  _G.IBISHubCleanup=nil
end
print('IBIS HUB V8 | menu integrado listo')
