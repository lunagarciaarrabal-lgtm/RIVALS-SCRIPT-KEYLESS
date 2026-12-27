--[[
 IBIS STUDIO | DESKTOP
 Single-file Luau developer console for YOUR Roblox Studio place.
 Install: StarterPlayer > StarterPlayerScripts > LocalScript, paste this entire file.
 Press Play (F5). RightShift toggles the desktop. F fires the training weapon.
 Ctrl+click teleports your local test character when Click Teleport is enabled.
 Freecam: right mouse to look, WASD + Space/LeftControl to move.
 
 Studio-only: this script exits in published games. It does not inject, modify other
 players, call weapon remotes, spoof platform accounts, or bypass game rules.
 All aim/fire and hitbox features affect only its client-created practice dummies.
 "Game hook" rows are informative: the game's own systems must be implemented.
 Local settings are session-only. No external executors, plugins, or assets required.
]]

local RunService = game:GetService("RunService")
if not RunService:IsStudio() then warn("[IBIS] Solo disponible en Roblox Studio.") return end
if not RunService:IsClient() then warn("[IBIS] Usa un LocalScript en StarterPlayerScripts y pulsa Play (F5).") return end
print("[IBIS] Cliente iniciado")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
if not player then warn("[IBIS] No hay jugador local. Usa Play (F5).") return end
local playerGui = player:WaitForChild("PlayerGui",15)
if not playerGui then warn("[IBIS] PlayerGui no disponible. Reinicia con Play (F5).") return end
local existing=playerGui:FindFirstChild("IBIS_Studio_Desktop")
if existing and existing:GetAttribute("Ready") and existing:FindFirstChild("Desktop") then
 existing.Enabled=true
 existing.Desktop.Visible=true
 existing.Desktop.Position=UDim2.fromScale(.5,.5)
 warn("[IBIS] Se ha vuelto a abrir el panel existente.")
 return
end
if existing then existing:Destroy() end
local previous=playerGui:FindFirstChild("IBIS_Launcher")
if previous then previous:Destroy() end
local launcher=Instance.new("ScreenGui")
launcher.Name="IBIS_Launcher"
launcher.ResetOnSpawn=false
launcher.DisplayOrder=110
launcher.Parent=playerGui
local status=Instance.new("TextButton")
status.Name="Status"
status.Position=UDim2.fromOffset(10,8)
status.Size=UDim2.new(.9,0,0,46)
status.BackgroundColor3=Color3.fromRGB(28,35,52)
status.TextColor3=Color3.new(1,1,1)
status.TextSize=15
status.TextWrapped=true
status.Text="IBIS | Iniciando..."
status.Parent=launcher
local stage="inicio"
local function boot()
local C = {
 bg = Color3.fromRGB(13,15,20), panel = Color3.fromRGB(20,23,30),
 surface = Color3.fromRGB(27,30,39), hover = Color3.fromRGB(35,39,50),
 border = Color3.fromRGB(49,54,67), text = Color3.fromRGB(237,241,247),
 muted = Color3.fromRGB(151,161,178), accent = Color3.fromRGB(110,157,255),
 good = Color3.fromRGB(76,220,157), danger = Color3.fromRGB(255,97,119),
 amber = Color3.fromRGB(255,190,103)
}
local function make(class, parent, props)
 local obj = Instance.new(class)
 for k,v in pairs(props or {}) do obj[k] = v end
 obj.Parent = parent
 return obj
end
local function round(obj,r) make("UICorner",obj,{CornerRadius=UDim.new(0,r or 7)}) end
local function border(obj,color)
 return make("UIStroke",obj,{Color=color or C.border,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function label(parent,text,size,props)
 local p={BackgroundTransparency=1,Text=text,TextSize=size or 13,TextColor3=C.text,
  Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd}
 for k,v in pairs(props or {}) do p[k]=v end
 return make("TextLabel",parent,p)
end
local function button(parent,text,props)
 local p={BackgroundColor3=C.surface,BorderSizePixel=0,Text=text,TextColor3=C.text,
  TextSize=12,Font=Enum.Font.GothamMedium,AutoButtonColor=true}
 for k,v in pairs(props or {}) do p[k]=v end
 local b=make("TextButton",parent,p); round(b,6); return b
end
local function frame(parent,props)
 local p={BorderSizePixel=0,BackgroundColor3=C.surface}
 for k,v in pairs(props or {}) do p[k]=v end
 return make("Frame",parent,p)
end
local localCamera = function() return Workspace.CurrentCamera end
local function character()
 local ch=player.Character
 return ch, ch and ch:FindFirstChildOfClass("Humanoid"), ch and ch:FindFirstChild("HumanoidRootPart")
end
local function cameraCenter()
 local cam=localCamera()
 return cam and cam.ViewportSize/2 or Vector2.new(0,0)
end

local state = {
 ["FOV Radius"]=180, ["Aimbot Smoothness"]=9, ["Lead Scale"]=1,
 ["Fly Speed"]=40, ["Walk Speed"]=16, ["Slide Boost"]=30, ["Jump Boost"]=50,
 ["Auto Strafe Speed"]=20, ["Orbit Radius"]=12, ["Orbit Speed"]=1,
 ["Custom Camera FOV"]=70, ["Custom Camera Zoom"]=12, ["Gravity Changer"]=196.2,
 ["Hour Changer"]=14, ["Menu Key"]="RightShift", ["Custom Theme"]="Blue",
 ["Play Song (With ID)"]="", ["Custom Sky"]="", ["Custom Textures"]="",
 ["Name Spoof"]="Training profile", ["Level Spoof"]="1", ["Streak Spoof"]="0",
 ["Rank Spoof"]="Unranked", ["Elo Spoof"]="1000", ["Glory Spoof"]="0",
 ["Key Spoof"]="0", ["Skin Ticket Spoof"]="0", ["Device Spoof"]="PC",
 ["FOV Visible"]=true, ["Custom Crosshair"]=true, ["Team Check"]=true,
 ["Wall Check"]=true, ["Targets NPC Only"]=true, ["Moving Dummies"]=true,
 ["Show Names in Minimap"]=true, ["Health Bar"]=true, ["Name ESP"]=true,
}
local callbacks, refreshers = {}, {}
local function enabled(k) return state[k]==true end
local function set(k,v)
 state[k]=v
 if refreshers[k] then refreshers[k]() end
 if callbacks[k] then
  local ok,err=pcall(callbacks[k],v)
  if not ok then warn("[IBIS] "..k..": "..tostring(err)) end
 end
end
local started=os.clock()
local connections={}
local function connect(signal,fn)
 local c=signal:Connect(fn); table.insert(connections,c); return c
end

stage="ventana"
-- Desktop shell
local gui=make("ScreenGui",playerGui,{Name="IBIS_Studio_Desktop",ResetOnSpawn=false,
 IgnoreGuiInset=true,DisplayOrder=90,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local overlay=frame(gui,{Name="PracticeOverlay",Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
local desktop=frame(gui,{Name="Desktop",Size=UDim2.fromOffset(850,570),Position=UDim2.fromScale(0.5,0.5),
 AnchorPoint=Vector2.new(0.5,0.5),BackgroundColor3=C.bg,ClipsDescendants=true})
round(desktop,12);border(desktop)
local scale=make("UIScale",desktop,{Scale=1})
local top=frame(desktop,{Size=UDim2.new(1,0,0,51),BackgroundColor3=C.panel})
local dragSurface=frame(top,{Size=UDim2.new(1,-100,1,0),BackgroundTransparency=1,Active=true})
local mark=frame(top,{Position=UDim2.fromOffset(13,11),Size=UDim2.fromOffset(29,29),BackgroundColor3=C.accent});round(mark,7)
label(mark,"I",20,{Size=UDim2.fromScale(1,1),TextColor3=C.bg,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Center})
label(top,"IBIS STUDIO",16,{Position=UDim2.fromOffset(51,7),Size=UDim2.fromOffset(220,20),Font=Enum.Font.GothamBold})
label(top,"LOCAL DEVELOPER CONSOLE",10,{Position=UDim2.fromOffset(52,28),Size=UDim2.fromOffset(245,15),TextColor3=C.muted})
label(top,"● STUDIO ONLY",11,{Position=UDim2.new(1,-230,0,0),Size=UDim2.fromOffset(140,51),TextColor3=C.good,TextXAlignment=Enum.TextXAlignment.Right})
local minimize=button(top,"—",{Position=UDim2.new(1,-76,0,11),Size=UDim2.fromOffset(30,28)})
local close=button(top,"×",{Position=UDim2.new(1,-39,0,11),Size=UDim2.fromOffset(29,28),TextColor3=C.danger,TextSize=21})
local sidebar=frame(desktop,{Position=UDim2.fromOffset(0,51),Size=UDim2.new(0,169,1,-82),BackgroundColor3=C.panel})
local nav=frame(sidebar,{Size=UDim2.new(1,-18,1,-15),Position=UDim2.fromOffset(9,8),BackgroundTransparency=1})
make("UIListLayout",nav,{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})
local main=frame(desktop,{Position=UDim2.fromOffset(169,51),Size=UDim2.new(1,-169,1,-82),BackgroundTransparency=1})
local heading=label(main,"Practice",22,{Position=UDim2.fromOffset(20,12),Size=UDim2.new(1,-240,0,27),Font=Enum.Font.GothamBold})
local subheading=label(main,"",11,{Position=UDim2.fromOffset(21,42),Size=UDim2.new(1,-29,0,17),TextColor3=C.muted})
local search=make("TextBox",main,{Position=UDim2.new(1,-208,0,16),Size=UDim2.fromOffset(188,29),
 PlaceholderText="Search features...",Text="",ClearTextOnFocus=false,BackgroundColor3=C.surface,
 TextColor3=C.text,PlaceholderColor3=C.muted,TextSize=12,Font=Enum.Font.Gotham,BorderSizePixel=0});round(search);border(search)
local scroll=make("ScrollingFrame",main,{Position=UDim2.fromOffset(15,68),Size=UDim2.new(1,-30,1,-76),
 BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=C.muted,
 AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new()})
local listLayout=make("UIListLayout",scroll,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
local footer=frame(desktop,{Position=UDim2.new(0,0,1,-31),Size=UDim2.new(1,0,0,31),BackgroundColor3=C.panel})
local footerLeft=label(footer,"Ready | Studio sandbox",11,{Position=UDim2.fromOffset(12,0),Size=UDim2.new(1,-265,1,0),TextColor3=C.muted})
local footerRight=label(footer,"RightShift · toggle menu",11,{Position=UDim2.new(1,-250,0,0),Size=UDim2.fromOffset(238,31),TextXAlignment=Enum.TextXAlignment.Right,TextColor3=C.muted})
local function notice(s) footerLeft.Text=s; if not enabled("Silent Load") then print("[IBIS] "..s) end end

stage="práctica"
-- Local practice arena and target state
local targets, arenaFolder, origin, lastTarget = {}, nil, nil, nil
local hits, shots, ammo, lastShot, firePulse = 0,0,30,0,0
local waypoints, waypointFolder,lastDeath={},nil,nil
local trainerActive=false
local rootSaved,collisionSaved,visibilitySaved={},{},{}
local walkCustomized,jumpCustomized=false,false
local spectatorSaved=nil
local originalLighting={Brightness=Lighting.Brightness,Ambient=Lighting.Ambient,OutdoorAmbient=Lighting.OutdoorAmbient,
 FogStart=Lighting.FogStart,FogEnd=Lighting.FogEnd,GlobalShadows=Lighting.GlobalShadows,ClockTime=Lighting.ClockTime}
local originalGravity=Workspace.Gravity
local originalZoomMin,originalZoomMax,originalMode=player.CameraMinZoomDistance,player.CameraMaxZoomDistance,player.CameraMode
local originalFov=localCamera() and localCamera().FieldOfView or 70
state["Custom Camera FOV"]=originalFov
state["Gravity Changer"]=originalGravity
state["Hour Changer"]=originalLighting.ClockTime
local espRoot=frame(overlay,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
local markerRoot=frame(overlay,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
local cross=frame(overlay,{Size=UDim2.fromOffset(26,26),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1})
for _,p in ipairs({{11,0,3,8},{11,18,3,8},{0,11,8,3},{18,11,8,3}}) do
 frame(cross,{Position=UDim2.fromOffset(p[1],p[2]),Size=UDim2.fromOffset(p[3],p[4]),BackgroundColor3=C.good})
end
local ring=frame(overlay,{Size=UDim2.fromOffset(360,360),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1})
round(ring,999);local ringStroke=border(ring,C.accent);ringStroke.Transparency=.35
local trainerHud=label(overlay,"",13,{Position=UDim2.new(0,15,1,-47),Size=UDim2.fromOffset(540,33),
 BackgroundColor3=C.panel,BackgroundTransparency=.2,Font=Enum.Font.GothamMedium})
round(trainerHud,6)
local map=frame(overlay,{Position=UDim2.new(1,-202,0,55),Size=UDim2.fromOffset(185,200),BackgroundColor3=C.panel,BackgroundTransparency=.1});round(map,9);border(map)
label(map,"PRACTICE RADAR",10,{Position=UDim2.fromOffset(9,3),Size=UDim2.fromOffset(166,19),TextColor3=C.muted,Font=Enum.Font.GothamBold})
local mapBody=frame(map,{Position=UDim2.fromOffset(8,26),Size=UDim2.fromOffset(169,165),BackgroundColor3=C.bg,ClipsDescendants=true});round(mapBody,5)
local function line(parent,a,b,color,width)
 local d=b-a
 local f=frame(parent,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset((a.X+b.X)/2,(a.Y+b.Y)/2),
 Size=UDim2.fromOffset(d.Magnitude,width or 1),Rotation=math.deg(math.atan2(d.Y,d.X)),BackgroundColor3=color})
 return f
end
local function project(pos)
 local cam=localCamera()
 if not cam then return Vector2.zero,false,0 end
 local v,vis=cam:WorldToViewportPoint(pos)
 return Vector2.new(v.X,v.Y),vis and v.Z>0,v.Z
end
local function part(parent,name,size,cf,color)
 local p=make("Part",parent,{Name=name,Size=size,CFrame=cf,Color=color,Material=Enum.Material.SmoothPlastic,
 Anchored=true,CanCollide=false,CanTouch=false,CanQuery=true})
 return p
end
local function applyPracticeTexture(d,id)
 local torso=d.parts.Torso
 if not torso then return end
 for _,child in ipairs(torso:GetChildren()) do if child.Name=="IBIS_Practice_Texture" then child:Destroy() end end
 if tostring(id):match("^%d+$") then
  make("Decal",torso,{Name="IBIS_Practice_Texture",Face=Enum.NormalId.Front,Texture="rbxassetid://"..id})
 end
end
callbacks["Custom Textures"]=function(v)
 if v~="" and not tostring(v):match("^%d+$") then notice("Texture must be a numeric image asset ID.");return end
 for _,d in ipairs(targets) do applyPracticeTexture(d,v) end
end
local function makeTarget(i,pos)
 local model=make("Model",arenaFolder,{Name=string.format("Practice_%02d",i)})
 local color=i%4==0 and Color3.fromRGB(68,160,245) or Color3.fromRGB(240,103,114)
 local offsets={Torso={Vector3.new(0,0,0),Vector3.new(2,2,1)},
  Head={Vector3.new(0,1.65,0),Vector3.new(1.15,1.15,1.15)},
  LeftArm={Vector3.new(-1.3,0,0),Vector3.new(.55,1.8,.65)},
  RightArm={Vector3.new(1.3,0,0),Vector3.new(.55,1.8,.65)},
  LeftLeg={Vector3.new(-.55,-1.7,0),Vector3.new(.65,1.4,.65)},
  RightLeg={Vector3.new(.55,-1.7,0),Vector3.new(.65,1.4,.65)}}
 local t={model=model,index=i,parts={},base=pos,pos=pos,velocity=Vector3.zero,health=100,
  friendly=i%4==0,shielded=i%5==0,deflecting=i%3==0,offsets=offsets}
 for name,v in pairs(offsets) do t.parts[name]=part(model,name,v[2],CFrame.new(pos+v[1]),color) end
 model.PrimaryPart=t.parts.Torso
 t.highlight=make("Highlight",model,{Adornee=model,Enabled=false,FillColor=color,OutlineColor=color,
  FillTransparency=.7,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop})
 table.insert(targets,t)
 applyPracticeTexture(t,state["Custom Textures"])
 return t
end
local function clearArena()
 if arenaFolder then arenaFolder:Destroy() end
 arenaFolder=nil; targets={};lastTarget=nil;trainerActive=false
 espRoot:ClearAllChildren();mapBody:ClearAllChildren()
end
local function spawnArena()
 clearArena()
 local _,_,root=character()
 if not root then notice("Spawn your character first.");return end
 local forward=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
 if forward.Magnitude<.01 then forward=Vector3.new(0,0,-1) end
 forward=forward.Unit
 local right=Vector3.new(-forward.Z,0,forward.X)
 origin=root.Position
 arenaFolder=make("Folder",Workspace,{Name="IBIS_Local_Practice_Only"})
 for i=1,8 do
  local col=(i-1)%4; local rowIndex=math.floor((i-1)/4)
  makeTarget(i,origin+forward*(27+rowIndex*15)+right*((col-1.5)*7)+Vector3.new(0,1,0))
 end
 local blocker=part(arenaFolder,"PracticeCover",Vector3.new(4,5,1.3),CFrame.new(origin+forward*19+right*8),Color3.fromRGB(75,82,96))
 blocker.Transparency=.1
 for i=1,3 do
  local mine=part(arenaFolder,"PracticeMine",Vector3.new(1,.15,1),CFrame.new(origin+forward*14+right*(i-2)*5+Vector3.new(0,-2.5,0)),C.amber)
  mine.Transparency=1; mine.CanQuery=false
 end
 trainerActive=true;hits=0;shots=0;ammo=30
 notice("Practice arena spawned: 8 local dummies · F to fire")
end
local function isVisible(t,pos)
 local cam=localCamera()
 if not cam then return false end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 local ch=player.Character
 params.FilterDescendantsInstances=ch and {ch} or {}
 local delta=pos-cam.CFrame.Position
 if delta.Magnitude<.01 then return true end
 local result=Workspace:Raycast(cam.CFrame.Position,delta,params)
 return not result or result.Instance:IsDescendantOf(t.model)
end
local function aimPoint(t)
 if enabled("Head Only Mode") then return t.parts.Head.Position end
 return t.parts.Torso.Position
end
local function allowed(t)
 if not t or t.health<=0 or not t.model.Parent then return false end
 if enabled("Team Check") and t.friendly then return false end
 if enabled("Silent Aim Ignore Deflecting") and t.deflecting then return false end
 if enabled("Silent Aim Ignore Shielded") and t.shielded then return false end
 if enabled("Wall Check") and not enabled("Wallbang") and not isVisible(t,aimPoint(t)) then return false end
 return true
end
local function bestTarget()
 if (enabled("Sticky Aim") or enabled("Sticky Target Lock") or enabled("Target Lock")) and allowed(lastTarget) then return lastTarget end
 local best,dist=nil,state["FOV Radius"]
 local center=cameraCenter()
 for _,t in ipairs(targets) do
  if allowed(t) then
   local p,vis=project(aimPoint(t))
   local d=(p-center).Magnitude
   if vis and d<dist then best,dist=t,d end
  end
 end
 lastTarget=best
 return best
end
local function leadPoint(t)
 local p=aimPoint(t)
 if enabled("Prediction") or enabled("Projectile Lead Prediction") then
  local cam=localCamera()
  local time=(p-cam.CFrame.Position).Magnitude/150
  p=p+t.velocity*time*state["Lead Scale"]
 end
 return p
end
local function tracer(from,to,color)
 if not arenaFolder then return end
 local d=to-from
 if d.Magnitude<.01 then return end
 local tr=part(arenaFolder,"PracticeTracer",Vector3.new(.07,.07,d.Magnitude),CFrame.lookAt((from+to)/2,to),color)
 tr.Material=Enum.Material.Neon;tr.CanQuery=false
 task.delay(.2,function() if tr.Parent then tr:Destroy() end end)
end
local function damageTarget(t)
 if not allowed(t) then return false end
 t.health=math.max(0,t.health-25);hits=hits+1
 if t.health<=0 then
  for _,p in pairs(t.parts) do p.Transparency=.8;p.CanQuery=false end
  task.delay(2,function()
   if t.model.Parent then
    t.health=100
    for _,p in pairs(t.parts) do p.Transparency=0;p.CanQuery=true end
   end
  end)
 end
 return true
end
local function firePractice()
 if not trainerActive then return end
 local interval=(enabled("Rapid Fire") or enabled("No Shoot Cooldown") or enabled("No Cooldowns")) and .06 or .23
 if os.clock()-lastShot<interval then return end
 if ammo<=0 then
  if enabled("Auto Reload") then ammo=30 else return end
 end
 lastShot=os.clock();ammo=ammo-1;shots=shots+1
 local cam=localCamera(); if not cam then return end
 local t=bestTarget()
 local assist=enabled("Silent Aim") or enabled("No Miss") or enabled("Projectile TP")
 local p=cam.CFrame.Position; local dir=cam.CFrame.LookVector
 if not enabled("No Spread") and not assist then
  dir=(dir+cam.CFrame.RightVector*((math.random()-.5)*.014)+cam.CFrame.UpVector*((math.random()-.5)*.014)).Unit
 end
 local finish=p+dir*350
 if assist and t then
  finish=leadPoint(t);damageTarget(t)
 else
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances=player.Character and {player.Character} or {}
  local result=Workspace:Raycast(p,dir*350,params)
  local registered=false
  if result then
   finish=result.Position
   for _,candidate in ipairs(targets) do
    if result.Instance:IsDescendantOf(candidate.model) then registered=damageTarget(candidate);break end
   end
  end
  if enabled("Wallbang") and t and not registered then
   local tp=project(aimPoint(t))
   if (tp-cameraCenter()).Magnitude<18 then finish=aimPoint(t);damageTarget(t) end
  end
 end
 if enabled("Bullet Tracers") or enabled("Bullet ESP") then tracer(p+dir*2,finish,C.amber) end
 if not enabled("No Recoil") then cam.CFrame=cam.CFrame*CFrame.Angles(math.rad(.5),0,0) end
 if not enabled("No Shoot Animation") then firePulse=os.clock()+.12 end
end
local function pointTarget()
 local t=bestTarget()
 if not t then return false end
 local p,vis=project(aimPoint(t))
 return vis and (p-cameraCenter()).Magnitude<15
end

stage="personaje"
-- Local avatar / camera / environment
local freeCamState=nil
local function saveHumanoid(h)
 if h and not rootSaved[h] then rootSaved[h]={walk=h.WalkSpeed,jump=h.JumpPower,height=h.JumpHeight,useJumpPower=h.UseJumpPower,autoRotate=h.AutoRotate} end
end
local function restoreCollision()
 for p,v in pairs(collisionSaved) do if p.Parent then p.CanCollide=v end end
 collisionSaved={}
end
local function stopFreecam()
 local cam=localCamera()
 if freeCamState and cam then
  cam.CameraType=freeCamState.cameraType
  cam.CameraSubject=freeCamState.subject or select(2,character())
 end
 freeCamState=nil
end
callbacks["Freecam"]=function(v)
 local cam=localCamera(); if not cam then return end
 if v then
  if enabled("Spectator") then set("Spectator",false) end
  local x,y=cam.CFrame:ToOrientation()
  freeCamState={cameraType=cam.CameraType,subject=cam.CameraSubject,pos=cam.CFrame.Position,pitch=x,yaw=y}
  cam.CameraType=Enum.CameraType.Scriptable
 else stopFreecam() end
end
callbacks["Noclip"]=function(v) if not v then restoreCollision() end end
callbacks["Third Person"]=function(v)
 if v then
  player.CameraMode=Enum.CameraMode.Classic;player.CameraMaxZoomDistance=math.max(20,state["Custom Camera Zoom"])
  player.CameraMinZoomDistance=math.min(8,player.CameraMaxZoomDistance)
 else
  player.CameraMinZoomDistance=originalZoomMin;player.CameraMaxZoomDistance=originalZoomMax;player.CameraMode=originalMode
 end
end
callbacks["Custom Camera Zoom"]=function(v)
 player.CameraMode=Enum.CameraMode.Classic;player.CameraMaxZoomDistance=math.max(v,player.CameraMinZoomDistance)
 player.CameraMinZoomDistance=math.min(v,player.CameraMaxZoomDistance); player.CameraMaxZoomDistance=v
end
callbacks["Custom Camera FOV"]=function(v) if localCamera() then localCamera().FieldOfView=v end end
callbacks["Gravity Changer"]=function(v) Workspace.Gravity=v end
callbacks["Hour Changer"]=function(v) Lighting.ClockTime=v end
callbacks["Fullbright"]=function(v)
 Lighting.Brightness=v and 3 or originalLighting.Brightness
 Lighting.Ambient=v and Color3.fromRGB(200,200,200) or originalLighting.Ambient
 Lighting.OutdoorAmbient=v and Color3.fromRGB(200,200,200) or originalLighting.OutdoorAmbient
end
callbacks["No Fog"]=function(v)
 Lighting.FogStart=v and 100000 or originalLighting.FogStart
 Lighting.FogEnd=v and 1000000 or originalLighting.FogEnd
end
callbacks["Remove Shadows"]=function(v) Lighting.GlobalShadows=not v and originalLighting.GlobalShadows or false end
callbacks["Lighting Changer"]=function(v)
 Lighting.ClockTime=v and 14 or state["Hour Changer"];Lighting.Brightness=v and 2.5 or originalLighting.Brightness
end
local function restoreVisibility()
 for p,v in pairs(visibilitySaved) do if p.Parent then p.LocalTransparencyModifier=v end end
 visibilitySaved={}
end
callbacks["Invisibility"]=function(v) if not v then restoreVisibility() end end
callbacks["Invisible Arms"]=function(v) if not v then restoreVisibility() end end
callbacks["Walk Speed"]=function() walkCustomized=true end
callbacks["Jump Boost"]=function() jumpCustomized=true end
callbacks["Spectator"]=function(v)
 local cam=localCamera()
 if not cam then return end
 if v then
  if enabled("Freecam") then set("Freecam",false) end
  spectatorSaved={cameraType=cam.CameraType,subject=cam.CameraSubject}
 elseif spectatorSaved then
  cam.CameraType=spectatorSaved.cameraType
  if spectatorSaved.subject and spectatorSaved.subject.Parent then cam.CameraSubject=spectatorSaved.subject end
  spectatorSaved=nil
 end
end
local previewSky,previewColor
callbacks["Custom Sky"]=function(v)
 if previewSky then previewSky:Destroy();previewSky=nil end
 if v=="" then return end
 if not tostring(v):match("^%d+$") then notice("Sky must be a numeric image asset ID.");return end
 local id="rbxassetid://"..v
 previewSky=make("Sky",Lighting,{Name="IBIS_Sky_Preview",SkyboxBk=id,SkyboxDn=id,SkyboxFt=id,SkyboxLf=id,SkyboxRt=id,SkyboxUp=id})
 notice("Requested six-face local sky preview.")
end
callbacks["Color Fixer"]=function(v)
 if previewColor then previewColor:Destroy();previewColor=nil end
 if v then previewColor=make("ColorCorrectionEffect",Lighting,{Name="IBIS_Color_Preview",Brightness=.03,Contrast=.08,Saturation=.08}) end
end
local music=make("Sound",SoundService,{Name="IBIS_Local_Music",Volume=.35,Looped=true})
callbacks["Play Song (With ID)"]=function(v)
 music:Stop()
 if tostring(v):match("^%d+$") then music.SoundId="rbxassetid://"..v;music:Play();notice("Requested sound asset "..v)
 elseif v~="" then notice("Enter a numeric Roblox audio asset ID.") end
end
local function moveVector(cam)
 local v=Vector3.zero
 if UIS:GetFocusedTextBox() then return v end
 if UIS:IsKeyDown(Enum.KeyCode.W) then v=v+cam.CFrame.LookVector end
 if UIS:IsKeyDown(Enum.KeyCode.S) then v=v-cam.CFrame.LookVector end
 if UIS:IsKeyDown(Enum.KeyCode.D) then v=v+cam.CFrame.RightVector end
 if UIS:IsKeyDown(Enum.KeyCode.A) then v=v-cam.CFrame.RightVector end
 if UIS:IsKeyDown(Enum.KeyCode.Space) then v=v+Vector3.yAxis end
 if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then v=v-Vector3.yAxis end
 return v.Magnitude>1 and v.Unit or v
end
local function teleport(pos)
 local _,_,root=character()
 if root and pos then root.CFrame=CFrame.new(pos);root.AssemblyLinearVelocity=Vector3.zero end
end
local function addWaypoint()
 local _,_,root=character()
 if not root then return end
 table.insert(waypoints,root.Position)
 notice("Saved waypoint "..#waypoints)
end
local function tpWaypoint()
 if #waypoints>0 then teleport(waypoints[#waypoints]);notice("Teleported to latest waypoint") else notice("No waypoint saved.") end
end
local function resetLocal()
 for h,o in pairs(rootSaved) do if h.Parent then
  h.WalkSpeed=o.walk;h.JumpPower=o.jump;h.JumpHeight=o.height;h.UseJumpPower=o.useJumpPower;h.AutoRotate=o.autoRotate
 end end
 rootSaved={};restoreCollision();restoreVisibility();stopFreecam()
 if spectatorSaved then
  local cam=localCamera()
  if cam then cam.CameraType=spectatorSaved.cameraType;if spectatorSaved.subject and spectatorSaved.subject.Parent then cam.CameraSubject=spectatorSaved.subject end end
  spectatorSaved=nil
 end
 walkCustomized=false;jumpCustomized=false
 if previewSky then previewSky:Destroy();previewSky=nil end
 if previewColor then previewColor:Destroy();previewColor=nil end
 for k,v in pairs(originalLighting) do Lighting[k]=v end
 Workspace.Gravity=originalGravity
 player.CameraMinZoomDistance=originalZoomMin;player.CameraMaxZoomDistance=originalZoomMax;player.CameraMode=originalMode
 if localCamera() then localCamera().FieldOfView=originalFov end
 music:Stop()
end
local function onCharacter(ch)
 local h=ch:WaitForChild("Humanoid",10)
 local root=ch:WaitForChild("HumanoidRootPart",10)
 if h and root then
  connect(h.Died,function() if root.Parent then lastDeath=root.Position end end)
 end
end
if player.Character then task.spawn(onCharacter,player.Character) end
connect(player.CharacterAdded,onCharacter)
connect(UIS.JumpRequest,function()
 if enabled("Infinite Jump") or enabled("Infinite Double Jumps") or enabled("Bunnyhop") then
  local _,h,root=character()
  if h and root and h.Health>0 then
   root.AssemblyLinearVelocity=Vector3.new(root.AssemblyLinearVelocity.X,state["Jump Boost"],root.AssemblyLinearVelocity.Z)
   h:ChangeState(Enum.HumanoidStateType.Jumping)
  end
 end
end)

stage="gráficos"
-- Performance charts
local fpsSamples,pingSamples={},{}
local perf=frame(overlay,{Position=UDim2.fromOffset(14,55),Size=UDim2.fromOffset(205,109),BackgroundColor3=C.panel,BackgroundTransparency=.08})
round(perf);border(perf)
local perfLabel=label(perf,"FPS",11,{Position=UDim2.fromOffset(8,4),Size=UDim2.fromOffset(188,18),TextColor3=C.muted})
local graph=frame(perf,{Position=UDim2.fromOffset(8,24),Size=UDim2.fromOffset(189,77),BackgroundColor3=C.bg,ClipsDescendants=true});round(graph)
local fps=60;local ping=0;local perfClock=0
local function chart(values,maxValue,col)
 for i=2,#values do
  line(graph,Vector2.new((i-2)*6,77-math.clamp(values[i-1]/maxValue,0,1)*73),
   Vector2.new((i-1)*6,77-math.clamp(values[i]/maxValue,0,1)*73),col,2)
 end
end
local function updatePerformance(dt)
 fps=fps*.92+math.min(1/math.max(dt,.001),300)*.08
 perfClock=perfClock+dt
 if perfClock<.25 then return end
 perfClock=0
 pcall(function() ping=Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
 table.insert(fpsSamples,fps);table.insert(pingSamples,ping)
 if #fpsSamples>31 then table.remove(fpsSamples,1);table.remove(pingSamples,1) end
 perf.Visible=enabled("FPS Graph") or enabled("Ping Graph")
 if perf.Visible then
  graph:ClearAllChildren()
  perfLabel.Text=string.format("FPS %.0f   |   PING %.0f ms",fps,ping)
  if enabled("FPS Graph") then chart(fpsSamples,120,C.good) end
  if enabled("Ping Graph") then chart(pingSamples,200,C.accent) end
 end
end
local function drawTargetVisuals()
 espRoot:ClearAllChildren()
 mapBody:ClearAllChildren()
 local _,_,root=character()
 local showMap=enabled("Minimap with Player Positions")
 map.Visible=showMap
 if showMap then
  line(mapBody,Vector2.new(84,0),Vector2.new(84,165),C.border,1)
  line(mapBody,Vector2.new(0,82),Vector2.new(169,82),C.border,1)
  local dot=frame(mapBody,{Position=UDim2.fromOffset(81,79),Size=UDim2.fromOffset(7,7),BackgroundColor3=C.good});round(dot,99)
 end
 for _,t in ipairs(targets) do
  if t.model.Parent then
   local visible=t.health>0 and (not enabled("Team Check") or not t.friendly)
   local col=t.friendly and C.accent or C.danger
   t.highlight.Enabled=visible and (enabled("Highlights") or enabled("Filled ESP") or enabled("X-Ray"))
   t.highlight.FillTransparency=enabled("Filled ESP") and .47 or .95
   t.highlight.DepthMode=enabled("X-Ray") and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
   local head,headVis=project(t.parts.Head.Position+Vector3.new(0,.7,0))
   local foot,footVis=project(t.parts.LeftLeg.Position-Vector3.new(0,.7,0))
   local center,centerVis,depth=project(t.pos)
   if visible and centerVis and headVis and footVis then
    local h=math.max(10,math.abs(foot.Y-head.Y));local w=h*.62
    local x=center.X-w/2;local y=math.min(head.Y,foot.Y)
    if enabled("Box ESP") then
     local box=frame(espRoot,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1})
     border(box,col)
    end
    if enabled("Name ESP") then label(espRoot,t.model.Name,11,{Position=UDim2.fromOffset(center.X-64,y-18),Size=UDim2.fromOffset(128,16),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=col}) end
    if enabled("Health Bar") then
     frame(espRoot,{Position=UDim2.fromOffset(x-6,y),Size=UDim2.fromOffset(3,h),BackgroundColor3=C.border})
     frame(espRoot,{Position=UDim2.fromOffset(x-6,y+h*(1-t.health/100)),Size=UDim2.fromOffset(3,h*t.health/100),BackgroundColor3=C.good})
    end
    if enabled("Health Text") then label(espRoot,tostring(t.health).." HP",10,{Position=UDim2.fromOffset(x+w+5,y),Size=UDim2.fromOffset(78,15),TextColor3=C.good}) end
    if enabled("Distance") and root then label(espRoot,string.format("%.0f studs",(t.pos-root.Position).Magnitude),10,{Position=UDim2.fromOffset(center.X-45,y+h+3),Size=UDim2.fromOffset(90,14),TextColor3=C.muted,TextXAlignment=Enum.TextXAlignment.Center}) end
    if enabled("Head Dot") then
     local pt=project(t.parts.Head.Position);local f=frame(espRoot,{Position=UDim2.fromOffset(pt.X-3,pt.Y-3),Size=UDim2.fromOffset(6,6),BackgroundColor3=col});round(f,99)
    end
    if enabled("Tracer ESP") then line(espRoot,Vector2.new(cameraCenter().X,cameraCenter().Y*2-10),foot,col,1) end
    if enabled("Skeleton ESP") then
     for _,name in ipairs({"Head","LeftArm","RightArm","LeftLeg","RightLeg"}) do
      local a,va=project(t.parts[name].Position);local b,vb=project(t.parts.Torso.Position)
      if va and vb then line(espRoot,a,b,col,1.5) end
     end
    end
    if enabled("Show Hitboxes") then
     for _,p in pairs(t.parts) do
      local a,va=project(p.Position+p.Size*.5);local b,vb=project(p.Position-p.Size*.5)
      if va and vb then
       local f=frame(espRoot,{Position=UDim2.fromOffset(math.min(a.X,b.X),math.min(a.Y,b.Y)),
        Size=UDim2.fromOffset(math.max(3,math.abs(a.X-b.X)),math.max(3,math.abs(a.Y-b.Y))),BackgroundTransparency=1});border(f,C.amber)
      end
     end
    end
   elseif visible and enabled("Arrows ESP") then
    local cen=cameraCenter();local d=center-cen
    if depth<0 then d=-d end
    if d.Magnitude>0 then
     local p=cen+d.Unit*math.min(cen.X*.75,cen.Y*.75)
     local l=label(espRoot,"▲",18,{Position=UDim2.fromOffset(p.X-10,p.Y-10),Size=UDim2.fromOffset(20,20),TextColor3=col,TextXAlignment=Enum.TextXAlignment.Center});l.Rotation=math.deg(math.atan2(d.Y,d.X))+90
    end
   end
   if visible and showMap and root then
    local d=(t.pos-root.Position)*1.5
    local xx=math.clamp(84+d.X,4,162);local yy=math.clamp(82+d.Z,4,154)
    local f=frame(mapBody,{Position=UDim2.fromOffset(xx-3,yy-3),Size=UDim2.fromOffset(6,6),BackgroundColor3=col});round(f,99)
    if enabled("Show Names in Minimap") then label(mapBody,string.format("P%02d",t.index),9,{Position=UDim2.fromOffset(xx+5,yy-6),Size=UDim2.fromOffset(35,12),TextColor3=col}) end
   end
  end
 end
 markerRoot:ClearAllChildren()
 local function marker(pos,name)
  if not pos then return end
  local p,vis=project(pos)
  if vis then label(markerRoot,name,12,{Position=UDim2.fromOffset(p.X-70,p.Y-10),Size=UDim2.fromOffset(140,20),TextColor3=C.amber,TextXAlignment=Enum.TextXAlignment.Center}) end
 end
 if enabled("Render Waypoints") then for i,pos in ipairs(waypoints) do marker(pos,"◆ WAYPOINT "..i) end end
 if enabled("Render Last Death Position") then marker(lastDeath,"✕ LAST DEATH") end
end

stage="herramientas"
-- Feature catalog. "hook" means requires the developer's game-specific implementation.
local catalog={}
local function tab(name,desc) local t={name=name,desc=desc,items={}};table.insert(catalog,t);return t end
local function add(t,key,kind,desc,extra)
 local spec={key=key,kind=kind or "toggle",desc=desc or ""}
 for k,v in pairs(extra or {}) do spec[k]=v end
 table.insert(t.items,spec);return spec
end
local function toggles(t,names,desc)
 for _,key in ipairs(names) do add(t,key,"toggle",desc) end
end
local function hooks(t,names,desc)
 for _,key in ipairs(names) do add(t,key,"hook",desc or "Requires your game's own implementation.") end
end
local function slider(t,key,min,max,step,desc)
 add(t,key,"slider",desc,{min=min,max=max,step=step or 1})
end
local function act(t,key,desc,fn) add(t,key,"action",desc,{fn=fn}) end
local function input(t,key,desc) add(t,key,"input",desc) end

local t=tab("01  Practice","Local dummies and self-contained simulated weapon; no game remotes.")
act(t,"Aim Trainer","Spawn or replace the isolated eight-target practice range.",spawnArena)
act(t,"Clear Practice Arena","Remove all generated dummies and local practice objects.",clearArena)
toggles(t,{"Moving Dummies","Aimbot","Smoothlock","Target Lock","Auto Aim","Flickbot","Legitbot","Sticky Aim","Sticky Target Lock","Aim Snap","Aim Shake"},"Camera assist on practice dummies only.")
toggles(t,{"Silent Aim","No Miss","Projectile TP"},"Simulated hit registration in the local practice weapon only.")
toggles(t,{"Triggerbot","Auto Fire","No Shoot Animation","No Recoil","No Spread","Rapid Fire","No Shoot Cooldown","No Cooldowns","Auto Reload"},"Local practice weapon behavior.")
toggles(t,{"Projectile Lead Prediction","Prediction"},"Lead moving practice targets at a nominal projectile speed.")
slider(t,"Lead Scale",0,3,.1,"Multiplier for the calculated lead.")
toggles(t,{"Move Crosshair","Team Check","Wall Check","Wallbang","Silent Aim Ignore Deflecting","Silent Aim Ignore Shielded","Head Only Mode"},"Target selection or training-only visual behavior.")
add(t,"Targets NPC Only","readonly","Practice tools are always restricted to local dummies.",{value="ALWAYS ON"})
act(t,"Reload Practice Weapon","Restore the simulated magazine to 30 rounds.",function() ammo=30;notice("Training magazine reloaded.") end)
local visuals=tab("02  Visuals","ESP and radar only visualize the generated local practice dummies.")
toggles(visuals,{"Skeleton ESP","Box ESP","Highlights","Filled ESP","Name ESP","Health Bar","Health Text","Head Dot","Distance","Arrows ESP","Tracer ESP","Bullet ESP","Bullet Tracers","Minimap with Player Positions","Show Names in Minimap","X-Ray","Reveal Hidden Mines"},"Local practice overlay.")
toggles(visuals,{"Hitbox Expander","Show Hitboxes"},"Alter or display hitboxes on practice dummies only.")
act(visuals,"Reset All Hitboxes","Restore dimensions on every practice dummy.",function()
 set("Hitbox Expander",false)
 for _,d in ipairs(targets) do for n,p in pairs(d.parts) do p.Size=d.offsets[n][2] end end
 notice("Practice hitboxes reset.")
end)
local movement=tab("03  Movement","Applies to your local Studio avatar; server scripts may override local test values.")
slider(movement,"Walk Speed",4,100,1,"Local Humanoid walk speed.")
slider(movement,"Fly Speed",5,160,1,"Flight and freecam movement speed.")
slider(movement,"Slide Boost",5,100,1,"C-key burst velocity during Slide Hop.")
slider(movement,"Jump Boost",15,130,1,"Local jump power and extra jump velocity.")
slider(movement,"Auto Strafe Speed",5,80,1,"Local sideways velocity for Auto Strafe.")
toggles(movement,{"Fly","Noclip","Auto Strafe","Infinite Jump","Infinite Double Jumps","Bunnyhop","Slide Hop","Spinbot","Click Teleport","Anti Void","Anti Fling"},"Avatar-only Studio test control.")
toggles(movement,{"Smart Orbit Target","Target Strafe"},"Orbit the currently selected practice dummy.")
slider(movement,"Orbit Radius",5,35,1,"Orbit distance from practice dummy.")
slider(movement,"Orbit Speed",.2,5,.1,"Orbit angular speed.")
act(movement,"Teleport Behind Target","Move the local avatar behind the selected practice dummy.",function() local d=bestTarget();if d then teleport(d.pos+Vector3.new(0,0,5)) else notice("No eligible practice dummy.") end end)
act(movement,"Teleport","Move the local avatar to the last saved waypoint.",tpWaypoint)
act(movement,"Save Waypoint","Save local avatar position.",addWaypoint)
act(movement,"Waypoints System","Save another waypoint.",addWaypoint)
toggles(movement,{"Render Waypoints","Render Last Death Position"},"Draw local position markers.")
act(movement,"TP to Last Death Position","Return to recorded local death position.",function() if lastDeath then teleport(lastDeath) else notice("No death position recorded.") end end)
act(movement,"TP to Freecam Position","Move local avatar to current freecam position.",function() if freeCamState then teleport(freeCamState.pos) else notice("Enable Freecam first.") end end)
hooks(movement,{"Underground Mode","Fling","Fling Target","Fling All Players","TP All Players Loop","Long Neck","No Fall Damage","God Mode","Anti-Kill","Infinite Shield"},"Requires an authored character/test-fixture or server mechanic; does not affect other players.")
toggles(movement,{"Invisibility","Invisible Arms"},"Local avatar appearance preview only; not replicated to other players.")
local camera=tab("04  Camera","Studio camera, crosshair, FOV and local practice spectator.")
toggles(camera,{"Freecam","Third Person","Custom Crosshair","FOV Visible","Spectator"},"Local camera or overlay.")
slider(camera,"Custom Camera FOV",30,110,1,"Field of view in degrees.")
slider(camera,"Custom Camera Zoom",1,40,.5,"Fixed avatar camera zoom distance.")
slider(camera,"FOV Radius",30,600,5,"Practice target selection radius in pixels.")
slider(camera,"Aimbot Smoothness",1,30,1,"Higher value creates slower smooth camera movement.")
local combat=tab("05  Game hooks","These features need the source game's own authored systems; no generic API.")
hooks(combat,{"Ragebot","Autofarm","Autokill","Autowin","Auto Respawn","Auto Vote Maps","Auto Ban Weapons","No Attack Cooldown","No Dash Cooldown","No Spin Cooldown","Instant Scope","Instant Equip Weapons","Anti-Katana","Anti Smoke","No Flashbang","Auto Katana Parry","Insta Grenade","Always Grenade","Always Flashbang","Always Backstab","Kniferage","Melee Aura","Void Spam Peek"},"Not implemented by this generic client tool; use a Studio test fixture or game-specific developer hook.")
hooks(combat,{"No Scope Overlay","No Scope Reticle","No Gun Tracers","No Muzzle Flash","No Hitmarker","No Burn Effect","No ADS Vignette","No Sprint Animation","No Equip Animation","No Reload Animation","No Viewmodel Motion"},"Requires access to your authored HUD, effects or weapon/viewmodel system.")
local session=tab("06  Session","Local diagnostics; session management requires explicit game integration.")
toggles(session,{"FPS Graph","Ping Graph","FPS Boost","Runtime","Streamer Mode"},"Local display or practice performance control.")
act(session,"Copy Game/ID","Show the Studio PlaceId in a selectable field.",function() notice("PlaceId: "..tostring(game.PlaceId).." · copy manually from Session ID") end)
add(session,"Session ID","readonly","Select and copy the displayed ID.",{value=tostring(game.PlaceId)})
act(session,"NPC Detection","Report number of locally created practice NPCs.",function() notice("Local practice NPCs: "..#targets) end)
hooks(session,{"Auto Rejoin","Rejoin Server","Anti-AFK","Auto Claim Rewards","Auto Queue","Auto Hop Servers","Auto Rematch","Auto Play Again","Mod Detector","Hacker Detector","Spectator Alert","Remove Decorations"},"Not active in Studio; depends on game-owned session, moderation or map systems.")
local env=tab("07  Environment","Local lighting, audio and gravity adjustments; assets must be accessible in Studio.")
toggles(env,{"Lighting Changer","Fullbright","No Fog","Remove Shadows"},"Preview client-side lighting.")
slider(env,"Hour Changer",0,24,.25,"Time of day.")
slider(env,"Gravity Changer",0,300,1,"Workspace gravity in the local Studio test.")
input(env,"Play Song (With ID)","Numeric Roblox audio asset ID; availability and permissions apply.")
act(env,"Stop Song","Stop the local preview sound.",function() music:Stop() end)
input(env,"Custom Sky","Numeric image ID used on six local sky faces; blank removes preview.")
toggles(env,{"Color Fixer"},"Local color-correction preview.")
input(env,"Custom Textures","Numeric image ID applied to practice dummy torsos; blank clears.")
local spoof=tab("08  Mock profile","Preview fictional values only. Nothing here changes Roblox identity, rank or badges.")
for _,key in ipairs({"Name Spoof","Level Spoof","Streak Spoof","Rank Spoof","Elo Spoof","Glory Spoof","Key Spoof","Skin Ticket Spoof","Device Spoof"}) do
 input(spoof,key,"Local fictional test profile field.")
end
toggles(spoof,{"Premium Badge Spoof","Verified Badge Spoof","Influencer Badge Spoof","Admin Badge Spoof"},"Mock label in the local profile preview only.")
act(spoof,"Force Refresh Badges","Show the fictional profile fields in the status bar.",function()
 local badges={}
 for _,k in ipairs({"Premium","Verified","Influencer","Admin"}) do if enabled(k.." Badge Spoof") then table.insert(badges,k) end end
 notice("MOCK "..state["Name Spoof"].." | Lv "..state["Level Spoof"].." | "..state["Rank Spoof"].." | "..table.concat(badges,", "))
end)
local settings=tab("09  Settings","Customize the desktop, or reset all local modifications.")
input(settings,"Menu Key","KeyCode name, e.g. RightShift, Insert, F8.")
add(settings,"Custom Theme","choice","Choose an accent.",{options={"Blue","Red","Purple","Green"}})
toggles(settings,{"Silent Load"},"Suppress subsequent status notices in the console for this session.")
local initial={}
for k,v in pairs(state) do initial[k]=v end
for _,section in ipairs(catalog) do for _,spec in ipairs(section.items) do
 if spec.kind=="toggle" and initial[spec.key]==nil then initial[spec.key]=false end
end end
local function resetAll()
 for k,v in pairs(initial) do state[k]=v end
 clearArena();waypoints={};resetLocal()
 if callbacks["Custom Theme"] then callbacks["Custom Theme"](state["Custom Theme"]) end
 if callbacks["Menu Key"] then callbacks["Menu Key"](state["Menu Key"]) end
 for _,f in pairs(refreshers) do f() end
 mark.BackgroundColor3=C.accent
 notice("Restored local defaults.")
end
act(settings,"Reset All","Restore avatar, camera, environment, settings and practice range.",resetAll)
act(settings,"Unload Studio Console","Restore local state and remove the menu.",function()
 resetAll()
 for _,c in ipairs(connections) do c:Disconnect() end
 music:Destroy();gui:Destroy();launcher:Destroy()
end)

stage="controles"
-- Interactive settings UI. Rebuilds the selected tab or all matching search results.
local accentByTheme={Blue=Color3.fromRGB(110,157,255),Red=Color3.fromRGB(255,88,107),Purple=Color3.fromRGB(177,130,255),Green=Color3.fromRGB(71,213,147)}
local navButtons={}
local selected=1
local render
local function sectionCount()
 local count=0;for _,section in ipairs(catalog) do count=count+#section.items end
 return count
end
local function newRow(spec,index)
 local item=frame(scroll,{Size=UDim2.new(1,-8,0,62),BackgroundColor3=C.surface,LayoutOrder=index});round(item,7)
 local title=label(item,spec.key,13,{Position=UDim2.fromOffset(12,8),Size=UDim2.new(1,-202,0,18),Font=Enum.Font.GothamMedium})
 local desc=label(item,spec.desc,10,{Position=UDim2.fromOffset(12,28),Size=UDim2.new(1,-202,0,26),TextColor3=C.muted,TextWrapped=true,TextTruncate=Enum.TextTruncate.None,TextYAlignment=Enum.TextYAlignment.Top})
 local key=spec.key
 if spec.kind=="hook" then
  local badge=label(item,"GAME HOOK",10,{Position=UDim2.new(1,-127,0,19),Size=UDim2.fromOffset(112,25),TextColor3=C.amber,TextXAlignment=Enum.TextXAlignment.Right,Font=Enum.Font.GothamBold})
 elseif spec.kind=="toggle" then
  local b=button(item,"",{Position=UDim2.new(1,-76,0,17),Size=UDim2.fromOffset(61,28)})
  local function refresh() if b.Parent then b.Text=enabled(key) and "ON" or "OFF";b.BackgroundColor3=enabled(key) and C.accent or C.hover;b.TextColor3=enabled(key) and C.bg or C.muted end end
  refreshers[key]=refresh;refresh()
  b.Activated:Connect(function() set(key,not enabled(key)) end)
 elseif spec.kind=="action" then
  local b=button(item,"RUN",{Position=UDim2.new(1,-88,0,16),Size=UDim2.fromOffset(73,30),BackgroundColor3=C.hover,TextColor3=C.accent})
  b.Activated:Connect(function() local ok,err=pcall(spec.fn);if not ok then notice(tostring(err)) end end)
 elseif spec.kind=="slider" then
  local value=label(item,"",11,{Position=UDim2.new(1,-170,0,8),Size=UDim2.fromOffset(155,15),TextColor3=C.accent,TextXAlignment=Enum.TextXAlignment.Right})
  local track=frame(item,{Position=UDim2.new(1,-170,0,32),Size=UDim2.fromOffset(155,8),BackgroundColor3=C.border});round(track,4);track.Active=true
  local fill=frame(track,{Size=UDim2.fromScale(0,1),BackgroundColor3=C.accent});round(fill,4)
  local knob=frame(track,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(0,.5),Size=UDim2.fromOffset(12,12),BackgroundColor3=C.text});round(knob,99)
  local function refresh()
   if not item.Parent then return end
   local v=tonumber(state[key]) or spec.min;local p=math.clamp((v-spec.min)/(spec.max-spec.min),0,1)
   value.Text=string.format("%.2f",v):gsub("0+$",""):gsub("%.$","")
   fill.Size=UDim2.fromScale(p,1);knob.Position=UDim2.fromScale(p,.5)
  end
  refreshers[key]=refresh;refresh()
  local function update(x)
   local p=math.clamp((x-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X),0,1)
   local v=math.clamp(math.floor((spec.min+p*(spec.max-spec.min))/spec.step+.5)*spec.step,spec.min,spec.max)
   set(key,v)
  end
  local active, moving, ending, blur, visibility
  local function releaseSlider()
      active = nil
      if moving then moving:Disconnect() end
      if ending then ending:Disconnect() end
      if blur then blur:Disconnect() end
      if visibility then visibility:Disconnect() end
      moving, ending, blur, visibility = nil, nil, nil, nil
  end
  track.Destroying:Connect(releaseSlider)
  track.InputBegan:Connect(function(i)
      if active or not desktop.Visible then return end
      local mouse = i.UserInputType == Enum.UserInputType.MouseButton1
      if not mouse and i.UserInputType ~= Enum.UserInputType.Touch then return end
      active = i
      moving = UIS.InputChanged:Connect(function(ch)
          if not active or not track.Parent or not desktop.Visible then releaseSlider() return end
          if ch == active or (mouse and ch.UserInputType == Enum.UserInputType.MouseMovement) then
              update(ch.Position.X)
          end
      end)
      ending = UIS.InputEnded:Connect(function(e)
          if e == active or (mouse and e.UserInputType == Enum.UserInputType.MouseButton1) then
              releaseSlider()
          end
      end)
      blur = UIS.WindowFocusReleased:Connect(releaseSlider)
      visibility = desktop:GetPropertyChangedSignal("Visible"):Connect(function()
          if not desktop.Visible then releaseSlider() end
      end)
      update(i.Position.X)
  end)
 elseif spec.kind=="input" or spec.kind=="readonly" then
  local box=make("TextBox",item,{Position=UDim2.new(1,-177,0,16),Size=UDim2.fromOffset(162,30),
   Text=tostring(spec.value or state[key] or ""),ClearTextOnFocus=false,BackgroundColor3=C.bg,BorderSizePixel=0,
   Font=Enum.Font.Gotham,TextColor3=C.text,TextSize=11,TextEditable=spec.kind~="readonly"});round(box);border(box)
  if spec.kind=="input" then
   refreshers[key]=function() if box.Parent then box.Text=tostring(state[key] or "") end end
   box.FocusLost:Connect(function()
    if key=="Menu Key" then
     local ok,k=pcall(function() return Enum.KeyCode[box.Text] end)
     if not ok or not k or k==Enum.KeyCode.Unknown then notice("Invalid KeyCode; keeping "..state[key]);box.Text=state[key];return end
    end
    set(key,box.Text)
   end)
  end
 elseif spec.kind=="choice" then
  local b=button(item,tostring(state[key]),{Position=UDim2.new(1,-165,0,16),Size=UDim2.fromOffset(150,30)})
  b.Activated:Connect(function()
   local i=table.find(spec.options,state[key]) or 1;set(key,spec.options[i%#spec.options+1])
  end)
 end
end
render=function()
 refreshers={}
 for _,v in ipairs(scroll:GetChildren()) do if v~=listLayout then v:Destroy() end end
 local q=string.lower(search.Text)
 local index=0
 for i,sec in ipairs(catalog) do
  if i==selected or q~="" then
   for _,spec in ipairs(sec.items) do
    if q=="" or string.find(string.lower(spec.key.." "..spec.desc),q,1,true) then index=index+1;newRow(spec,index) end
   end
  end
 end
 heading.Text=q~="" and ("Search ("..index..")") or catalog[selected].name:sub(5)
 subheading.Text=q~="" and "Matching features from every section" or catalog[selected].desc
 scroll.CanvasPosition=Vector2.zero
 for i,b in ipairs(navButtons) do b.BackgroundColor3=i==selected and C.hover or C.panel;b.TextColor3=i==selected and C.accent or C.muted end
 if index==0 then label(scroll,"No matching feature.",13,{Size=UDim2.new(1,-10,0,45),TextColor3=C.muted}) end
end
for i,section in ipairs(catalog) do
 local b=button(nav,section.name,{Size=UDim2.new(1,0,0,40),LayoutOrder=i,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left,BackgroundColor3=C.panel})
 make("UIPadding",b,{PaddingLeft=UDim.new(0,10)})
 table.insert(navButtons,b)
 b.Activated:Connect(function() selected=i;search.Text="";render() end)
end
callbacks["Custom Theme"]=function(v)
 C.accent=accentByTheme[v] or accentByTheme.Blue
 mark.BackgroundColor3=C.accent;ringStroke.Color=C.accent
 render()
end
callbacks["Menu Key"]=function(v) footerRight.Text=v.." · toggle menu" end
callbacks["Runtime"]=function(v) if not v then footerRight.Text=state["Menu Key"].." · toggle menu" end end
connect(search:GetPropertyChangedSignal("Text"),render)
minimize.Activated:Connect(function() desktop.Visible=false end)
close.Activated:Connect(function() desktop.Visible=false end)
local dragging=false;local dragStart,startPos
connect(dragSurface.InputBegan,function(i)
 if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=true;dragStart=i.Position;startPos=desktop.Position end
end)
connect(UIS.InputChanged,function(i)
 if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then
  local d=i.Position-dragStart;desktop.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
 end
end)
connect(UIS.InputEnded,function(i)
 if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end
end)
connect(UIS.InputBegan,function(i,processed)
 if UIS:GetFocusedTextBox() then return end
 if i.KeyCode.Name==state["Menu Key"] then desktop.Visible=not desktop.Visible;return end
 if processed then return end
 if i.KeyCode==Enum.KeyCode.F then firePractice() end
 if i.KeyCode==Enum.KeyCode.R and trainerActive then ammo=30 end
 if i.KeyCode==Enum.KeyCode.C and enabled("Slide Hop") then
  local _,_,root=character()
  if root then root.AssemblyLinearVelocity=root.CFrame.LookVector*state["Slide Boost"]+Vector3.new(0,8,0) end
 end
 if i.UserInputType==Enum.UserInputType.MouseButton1 then
  if enabled("Click Teleport") and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
   local cam=localCamera();local m=UIS:GetMouseLocation();local ray=cam:ViewportPointToRay(m.X,m.Y)
   local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
   params.FilterDescendantsInstances=player.Character and {player.Character} or {}
   local r=Workspace:Raycast(ray.Origin,ray.Direction*500,params)
   if r then teleport(r.Position+Vector3.new(0,3,0)) end
  elseif not desktop.Visible then firePractice() end
 end
end)

stage="actualización"
-- Frame loop. All target references come exclusively from the local practice folder.
local visualClock=0
connect(RunService.RenderStepped,function(dt)
 local cam=localCamera(); if not cam then return end
 scale.Scale=math.clamp(math.min((cam.ViewportSize.X-28)/850,(cam.ViewportSize.Y-98)/570),.25,1)
 local now=os.clock();local ch,h,root=character()
 if h and root and h.Health>0 then
  saveHumanoid(h)
  if walkCustomized then h.WalkSpeed=state["Walk Speed"] end
  if jumpCustomized then h.UseJumpPower=true;h.JumpPower=state["Jump Boost"] end
  if enabled("Invisibility") or enabled("Invisible Arms") then
   for _,p in ipairs(ch:GetDescendants()) do
    if p:IsA("BasePart") then
     local n=string.lower(p.Name)
     local hide=enabled("Invisibility") or (enabled("Invisible Arms") and (n:find("arm") or n:find("hand")))
     if hide then
      if visibilitySaved[p]==nil then visibilitySaved[p]=p.LocalTransparencyModifier end
      p.LocalTransparencyModifier=1
     end
    end
   end
  end
  if enabled("Noclip") and ch then
   for _,p in ipairs(ch:GetDescendants()) do if p:IsA("BasePart") then
    if collisionSaved[p]==nil then collisionSaved[p]=p.CanCollide end;p.CanCollide=false
   end end
  end
  if enabled("Fly") and not freeCamState then
   root.AssemblyLinearVelocity=Vector3.zero
   root.CFrame=root.CFrame+moveVector(cam)*state["Fly Speed"]*dt
  end
  if enabled("Auto Strafe") and not freeCamState then
   local v=root.CFrame.RightVector*math.sin(now*6)*state["Auto Strafe Speed"]
   root.AssemblyLinearVelocity=Vector3.new(v.X,root.AssemblyLinearVelocity.Y,v.Z)
  end
  if enabled("Bunnyhop") and UIS:IsKeyDown(Enum.KeyCode.Space) and h.FloorMaterial~=Enum.Material.Air then h.Jump=true end
  if enabled("Spinbot") then root.CFrame=root.CFrame*CFrame.Angles(0,dt*10,0) end
  if enabled("Anti Void") and root.Position.Y<Workspace.FallenPartsDestroyHeight+18 then teleport(origin or Vector3.new(0,20,0)) end
  if enabled("Anti Fling") and root.AssemblyLinearVelocity.Magnitude>150 then root.AssemblyLinearVelocity=Vector3.zero end
  local target=bestTarget()
  if target and (enabled("Smart Orbit Target") or enabled("Target Strafe")) then
   local a=now*state["Orbit Speed"];local p=target.pos+Vector3.new(math.cos(a)*state["Orbit Radius"],0,math.sin(a)*state["Orbit Radius"])
   root.CFrame=CFrame.lookAt(p,target.pos);root.AssemblyLinearVelocity=Vector3.zero
  end
 end
 if freeCamState then
  local f=freeCamState
  if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) and not UIS:GetFocusedTextBox() then
   local mouseDelta=UIS:GetMouseDelta();f.yaw=f.yaw-mouseDelta.X*.003;f.pitch=math.clamp(f.pitch-mouseDelta.Y*.003,-1.5,1.5)
  end
  cam.CFrame=CFrame.new(f.pos)*CFrame.fromOrientation(f.pitch,f.yaw,0)
  f.pos=f.pos+moveVector(cam)*state["Fly Speed"]*dt
  cam.CFrame=CFrame.new(f.pos)*CFrame.fromOrientation(f.pitch,f.yaw,0)
 end
 for _,d in ipairs(targets) do
  if d.model.Parent then
   local new=d.base+(enabled("Moving Dummies") and Vector3.new(math.sin(now*1.25+d.index)*2.5,0,math.cos(now*.75+d.index)*1.2) or Vector3.zero)
   d.velocity=(new-d.pos)/math.max(dt,.001);d.pos=new
   for n,p in pairs(d.parts) do
    p.CFrame=CFrame.new(d.pos+d.offsets[n][1])
    p.Size=d.offsets[n][2]*(enabled("Hitbox Expander") and 1.65 or 1)
   end
  end
 end
 if arenaFolder then
  for _,p in ipairs(arenaFolder:GetChildren()) do
   if p:IsA("BasePart") and p.Name=="PracticeMine" then p.Transparency=enabled("Reveal Hidden Mines") and .15 or 1 end
  end
 end
 local d=bestTarget()
 local aim=enabled("Aimbot") or enabled("Smoothlock") or enabled("Target Lock") or enabled("Auto Aim") or enabled("Flickbot")
  or enabled("Legitbot") or enabled("Sticky Aim") or enabled("Sticky Target Lock") or enabled("Aim Snap")
 if d and aim and not desktop.Visible and not freeCamState then
  local p=leadPoint(d)
  if enabled("Aim Shake") then p=p+Vector3.new(math.sin(now*25)*.1,math.cos(now*22)*.1,0) end
  local desired=CFrame.lookAt(cam.CFrame.Position,p)
  local smoothing=state["Aimbot Smoothness"]*(enabled("Legitbot") and 1.6 or 1)
  local alpha=(enabled("Aim Snap") or enabled("Flickbot")) and 1 or 1-math.exp(-dt*60/math.max(1,smoothing))
  cam.CFrame=cam.CFrame:Lerp(desired,alpha)
 end
 if enabled("Spectator") and d and not freeCamState then
  cam.CameraType=Enum.CameraType.Scriptable
  cam.CFrame=CFrame.lookAt(d.pos+Vector3.new(8,5,12),d.pos)
 end
 if not desktop.Visible and trainerActive then
  if enabled("Auto Fire") or (enabled("Triggerbot") and pointTarget()) then firePractice() end
 end
 cross.Visible=enabled("Custom Crosshair") or enabled("Move Crosshair")
 local c=cameraCenter()
 if d and enabled("Move Crosshair") then local a,vis=project(leadPoint(d));if vis then c=a end end
 cross.Position=UDim2.fromOffset(c.X,c.Y)
 for _,piece in ipairs(cross:GetChildren()) do
  if piece:IsA("Frame") then piece.BackgroundColor3=now<firePulse and C.amber or C.good end
 end
 ring.Visible=enabled("FOV Visible") and trainerActive
 local radius=state["FOV Radius"]
 ring.Size=UDim2.fromOffset(radius*2,radius*2)
 trainerHud.Visible=trainerActive
 trainerHud.Text=string.format("  TRAINING   %d/%d hits   •   Ammo %d/30   •   F: fire   R: reload%s",hits,shots,ammo,
  enabled("Runtime") and string.format("   •   %ds",math.floor(now-started)) or "")
 if enabled("Streamer Mode") then trainerHud.Text="  TRAINING • Local simulation" end
 if enabled("Runtime") then footerRight.Text=string.format("%s  |  %ds",state["Menu Key"],math.floor(now-started)) end
 visualClock=visualClock+dt
 local updateInterval=enabled("FPS Boost") and .12 or .05
 if visualClock>=updateInterval then
  visualClock=0;drawTargetVisuals()
 end
 updatePerformance(dt)
end)
perf.Visible=false;map.Visible=false;ring.Visible=false;trainerHud.Visible=false
stage="lista de opciones"
render()
notice("Ready • "..sectionCount().." menu entries • Spawn Aim Trainer to begin")

gui:SetAttribute("Ready",true)
status.Size=UDim2.fromOffset(152,32)
status.Text="IBIS | Centrar menú"
status.Activated:Connect(function()
 gui.Enabled=true
 desktop.Position=UDim2.fromScale(.5,.5)
 desktop.Visible=true
end)
desktop:GetPropertyChangedSignal("Visible"):Connect(function()
 status.Text=desktop.Visible and "IBIS | Centrar menú" or "IBIS | Abrir menú"
end)
end
local ok,err=xpcall(boot,function(message)
 return tostring(message).." / "..debug.traceback()
end)
if not ok then
 status.Size=UDim2.new(.93,0,0,115)
 status.BackgroundColor3=Color3.fromRGB(114,29,44)
 status.Text="IBIS | Error en "..stage.." | "..string.sub(tostring(err),1,240)
 warn("[IBIS] "..stage.." "..tostring(err))
end
