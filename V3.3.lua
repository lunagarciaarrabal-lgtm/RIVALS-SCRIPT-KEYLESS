local Players = game:GetService('Players')
local RunService = game:GetService('RunService')
local UIS = game:GetService('UserInputService')
local RS = game:GetService('ReplicatedStorage')
local me = Players.LocalPlayer
local pg = me:WaitForChild('PlayerGui')

if type(_G.RivalsV3Cleanup) == 'function' then pcall(_G.RivalsV3Cleanup) end
if type(_G.RivalsV6Cleanup) == 'function' then pcall(_G.RivalsV6Cleanup) end
local oldGui = pg:FindFirstChild('RivalsPrivateV6')
if oldGui then oldGui:Destroy() end

local active, lastShot, espClock = true, 0, 0
local connections, espObjects = {}, {}
local chosen, flyA, flyV = nil, nil, nil
local S = {
  Aimbot=false, ESP=false, SilentAim=false, TargetLock=false,
  Fly=false, NoClip=false, AutoFire=false, Ragebot=false, ShowFOV=true,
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
_G.RivalsV6ShotDirection=shotDirection

-- UI
local gui=Instance.new('ScreenGui')
gui.Name='RivalsPrivateV6';gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true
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
title.Size=UDim2.new(1,0,0,44);title.BackgroundTransparency=1
title.Text='RIVALS HACK HUB V3.3';title.TextSize=17
title.TextColor3=Color3.fromRGB(255,80,110)
title.Font=Enum.Font.GothamBold;title.Active=true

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
status.Text='RAGEBOT necesita Shoot y Shot en el juego original'

toggle('AIMBOT','Aimbot')
toggle('ESP','ESP')
toggle('SILENT AIM','SilentAim')
toggle('TARGET LOCK','TargetLock')
toggle('FLY','Fly')
toggle('NOCLIP','NoClip')
toggle('AUTO FIRE','AutoFire')
toggle('RAGEBOT HEADSHOT','Ragebot')
toggle('MOSTRAR FOV','ShowFOV')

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
  status.Text='Ragebot conectado a los disparos de RP V2 (solo admin)'
else
  status.Text='Ragebot: integra _G.RivalsV6ShotDirection en tus armas'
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
  end
  flyStep()
end))

_G.RivalsV6Cleanup=function()
  active=false
  stopFly()
  restoreCollisions()
  for _,con in ipairs(connections) do con:Disconnect() end
  for _,h in pairs(espObjects) do h:Destroy() end
  gui:Destroy()
  _G.RivalsV6ShotDirection=nil
  _G.RivalsV6Cleanup=nil
end
print('RIVALS PRIVATE V7 | FOV + RAGEBOT + NOCLIP listo')
