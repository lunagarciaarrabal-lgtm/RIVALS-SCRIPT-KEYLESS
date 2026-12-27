-- Ω Omega Hub V5.4.1  |  Roblox Studio
-- Derivado del cliente V5.3 y del tablero de práctica. Los modos de juego solo operan en fichas del menú.
-- La solicitud opcional de traslado necesita el compañero de servidor de esta versión.
local function copyTable(source)
    local result = {}
    for key, value in pairs(source) do
        result[key] = value
    end
    return result
end

local function clearTable(source)
    for key in pairs(source) do
        source[key] = nil
    end
end

local function clamp(value, minimum, maximum)
    if minimum > maximum then
        error("minimum must be less than or equal to maximum", 2)
    end
    if value < minimum then return minimum end
    if value > maximum then return maximum end
    return value
end
local Modes={
    {"assist","Aimbot",140,130},{"silent","Silent Aim",192,85},{"soft","Smoothlock",256,105},
    {"flick","Flickbot",25,65},{"sticky","Sticky Aim",328,40}
}
local Tint={
    {"skeleton","Skeleton",159},{"box","Box",135},{"highlight","Highlights",95},
    {"filled","Filled",185},{"names","Nombres",38},{"healthBar","Barra de vida",117},
    {"hpText","Texto de vida",80},{"headDot","Head Dot",0},{"distance","Distancia",45},
    {"arrows","Flechas",32},{"trace","Tracer",8},{"look","Dirección",310},
    {"bullet","Bullet ESP",195},{"tracers","Bullet Tracers",159},{"radar","Minimapa",190},
    {"mapNames","Nombres del mapa",145},{"npc","NPC",59},{"mines","Minas",30},
    {"team","Team Check",135},{"wall","Wall Check",265},{"watch","Espectador",12},
    {"mod","Mod Detector",325},{"anomaly","Hacker Detector",340}
}
local Names={"Nova","Eco","Lux","Axi","Sol","Río","Mia","Zen"}
local parts={"Body","Head","Random"}
local Default54={
    assistPower=100,softSmooth=75,flickPower=100,flickSmooth=0,stickyPower=100,stickySmooth=55,
    silentChance=100,silentPart=1,softPart=1,stickyPart=1,
    auraDist=48,farmRadius=650,glow=100,alpha=0,spinRate=320,slideX=190,jumpX=100,
    neckLen=14,gravPct=100,glass=80,bass=0,mids=0,treble=0,triggerHz=4,fireHz=4,
    duration=30,freeSpeed=200,freeZoom=155,freeFov=70,parryMs=0,queueMode=1,serverId="",
    customBg="#050E10",customBtn="#162E28",customAccent="#6FFA92",oldTheme=4,
    contrast=0,saturation=0,brightness3d=2,camDist=12,panTime=8,panAngle=20,emoteId="",
    emoteSpeed=100,emoteZoom=100,emoteYaw=180
}
for _,def in ipairs(Modes) do
    local id=def[1]
    Default54[id.."Hue"]=def[3]
    Default54[id.."R"]=def[4]
end
for _,id in ipairs({"fling","tp","assist","soft","sticky","flick","farm"}) do Default54[id.."Who"]=1 end
for _,id in ipairs({"silent","project","knife","orbit","peek"}) do Default54[id.."List"]=0 end
for _,d in ipairs(Tint) do Default54["ink_"..d[1]]=d[3] end
local function hasBit(mask,i)
    return math.floor(mask/2^(i-1))%2==1
end
local function serverFormat(s)
    return type(s)=="string" and #s==36 and s:match("^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$")~=nil
end


local function originalTheme()
    local settings,v44={},{}
local themes = {
    {name = "Crimson", background = Color3.fromRGB(18,18,27), button = Color3.fromRGB(43,43,56), on = Color3.fromRGB(165,35,65), accent = Color3.fromRGB(255,45,75), title = Color3.fromRGB(255,65,95), holder = Color3.fromRGB(32,32,43), track = Color3.fromRGB(70,70,85)},
    {name = "Ocean", background = Color3.fromRGB(15,24,39), button = Color3.fromRGB(34,48,69), on = Color3.fromRGB(27,90,158), accent = Color3.fromRGB(72,158,255), title = Color3.fromRGB(125,190,255), holder = Color3.fromRGB(23,36,55), track = Color3.fromRGB(57,77,104)},
    {name = "Violet", background = Color3.fromRGB(24,18,35), button = Color3.fromRGB(52,42,70), on = Color3.fromRGB(108,58,164), accent = Color3.fromRGB(185,110,255), title = Color3.fromRGB(208,163,255), holder = Color3.fromRGB(39,30,55), track = Color3.fromRGB(80,65,101)},
    {name = "Emerald", background = Color3.fromRGB(15,30,27), button = Color3.fromRGB(34,54,49), on = Color3.fromRGB(20,105,73), accent = Color3.fromRGB(85,235,135), title = Color3.fromRGB(122,241,163), holder = Color3.fromRGB(25,43,38), track = Color3.fromRGB(58,85,75)},
    {name = "Amber", background = Color3.fromRGB(33,25,17), button = Color3.fromRGB(61,49,35), on = Color3.fromRGB(139,85,25), accent = Color3.fromRGB(255,177,70), title = Color3.fromRGB(255,208,130), holder = Color3.fromRGB(44,34,25), track = Color3.fromRGB(90,72,48)},
    {name = "Mono", background = Color3.fromRGB(20,20,23), button = Color3.fromRGB(47,47,51), on = Color3.fromRGB(82,82,91), accent = Color3.fromRGB(220,220,228), title = Color3.fromRGB(240,240,245), holder = Color3.fromRGB(34,34,39), track = Color3.fromRGB(75,75,82)}
}
local function normalizedHex(value, fallback)
    if type(value) ~= "string" then return fallback end
    value = value:gsub("^#", ""):upper()
    if #value ~= 6 or not value:match("^%x%x%x%x%x%x$") then return fallback end
    return value
end
local function hexColor(value)
    return Color3.fromRGB(tonumber(value:sub(1,2),16), tonumber(value:sub(3,4),16), tonumber(value:sub(5,6),16))
end
themes[7] = {name = "Custom"}
local function theme()
    if settings.Theme ~= 7 then return themes[settings.Theme] or themes[1] end
    local key = settings.CustomBackground .. settings.CustomButton .. settings.CustomAccent
    if v44.customKey ~= key then
        local bg, btn, accent = hexColor(settings.CustomBackground), hexColor(settings.CustomButton), hexColor(settings.CustomAccent)
        v44.customTheme = {name = "Custom", background = bg, button = btn, accent = accent,
            on = btn:Lerp(accent, 0.55), title = accent, holder = bg:Lerp(btn, 0.7), track = btn:Lerp(Color3.new(1,1,1), 0.2)}
        v44.customKey = key
    end
    return v44.customTheme
end


    return function(p)
        settings.Theme=p.oldTheme
        settings.CustomBackground=normalizedHex(p.customBg,"050E10")
        settings.CustomButton=normalizedHex(p.customBtn,"162E28")
        settings.CustomAccent=normalizedHex(p.customAccent,"6FFA92")
        return theme()
    end
end
local function newScene(me,record)
    local settings,v47={},{}
    local active=true
    local function allowScene() return active end
    local Lighting = game:GetService("Lighting")
    local scene = {zoom=false, lighting=false, fullbright=false, correction=false, cinema=false}
    local savedLighting, appliedLighting = {}, {}
    local zoomSaved, zoomApplied, correction, shot
    local sceneRefresh = {}
    -- Restore only properties still matching our last write, so unrelated edits survive.
    local function lightingProperty(key,value)
        if value==nil then
            if appliedLighting[key]~=nil then
                if Lighting[key]==appliedLighting[key] then Lighting[key]=savedLighting[key] end
                savedLighting[key],appliedLighting[key]=nil,nil
            end
        elseif appliedLighting[key]~=value then
            if appliedLighting[key]==nil or Lighting[key]~=appliedLighting[key] then savedLighting[key]=Lighting[key] end
            Lighting[key]=value
            appliedLighting[key]=Lighting[key]
        end
    end
    local function setZoomRange(minimum,maximum)
        -- Set in a safe order even when both existing limits are lower/higher.
        me.CameraMinZoomDistance=0.5
        me.CameraMaxZoomDistance=maximum
        me.CameraMinZoomDistance=minimum
    end
    local function restoreZoom()
        if zoomSaved and zoomApplied then
            if me.CameraMinZoomDistance==zoomApplied.min and me.CameraMaxZoomDistance==zoomApplied.max then
                setZoomRange(zoomSaved.min,zoomSaved.max)
            end
        end
        zoomSaved,zoomApplied=nil,nil
    end
    local function stopShot()
        if not shot then return end
        local old=shot
        shot=nil
        v47.sceneBusy = false
        if old.cam and old.cam.Parent and old.cam.CameraType==Enum.CameraType.Scriptable then
            if old.last and old.cam.CFrame==old.last then old.cam.CFrame=old.original end
            old.cam.CameraType=old.kind
        end
    end
    function v47.stopScene()
        for k in pairs(scene) do scene[k]=false end
        local function restore(fn,...)
            local ok,err=pcall(fn,...)
            if not ok then record("Scene restoration: "..tostring(err),true) end
        end
        restore(restoreZoom)
        restore(stopShot)
        for _,key in ipairs({"Brightness","ClockTime","Ambient","OutdoorAmbient","GlobalShadows"}) do restore(lightingProperty,key,nil) end
        if correction then restore(function() correction:Destroy() end);correction=nil end
        for _,refresh in ipairs(sceneRefresh) do refresh() end
    end
    function v47.applyScene()
        if not allowScene() then
            if scene.zoom or scene.lighting or scene.fullbright or scene.correction or scene.cinema or zoomSaved or next(appliedLighting) or correction or shot then v47.stopScene() end
            return
        end
        local ok,err=pcall(function()
            if scene.zoom then
                local target=settings.ZoomDistance
                if not zoomSaved then zoomSaved={min=me.CameraMinZoomDistance,max=me.CameraMaxZoomDistance} end
                if not zoomApplied or zoomApplied.max~=target then
                    setZoomRange(target,target)
                    zoomApplied={min=me.CameraMinZoomDistance,max=me.CameraMaxZoomDistance}
                end
            else restoreZoom() end
            lightingProperty("Brightness",scene.fullbright and 3 or (scene.lighting and settings.SceneBrightness or nil))
            lightingProperty("ClockTime",scene.lighting and settings.SceneHour or nil)
            lightingProperty("Ambient",scene.fullbright and Color3.fromRGB(180,180,180) or nil)
            lightingProperty("OutdoorAmbient",scene.fullbright and Color3.fromRGB(180,180,180) or nil)
            -- false is an explicit value, not a missing value in Lua.
            if scene.fullbright then lightingProperty("GlobalShadows",false) else lightingProperty("GlobalShadows",nil) end
            if scene.correction then
                if not correction then correction=Instance.new("ColorCorrectionEffect");correction.Name="Omega54ColorPreview";correction.Parent=Lighting end
                correction.Brightness=settings.CCBr/100
                correction.Contrast=settings.CCContrast/100
                correction.Saturation=settings.CCSaturation/100
            elseif correction then correction:Destroy();correction=nil end
            if scene.cinema then
                local cam=workspace.CurrentCamera
                if shot and cam~=shot.cam then stopShot();scene.cinema=false end
                if scene.cinema and not shot and cam then
                    shot={cam=cam,kind=cam.CameraType,original=cam.CFrame,elapsed=0,seconds=settings.CinemaSeconds,angle=math.rad(settings.CinemaAngle)}
                    v47.sceneBusy = true
                    cam.CameraType=Enum.CameraType.Scriptable
                    shot.last=cam.CFrame
                end
            else stopShot() end
        end)
        if not ok then record("Scene: "..tostring(err),true);v47.stopScene() end
        for _,refresh in ipairs(sceneRefresh) do refresh() end
    end
    function v47.animate(dt)
        if shot then
            if not allowScene() or workspace.CurrentCamera~=shot.cam or shot.cam.CameraType~=Enum.CameraType.Scriptable then
                scene.cinema=false;stopShot()
                for _,refresh in ipairs(sceneRefresh) do refresh() end
            else
                shot.elapsed=shot.elapsed+dt
                local t=clamp(shot.elapsed/shot.seconds,0,1)
                local angle=math.sin(t*math.pi)*shot.angle
                shot.cam.CFrame=shot.original*CFrame.Angles(0,angle,0);shot.last=shot.cam.CFrame
                if t>=1 then scene.cinema=false;stopShot();for _,refresh in ipairs(sceneRefresh) do refresh() end end
            end
        end

    end
    function v47.sync(p,f)
        settings.ZoomDistance=p.camDist
        settings.SceneHour=p.hour
        settings.SceneBrightness=p.brightness3d
        settings.CinemaSeconds=p.panTime;settings.CinemaAngle=p.panAngle
        settings.CCBr=0;settings.CCContrast=p.contrast;settings.CCSaturation=p.saturation
        scene.zoom=f.liveZoom;scene.lighting=f.liveLight;scene.correction=f.liveCC
        scene.fullbright=f.liveLight and f.full
        v47.applyScene()
    end
    function v47.pan() scene.cinema=not scene.cinema;v47.applyScene() end
    return v47
end
local originalPreview=(
-- V5.1 private emote preview. Uses only a sanitized local avatar in a viewport.
-- Does not call the live avatar's Animator, change inventory or send requests.
function(ctx)
    local api = {}
    local player, run, gui = ctx.Player, ctx.RunService, ctx.Gui
    local alive, sessionId, session = true, 0, nil
    local selected, selectedLabel, filter = nil, nil, ""
    local speed, loop, yaw, distance = 1, false, 180, 1
    local candidates, connections, controls = {}, {}, {}
    local status, holder, refresh
    local message, phase = "OFF. Choose an available Animation or enter its asset ID.", "off"
    local LIMIT = {scan=4096, results=64, avatarNodes=768, parts=128, joints=192, bones=256, loadSeconds=10}

    local function finite(value)
        return type(value)=="number" and value==value and math.abs(value)<math.huge
    end
    local function clamp(value, lower, upper) return math.max(lower, math.min(upper, value)) end
    local function read(object, key)
        local ok, value = pcall(function() return object[key] end)
        if ok then return value end
        return nil
    end
    local function assetId(value)
        if type(value)=="number" then
            if not finite(value) or value<1 or value%1~=0 or value>9007199254740991 then return nil end
            value=string.format("%.0f", value)
        end
        if type(value)~="string" or #value>64 then return nil end
        value=value:match("^%s*(.-)%s*$")
        local digits=value:match("^rbxassetid://(%d+)$") or value:match("^(%d+)$")
        if not digits or #digits>20 then return nil end
        digits=digits:gsub("^0+", "")
        if digits=="" then return nil end
        return "rbxassetid://"..digits
    end
    local function validFrame(frame)
        if typeof(frame)~="CFrame" then return false end
        for _,n in ipairs({frame:GetComponents()}) do if not finite(n) then return false end end
        return true
    end
    local function enabled()
        return alive and ctx.Active() and ctx.Enabled()
            and (not ctx.WindowFocused or ctx.WindowFocused())
    end
    local function tell(text, nextPhase, notify)
        message=tostring(text)
        if nextPhase then phase=nextPhase end
        if status and status.Parent then status.Text=message end
        if notify and ctx.Notify then ctx.Notify(message) end
        if refresh then refresh() end
    end
    local function disconnect(list)
        for _,connection in ipairs(list) do pcall(function() connection:Disconnect() end) end
        for i=#list,1,-1 do list[i]=nil end
    end
    local function dispose(object)
        if object then pcall(function() object:Destroy() end) end
    end
    local function destroySession()
        local old=session
        session=nil
        if old then
            old.cancelled=true
            if old.loader and type(task.cancel)=="function" and old.loader~=coroutine.running() then
                pcall(task.cancel,old.loader)
            end
            if old.track then pcall(function() old.track:Stop(0) end); dispose(old.track) end
            dispose(old.animation)
            dispose(old.viewport)
        end
        if holder and holder.Parent then holder.Text="Selecciona una animación y pulsa Ver." end
    end
    function api.Stop()
        sessionId=sessionId+1
        destroySession()
        tell("Vista previa detenida.", "off")
    end
    function api.Destroy()
        if not alive then return end
        api.Stop()
        alive=false
        disconnect(connections)
        candidates={}
    end
    if ctx.RegisterCleanup then ctx.RegisterCleanup(api.Destroy) end

    local function connect(signal, callback)
        if not signal then return end
        local connection=signal:Connect(function(...)
            if not alive then return end
            local ok, err=pcall(callback, ...)
            if not ok then
                sessionId=sessionId+1;destroySession()
                tell("Preview stopped: "..tostring(err), "error", true)
            end
        end)
        connections[#connections+1]=connection
        return connection
    end
    local function childless(object)
        if type(Instance.fromExisting)~="function" then return nil end
        local ok, copy=pcall(Instance.fromExisting, object)
        if not ok or not copy then return nil end
        if copy==object then return nil end
        if #copy:GetChildren()~=0 or copy.ClassName~=object.ClassName then dispose(copy);return nil end
        copy.Parent=nil
        return copy
    end
    local function copyProperties(source, target, names)
        for _,name in ipairs(names) do
            local value=read(source,name)
            if value~=nil then pcall(function() target[name]=value end) end
        end
    end
    local visuals={
        SpecialMesh={"MeshType","MeshId","TextureId","Scale","Offset","VertexColor"},
        BlockMesh={"Scale","Offset","VertexColor"},
        CylinderMesh={"Scale","Offset","VertexColor"},
        Decal={"Texture","Color3","Transparency","Face","ZIndex"},
        Texture={"Texture","Color3","Transparency","Face","StudsPerTileU","StudsPerTileV","OffsetStudsU","OffsetStudsV"},
        SurfaceAppearance={"ColorMap","MetalnessMap","NormalMap","RoughnessMap","AlphaMode","Color"},
        Shirt={"ShirtTemplate","Color3"}, Pants={"PantsTemplate","Color3"}, ShirtGraphic={"Graphic","Color3"},
        BodyColors={"HeadColor3","LeftArmColor3","RightArmColor3","LeftLegColor3","RightLegColor3","TorsoColor3"}
    }
    local skip={Tool=true,Script=true,LocalScript=true,ModuleScript=true,Animator=true,AnimationController=true}
    local function makeAvatar(character)
        if not character or not character.Parent or character~=player.Character then return nil,"Local character unavailable." end
        local originalRoot=character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
        if not originalRoot or not originalRoot:IsA("BasePart") or not validFrame(originalRoot.CFrame) then return nil,"Avatar root unavailable." end
        local nodes, queue, cursor={},character:GetChildren(),1
        while cursor<=#queue do
            if cursor>LIMIT.avatarNodes then return nil,"Avatar exceeds the preview object limit." end
            local object=queue[cursor];cursor=cursor+1
            if not skip[object.ClassName] then
                nodes[#nodes+1]=object
                for _,child in ipairs(object:GetChildren()) do
                    if #queue>=LIMIT.avatarNodes then return nil,"Avatar exceeds the preview object limit." end
                    queue[#queue+1]=child
                end
            end
        end
        local model=Instance.new("Model");model.Name="LocalEmoteAvatar"
        local map, partCount, jointCount, boneCount={},0,0,0
        local fallback=false
        local ok, err=pcall(function()
            for _,object in ipairs(nodes) do
                if object:IsA("BasePart") and not object:IsA("Terrain") then
                    partCount=partCount+1
                    if partCount>LIMIT.parts then error("Avatar exceeds the preview part limit.") end
                    if not validFrame(object.CFrame) then error("Avatar contains an invalid pose.") end
                    local size=object.Size
                    if typeof(size)~="Vector3" or not finite(size.X) or not finite(size.Y) or not finite(size.Z)
                        or size.X<=0 or size.Y<=0 or size.Z<=0 or math.max(size.X,size.Y,size.Z)>256 then
                        error("Avatar contains unsupported geometry dimensions.")
                    end
                    local part=childless(object)
                    if not part then
                        part=Instance.new("Part")
                        if object:IsA("MeshPart") then fallback=true end
                        copyProperties(object,part,{"Size","Color","Material","Transparency","Reflectance"})
                        if object:IsA("Part") then copyProperties(object,part,{"Shape"}) end
                    end
                    part.Name=object.Name
                    part.CFrame=originalRoot.CFrame:ToObjectSpace(object.CFrame)
                    part.Anchored=object==originalRoot
                    part.CanCollide,part.CanTouch,part.CanQuery=false,false,false
                    part.LocalTransparencyModifier=0
                    -- First-person local transparency does not hide the preview avatar.
                    -- Original Transparency (including the invisible root) is preserved.
                    part.Parent=model
                    map[object]=part
                end
            end
            if partCount<2 or not map[originalRoot] then error("Avatar has no compatible render rig.") end
            model.PrimaryPart=map[originalRoot]
            for _,object in ipairs(nodes) do
                local parent=map[object.Parent]
                if object:IsA("Bone") and parent then
                    boneCount=boneCount+1
                    if boneCount>LIMIT.bones then error("Avatar exceeds the preview bone limit.") end
                    local bone=Instance.new("Bone");bone.Name=object.Name
                    copyProperties(object,bone,{"CFrame","Transform"});bone.Parent=parent;map[object]=bone
                elseif object:IsA("Attachment") and parent and parent:IsA("BasePart") then
                    local attachment=Instance.new("Attachment");attachment.Name=object.Name
                    copyProperties(object,attachment,{"CFrame"});attachment.Parent=parent;map[object]=attachment
                elseif visuals[object.ClassName] then
                    local clothing=object.ClassName=="Shirt" or object.ClassName=="Pants" or object.ClassName=="ShirtGraphic" or object.ClassName=="BodyColors"
                    if parent or (clothing and object.Parent==character) then
                        local copy=childless(object)
                        if object.ClassName=="SurfaceAppearance" then
                            -- Protected map properties cannot be reconstructed by
                            -- ordinary scripts. An empty appearance would hide
                            -- useful textures, so omit it if childless copy fails.
                            if not copy then fallback=true end
                        else
                            copy=copy or Instance.new(object.ClassName)
                            copyProperties(object,copy,visuals[object.ClassName])
                        end
                        if copy then copy.Name=object.Name;copy.Parent=parent or model end
                    end
                elseif object.ClassName=="WrapLayer" or object.ClassName=="WrapTarget" then
                    fallback=true
                end
            end
            for _,object in ipairs(nodes) do
                if object:IsA("Motor6D") or object:IsA("Weld") then
                    local first,second=map[read(object,"Part0")],map[read(object,"Part1")]
                    if first and second and first~=second then
                        jointCount=jointCount+1
                        if jointCount>LIMIT.joints then error("Avatar exceeds the preview joint limit.") end
                        local joint=Instance.new(object.ClassName);joint.Name=object.Name
                        -- Build joints from scratch; no references to live avatar parts survive.
                        joint.Part0,joint.Part1=first,second
                        copyProperties(object,joint,{"C0","C1"})
                        if object:IsA("Motor6D") then joint.Transform=CFrame.new() end
                        joint.Parent=map[object.Parent] or first
                    end
                end
            end
            if jointCount==0 and boneCount==0 then error("Avatar has no compatible joints for an emote preview.") end
            local originalHumanoid=character:FindFirstChildOfClass("Humanoid")
            local humanoid=Instance.new("Humanoid");humanoid.Name="Humanoid"
            if originalHumanoid then copyProperties(originalHumanoid,humanoid,{"RigType","HipHeight"}) end
            humanoid.AutoRotate=false
            pcall(function() humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end)
            humanoid.Parent=model
            local animator=Instance.new("Animator");animator.Name="LocalPreviewAnimator";animator.Parent=humanoid
            map.animator=animator
        end)
        if not ok then dispose(model);return nil,tostring(err) end
        return {model=model,animator=map.animator,parts=partCount,joints=jointCount,bones=boneCount,approximate=fallback}
    end
    local function cameraView(state)
        local radius=math.max(2,state.radius or 4)*distance
        local angle=math.rad(yaw)
        local center=state.center or Vector3.new(0,1.5,0)
        state.camera.CFrame=CFrame.lookAt(center+Vector3.new(math.sin(angle)*radius,0.3*radius,math.cos(angle)*radius),center)
    end
    function api.SetView(newYaw,newDistance)
        if not finite(newYaw) or not finite(newDistance) or newDistance<0.6 or newDistance>2 then return false,"Invalid preview view." end
        yaw,distance=newYaw%360,newDistance
        if session then cameraView(session) end
        return true
    end
    function api.SetSpeed(value)
        if not finite(value) or value<0.25 or value>2 then return false,"Speed must be between 0.25 and 2." end
        speed=value
        if session and session.track and phase=="playing" then pcall(function() session.track:AdjustSpeed(speed) end) end
        if refresh then refresh() end
        return true
    end
    function api.SetLoop(value)
        if type(value)~="boolean" then return false,"Loop requires true or false." end
        loop=value
        if session and session.track then pcall(function() session.track.Looped=loop end) end
        if refresh then refresh() end
        return true
    end
    function api.SelectAnimation(value,label)
        local id=assetId(value)
        if not id then return false,"Use a positive animation ID or rbxassetid://ID (not a URL)." end
        api.Stop()
        selected=id
        selectedLabel=type(label)=="string" and label:sub(1,100) or id
        tell("Selected "..selectedLabel..". Press PLAY to request a private preview.","off")
        return true
    end
    function api.Rescan(query)
        if not alive then return {} end
        if query~=nil then
            if type(query)~="string" or #query>100 then return nil,"Filter is limited to 100 characters." end
            filter=query:lower()
        end
        local result,seen,queue={}, {}, {}
        if ctx.ReplicatedStorage then queue[#queue+1]=ctx.ReplicatedStorage end
        if player.Character then queue[#queue+1]=player.Character end
        local cursor,truncated=1,false
        while cursor<=#queue do
            if cursor>LIMIT.scan or #result>=LIMIT.results then truncated=true;break end
            local object=queue[cursor];cursor=cursor+1
            if object:IsA("Animation") then
                local id=assetId(read(object,"AnimationId"))
                local path=object:GetFullName()
                if id and not seen[id] and (filter=="" or path:lower():find(filter,1,true) or id:find(filter,1,true)) then
                    seen[id]=true
                    result[#result+1]={id=id,label=path:sub(1,150).." | "..id}
                end
            end
            -- Animation children of Animate scripts can be read without running
            -- or inspecting the script itself. Discovery reads instances only.
            for _,child in ipairs(object:GetChildren()) do
                if #queue>=LIMIT.scan then truncated=true;break end
                queue[#queue+1]=child
            end
        end
        table.sort(result,function(a,b) return a.label<b.label end)
        candidates=result
        api.scanTruncated=truncated
        if refresh then refresh() end
        return api.GetCandidates(),truncated and "Scan limit reached; narrow the filter." or nil
    end
    function api.GetCandidates()
        local result={}
        for _,item in ipairs(candidates) do result[#result+1]={id=item.id,label=item.label} end
        return result
    end
    local function fail(state,text)
        if session~=state or state.token~=sessionId then return end
        sessionId=sessionId+1;destroySession();tell(text,"error",true)
    end
    local function buildViewport(avatar,state)
        local viewport=Instance.new("ViewportFrame")
        state.viewport=viewport
        viewport.Name="V51EmoteViewport"
        viewport.Size=UDim2.new(1,-8,1,-8);viewport.Position=UDim2.fromOffset(4,4)
        viewport.BackgroundColor3=Color3.fromRGB(18,21,30);viewport.BorderSizePixel=0
        viewport.Ambient=Color3.fromRGB(180,180,180);viewport.LightColor=Color3.new(1,1,1)
        viewport.LightDirection=Vector3.new(-1,-1,-1)
        local world=Instance.new("WorldModel");world.Name="LocalEmoteWorld";world.Parent=viewport
        local camera=Instance.new("Camera");camera.Name="LocalEmoteCamera";camera.FieldOfView=40;camera.Parent=viewport
        viewport.CurrentCamera=camera
        avatar.model.Parent=world
        viewport.Parent=holder
        holder.Text=""
        return viewport,world,camera
    end
    function api.Play()
        if not enabled() then return false,"Leave Safe Mode before previewing an emote." end
        if ctx.MenuOpen and not ctx.MenuOpen() then return false,"Open the hub menu to preview an emote." end
        if not selected then return false,"Select an Animation or enter an asset ID first." end
        api.Stop()
        local character=player.Character
        local avatar,reason=makeAvatar(character)
        if not avatar then tell(reason,"error",true);return false,reason end
        if ctx.BeforeEmotePreview then
            local ok,allowed=pcall(ctx.BeforeEmotePreview)
            if not ok or allowed==false then dispose(avatar.model);return false,"Preview is unavailable in this state." end
        end
        local state={token=sessionId,character=character,started=os.clock(),cancelled=false,
            approximate=avatar.approximate,parts=avatar.parts,animator=avatar.animator}
        session=state
        local ok,err=pcall(function()
            state.viewport,state.world,state.camera=buildViewport(avatar,state)
            local bounds,size=avatar.model:GetBoundingBox()
            state.center=bounds.Position
            state.radius=math.max(size.X,size.Y,size.Z)*1.6
            cameraView(state)
            state.animation=Instance.new("Animation");state.animation.Name="RequestedLocalEmote";state.animation.AnimationId=selected
        end)
        if not ok then dispose(avatar.model);fail(state,"Could not create preview: "..tostring(err));return false,tostring(err) end
        tell("LOADING "..selected..". Roblox must allow asset loading; rig compatibility needs visual verification.","loading")
        state.loader=task.spawn(function()
            local loaded,track=pcall(function() return state.animator:LoadAnimation(state.animation) end)
            if session~=state or state.token~=sessionId or state.cancelled then
                if loaded and track then pcall(function() track:Stop(0) end);dispose(track) end
                return
            end
            if not loaded or not track then fail(state,"Animation could not load; check asset access and rig compatibility.");return end
            state.track=track
            -- Length can remain zero while content is loading. Heartbeat starts it
            -- only after a finite positive length, and stops after the deadline.
        end)
        return true,"Loading requested; playback has not yet been verified."
    end
    function api.TogglePause()
        if not session or not session.track or (phase~="playing" and phase~="paused") then return false,"No active emote to pause." end
        local paused=phase~="paused"
        local ok=pcall(function() session.track:AdjustSpeed(paused and 0 or speed) end)
        if not ok then fail(session,"Could not change preview playback.");return false end
        tell(paused and "PAUSED. Private emote preview." or "PLAYING. Private emote preview.",paused and "paused" or "playing")
        return true
    end
    function api.GetState()
        return {phase=phase,playing=phase=="playing",paused=phase=="paused",loading=phase=="loading" or phase=="starting",
            selected=selected,selectedLabel=selectedLabel,speed=speed,loop=loop,yaw=yaw,distance=distance,
            candidates=#candidates,scanTruncated=api.scanTruncated==true,preview=session~=nil,
            approximate=session and session.approximate or false,parts=session and session.parts or 0,message=message}
    end
    refresh=function()
        if controls.selection then controls.selection.Text="EMOTE: "..(selectedLabel or "NONE") end
        if controls.speed then controls.speed.Text=string.format("EMOTE SPEED: %.2gx",speed) end
        if controls.loop then controls.loop.Text="EMOTE LOOP: "..(loop and "ON" or "OFF") end
        if controls.pause then controls.pause.Text=phase=="paused" and "RESUME LOCAL EMOTE" or "PAUSE LOCAL EMOTE" end
        if status then status.Text=message end
    end

    holder=ctx.Holder
    connect(player.CharacterAdded,function() api.Stop() end)
    if ctx.UIS then connect(ctx.UIS.WindowFocusReleased,function() api.Stop() end) end
    connect(run.Heartbeat,function()
        local state=session
        if not state then return end
        if not enabled() or (ctx.MenuOpen and not ctx.MenuOpen()) or state.character~=player.Character
            or not state.character.Parent or not state.viewport or not state.viewport.Parent then api.Stop();return end
        if phase=="loading" then
            local length=state.track and read(state.track,"Length")
            if finite(length) and length>0 then
                local ok=pcall(function() state.track.Looped=loop;state.track:Play(0.1,1,speed) end)
                if not ok then fail(state,"Animation loaded but could not play on the preview rig.");return end
                state.playRequested=os.clock();phase="starting"
            elseif os.clock()-state.started>=LIMIT.loadSeconds then
                fail(state,"Animation load timed out. The asset may be unavailable, private or incompatible.");return
            end
        end
        if phase=="starting" then
            if read(state.track,"IsPlaying")==true then
                tell("PLAYING. Private emote preview; check the rig visually."..(state.approximate and " Avatar appearance is simplified." or ""),"playing")
            elseif os.clock()-state.playRequested>=2 then
                fail(state,"Roblox did not start the preview animation.")
            end
        elseif phase=="playing" and read(state.track,"IsPlaying")==false then
            tell("ENDED. Press PLAY to restart the private preview.","ended")
        end
    end)
    -- El visor busca animaciones bajo demanda con Siguiente.
    refresh()
    return api
end
)
local bound=clamp
local function copy(t) local o={} for k,v in pairs(t) do o[k]=v end return o end
local function distance(a,b)
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2)
end
local function gameModel()
    local m={flags={},p={alias="JonIbis213",level=1,emblem=1,scale=100,opacity=98,hue=139,font=12,speed=100,fps=45,range=130,
        follow=65,lead=40,force=215,life=100,base=25,spread=5,radius=24,burst=36,
        orbit=48,gap=250,strafe=110,lockTime=250,zone=20,toss=1200,move=160,
        idle=30,next=3,reflect=3,maxSpeed=140,peek=600,shield=30,pulseSpeed=390,
        batch=5,target=1,map=1,ban=2,profile=1,menuKey=1,pattern=1,style=1},
        time=0,phase="play",phaseTime=0,paused=false,msg="",note=0,turn=0,wins=0,
        wallet=0,owed=0,room=1,visits=0,shots=0,hits=0,contacts=0,points=0,order=0,
        maps={"Prisma","Jardín","Delta"},tools={"Luz","Onda","Destello"},activeMap=1}
    local f,p=m.flags,m.p
    local extra={record=1,playSpeed=100,charmSize=10,charmX=20,charmY=0,hex="#FFB563",language=1,hud=1,tabs=1,effectsUI=1,accel=15,vSpeed=170,
        smooth=55,wobble=4,leadScale=100,chance=100,offsetX=0,offsetY=0,rate=100,
        maxDist=650,espSize=10,visibleHue=20,hiddenHue=270,teamHue=130,
        strafeRate=100,flight=170,walk=125,jumpPower=220,gravity=520,
        light=100,hour=12,song="",volume=30,wait=125,zoom=100,fovCam=70,crossHue=140,
        pointName="Punto",streak=0,elo=0,glory=0,keysFake=0,ticket=0,respDelay=2,fpsAlert=0,share=""
    }
    for _,k in ipairs({"activation","part","priority","rageTarget","kit","espMaster","names","healthBar","showMate",
        "sky","texture","triggerMode","specTarget","shoulder","view","cross","slot","device","rank","skin","wrap","charm","emote","theme","fontFace"}) do extra[k]=1 end
    for k,v in pairs(extra) do p[k]=v end
    local x={vx=0,vy=0,views={},cam={x=310,y=73},way={},ignore={},kits={},tuning={},log={},keys={},events={},
        replay={},clock=0,frame=0,damage=0,down=0,gap=0,shoot=0,burn=0,smog=0,dazzle=0,pose=0,
        vert=0,z=0,jumps=0,signal=0,push=0,delay=0,grace=0,train=0,score=0,bonus=0,
        traps={},well=0,revision=0,recent=0,stats=0,jumpWait=0,trail=0,free=0}
    m.x=x
    local function pos(b) return {x=b.x,y=b.y} end
    local function resetMotion()
        x.vx=0;x.vy=0;x.vert=0;x.z=0;x.jumps=0;x.push=0;x.grace=0;x.keys={};x.held=false;x.fall=0
    end
    local function warp(a)
        if not a then m.say("Guarda primero una posición.");return end
        resetMotion()
        m.hero.vx=0;m.hero.vy=0
        m.hero.x=bound(a.x,13,607);m.hero.y=bound(a.y,18,128)
        m.say("Posición actualizada")
    end
    local crosses
    local function allowed(b)
        return b and b.hp>0 and not x.ignore[b.id] and not (f.team and b.id==3)
            and not (f.npcOnly and b.id==2) and not (f.occlusion and crosses(m.hero,b))
    end
    local function anchor(b,mode)
        local part=p[(mode or "assist").."Part"] or p.part
        local head=f.head or part==2 or (part==3 and math.floor(m.time*4)%2==1)
        local dt=p.lead/1000
        if f.leadOn or f.assist2 then dt=dt+distance(m.hero,b)/p.pulseSpeed end
        dt=dt*p.leadScale/100
        return bound(b.x+(b.dx or b.vx)*dt,0,620),bound(b.y+(b.dy or b.vy)*dt-(head and 7 or 0),0,146)
    end
    local function jump()
        local limit=(f.double or f.doubleAll) and 2 or 1
        if x.z>0 and x.jumps>=limit and not f.jumpAll and not (f.coyote and x.grace>0) then
            if f.buffer then x.jumpWait=.18 end
            return
        end
        x.jumps=x.jumps+1;x.vert=p.jumpPower*p.jumpX/100;x.grace=0
        if f.doubleAll and x.jumps>=2 then x.jumps=0 end
        if f.slideHop then x.push=.22 end
        m.paused=false
    end
    local function rage()
        if p.rageTarget==1 and not (f.knife and p.knifeList>0) then m.say("Selecciona un Rage target.");return end
        local b
        if f.knife and p.knifeList>0 then
            for _,bot in ipairs(m.bots) do
                if allowed(bot) and hasBit(p.knifeList,bot.id) and (not b or distance(bot,m.hero)<distance(b,m.hero)) then b=bot end
            end
        elseif p.rageTarget>2 then b=m.bots[p.rageTarget-2] else
            for _,bot in ipairs(m.bots) do
                if allowed(bot) and (not b or distance(bot,m.hero)<distance(b,m.hero)) then b=bot end
            end
        end
        if not allowed(b) then m.say("Objetivo fuera de la ronda.");return end
        warp({x=b.x-b.facing*16,y=b.y})
        if f.knife then m.contact(b) end
    end
    local function resetRound()
        resetMotion()
        x.parries={};x.gap=0;x.pin=nil;x.keys={};x.mines=false;x.watching=false;x.train=0;x.traps={};x.delay=0;x.pending=false
        x.burn=0;x.smog=0;x.dazzle=0;x.shoot=0;x.trail=0;x.tour=nil;x.pose=0
        x.last={x=56,y=74};x.result=nil;x.fall=0;x.jumpWait=0;x.safe=pos(m.hero)
        if f.spawnHere and x.spawn then warp(x.spawn) end
        if f.rage then x.pending=true end
    end
    for key,value in pairs(Default54) do p[key]=value end
    local initial=copy(p)
    local profiles={}
    local function say(text)
        m.msg=tostring(text);m.note=3.4
        if x.log[1]~=text then table.insert(x.log,1,text);if #x.log>20 then table.remove(x.log) end end
        x.logIndex=1
    end
    m.say=say
    local function phase(name)
        m.phase=name;m.phaseTime=0
    end
    local function claim()
        if m.owed>0 then
            say("Premio de práctica  +"..m.owed)
            m.wallet=m.wallet+m.owed;m.owed=0
        else say("Sin premios pendientes") end
    end
    local function finish(won)
        if m.phase~="play" then return end
        if not won then x.death=pos(m.hero) end
        phase(won and "won" or "lost")
        if won then
            m.wins=m.wins+1;m.owed=m.owed+10
            if f.claim then claim() end
        end
        if f.autoReplay and m.action then m.action("replay") end
        say(won and "Victoria local  ·  +10 fichas" or "Fin de ronda  ·  pulsa Nueva")
    end
    local function start(same)
        m.turn=m.turn+1
        if not same then
            m.activeMap=f.vote and p.map or (m.turn-1)%3+1
            m.restricted=f.ban and p.ban or 0
        end
        m.wall=({314,392,220})[m.activeMap]
        m.top=({37,15,72})[m.activeMap]
        m.bottom=m.top+49
        m.hero={x=56,y=74,health=p.life,shield=p.shield,vx=0,vy=0}
        m.bots={}
        for i,name in ipairs({"NOVA","ECO","LUX","AXI"}) do
            local x=127+i*100
            local y=({34,100,51,110})[i]
            m.bots[i]={id=i,name=name,x=x,y=y,baseX=x,baseY=y,hp=100,vx=0,vy=0,mark=0,
                mod=i==2,guard=i==3,bounce=i==4,rate=({15,22,28,185})[i],facing=-1}
        end
        m.aim={x=220,y=42}
        m.keys={};m.cool={};m.pulses={};m.grenades=1;m.flashes=1;m.ammo=p.batch
        m.nextBot=2.8;m.ticks=0;m.afk=0;m.goalX=nil;m.goalY=nil;m.blink=0;m.hidden=f.burrow or f.peek or false;m.nextPull=0;m.zoneHit=0;m.special=nil
        m.stun=0;m.zoom=false;m.scopeEnd=0;m.tool=m.restricted==1 and 2 or 1
        m.other=nil;m.equip=0;m.reload=0;m.queue=0;m.restore=nil;m.hitCue=0
        phase("play")
        resetRound()
        say("Ronda "..m.turn.."  ·  "..m.maps[m.activeMap].."  ·  toca el tablero")
    end
    m.start=start
    local function ready(k,delay)
        if f.allcd or f[k] then return true end
        if (m.cool[k] or 0)>0.000001 then return false end
        m.cool[k]=delay
        return true
    end
    local function tracks()
        return f.sticky and "sticky" or f.soft and "soft" or "assist"
    end
    local function fits(b,key)
        if not allowed(b) then return false end
        local mask=p[key.."List"] or 0
        if mask>0 then return hasBit(mask,b.id) end
        local who=p[key.."Who"] or 1
        if who==1 then return p.target==1 or b.id==p.target-1 end
        return who==2 or b.id==who-2
    end
    local function pick(auto,key)
        key=key or (auto and tracks() or "base")
        local radius=auto and (p[key.."R"] or p.range) or math.huge
        local function fromReticle(b)
            local dx,dy=b.x-m.aim.x,(b.y-m.aim.y)*(x.fovAspect or 1)
            return math.sqrt(dx*dx+dy*dy)
        end
        if auto and f.autoAim and key=="assist" then radius=math.huge end
        local function ok(b)
            return fits(b,key) and not (auto and ((f.ignoreBounce and b.bounce) or (f.ignoreShield and b.guard)))
        end
        local hold=auto and key==tracks() and (f.sticky or f.stickLock or f.lock)
        if hold and x.pin and x.pinMode==key then
            local prior=m.bots[x.pin]
            if ok(prior) and (f.lock or fromReticle(prior)<radius*1.5) then x.seen=m.time;return prior end
            if f.stickLock and m.time-(x.seen or 0)<.4 then return nil end
        end
        local best,score=nil,math.huge
        for _,b in ipairs(m.bots) do
            if ok(b) and fromReticle(b)<=radius and (key~="farm" or distance(m.hero,b)<=p.farmRadius) then
                local d=p.priority==2 and distance(m.hero,b) or p.priority==3 and b.hp or fromReticle(b)
                if d<score then best,score=b,d end
            end
        end
        if hold and best then x.pin=best.id;x.pinMode=key;x.seen=m.time end
        return best
    end
    m.pick=pick
    function m.route(id) return pick(false,id) end

    local function hit(b,amount)
        if m.phase~="play" or not b or b.hp<=0 then return end
        b.mark=0.16
        if f.oneshot then amount=100 end
        x.damage=x.damage+math.min(amount,b.hp)
        b.hp=math.max(0,b.hp-amount)
        m.contacts=m.contacts+1
        if b.hp<=0 then
            m.points=m.points+1
            for _,other in ipairs(m.bots) do if other.hp>0 then return end end
            finish(true)
        end
    end
    m.contact=function(b) hit(b,100) end
    local function hurt(value,kind)
        if m.phase~="play" then return end
        local h=m.hero
        if f.god or m.hidden or (kind=="fall" and f.fall) or (kind=="katana" and f.antiKatana) then
            say("Daño bloqueado");return
        end
        if kind=="katana" and f.parry then
            local victim=pick(false)
            if victim and p.parryMs>0 then
                table.insert(x.parries,{remaining=p.parryMs/1000,bot=victim})
            else hit(victim,p.base) end
            say("Parada  ·  respuesta de la arena");return
        end
        if f.infiniteShield then h.shield=math.max(1,p.shield);say("Escudo recargado");return end
        local absorbed=math.min(value,h.shield)
        h.shield=h.shield-absorbed
        h.health=math.max(f.last and 1 or 0,h.health-value+absorbed)
        m.hitCue=0.25
        if h.health<=0 then finish(false) end
    end
    m.hurt=hurt
    crosses=function(a,b)
        if (a.x-m.wall)*(b.x-m.wall)>=0 then return false end
        local y=a.y+(b.y-a.y)*(m.wall-a.x)/(b.x-a.x)
        return y>=m.top and y<=m.bottom
    end
    local function impact(t)
        if not t.instant and not f.wall and crosses(t,t.goal) then say("Barrera  ·  pulso detenido");return end
        local best,d=nil,math.huge
        for _,b in ipairs(m.bots) do
            local dist=distance(f.head and {x=b.x,y=b.y-7} or b,t.goal)
            if b.hp>0 and dist<d then best,d=b,dist end
        end
        if t.lock and t.lock.hp>0 then best,d=t.lock,0 end
        if not best or d>(f.head and 5 or f.expand and p.radius or 12) then say("Fuera del círculo");return end
        if best.bounce then
            best.bounce=false;hurt(8,"bounce");say("AXI refleja el primer pulso");return
        end
        if best.guard then best.guard=false;say("LUX pierde la barrera");return end
        if not t.unscored then m.hits=m.hits+1 end
        hit(best,p.base)
    end
    local function reload()
        if m.reload==0 and m.ammo<p.batch then m.reload=0.85 end
    end
    local function launch(interval)
        if m.phase~="play" or m.hidden or m.equip>0 or m.reload>0 then return false end
        if m.restricted==1 then say("Luz está excluida en esta ronda");return false end
        if f.infinite then m.ammo=p.batch end
        if m.ammo<=0 then reload();say("Recargando");return false end
        if not ready("shotcd",interval or (f.rapid and p.rate or p.gap)/1000) then return false end
        local h=m.hero
        local mode=f.project and "project" or f.silent and "silent" or f.flick and "flick" or f.never and "assist"
        local chosen=mode and pick(true,mode) or nil
        local chance=mode=="silent" and p.silentChance or p.chance
        if chance<100 and math.random(100)>chance then chosen=nil end
        x.shoot=.18
        local x,y=m.aim.x,m.aim.y
        if chosen then
            x,y=anchor(chosen,mode)
            if mode=="flick" then
                local blend=p.flickPower/100*(1-.009*p.flickSmooth)
                x=m.aim.x+(x-m.aim.x)*blend;y=m.aim.y+(y-m.aim.y)*blend
                m.aim.x=x;m.aim.y=y
            end
        end
        if not f.infinite then m.ammo=m.ammo-1 end;m.shots=m.shots+1
        if not f.steady then m.aim.y=math.max(5,m.aim.y-6) end
        if not f.accurate and not f.never then
            local spread=p.spread*(m.zoom and 0.4 or 1)
            x=x+math.sin(13*m.shots)*spread;y=y+math.cos(7*m.shots)*spread
        end
        local t={x=h.x,y=h.y,goal={x=x,y=y},elapsed=0,instant=f.project==true}
        if chosen and (f.never or f.project) then t.lock=chosen end
        t.life=math.max(0.06,distance(t,t.goal)/p.pulseSpeed)
        if t.instant then impact(t)
        elseif #m.pulses<48 then m.pulses[#m.pulses+1]=t end
        if m.ammo==0 and f.reload then reload() end
        return true
    end
    m.launch=launch
    local function pulseArea()
        local a=m.special
        m.special=nil
        if not a then return end
        m.zoneHit=0.42;m.zoneX=a.x;m.zoneY=a.y
        for _,b in ipairs(m.bots) do
            if distance(a,b)<p.burst then hit(b,p.base*2) end
        end
    end
    local function toss(b,sign)
        if b==m.hero and f.antiToss then return end
        if b then b.vx=sign*p.force;b.vy=-p.force*0.68 end
    end
    local function applyFlings(key)
        if key=="tossSelf" then toss(m.hero,1)
        elseif key=="tossBot" then toss(pick(false,"fling"),-1)
        else for i,b in ipairs(m.bots) do toss(b,i%2==1 and 1 or -1) end end
    end
    local function setFlag(key,val)
        f[key]=val==true
        m.afk=0
        if key=="burrow" or key=="peek" then m.hidden=f.burrow or (f.peek and m.ticks%(p.peek/500)<p.peek/1000) end
        if not val then return end
        if key=="free" or key=="spec" or key=="third" or key=="orbitCam" then
            for _,a in ipairs({"free","spec","third","orbitCam"}) do if key~=a then f[a]=false end end
            x.tour=nil
        end
        if key=="infinite" then m.ammo=p.batch;m.reload=0 end
        if key=="allcd" then m.cool={} end
        if key=="shotcd" or key=="attackcd" or key=="spincd" or key=="dashcd" then m.cool[key]=nil end
        if key=="claim" and m.owed>0 then claim()
        elseif key=="win" then finish(true)
        elseif key=="reload" and m.ammo==0 then reload()
        elseif key=="grenades" then m.grenades=1
        elseif key=="flashes" then m.flashes=1
        elseif key=="infiniteShield" then m.hero.shield=math.max(1,p.shield)
        elseif key=="tossSelf" or key=="tossBot" or key=="tossAll" then applyFlings(key)
        elseif key=="rescue" and m.phase=="offline" then phase("play")
        elseif key=="stay" and m.phase=="idle" then phase("play") end
    end
    m.set=setFlag
    function m.click(x,y)
        m.aim.x=bound(x,5,615);m.aim.y=bound(y,5,141)
        m.afk=0;m.paused=false
        if m.phase=="idle" then phase("play") end
        if m.phase=="play" then return m.action("use") end
    end
    local function releaseReplay()
        if x.frame>0 then m.paused=x.before end
        x.frame=0;x.clock=0
    end
    local function replay()
        if #x.replay<2 then say("Juega un poco para grabar la repetición.");return end
        if x.frame==0 then x.before=m.paused end
        x.frame=1;x.clock=0;m.paused=true;x.frozen=false
    end
    local function goView(index)
        local a=x.views[index]
        if not a then say("Vista vacía");return end
        f.free=true;f.third=false;f.spec=false;f.orbitCam=false
        x.cam=pos(a);p.zoom=a.zoom;p.fovCam=a.fov;p.freeZoom=a.freeZoom;p.freeFov=a.freeFov
        x.revision=x.revision+1
    end
    function m.wake()
        m.afk=0
        if m.phase=="idle" then phase("play");m.paused=false end
    end
    local function actor(k)
        local h=m.hero
        if k=="clearPicks" then
            for id in pairs(Default54) do if id:match("Who$") or id:match("List$") then p[id]=Default54[id] end end
            p.rageTarget=1;x.pin=nil
        elseif k=="circles" or k=="hideCircles" then
            for _,pair in ipairs(Modes) do f[pair[1].."Circle"]=k=="circles" end
        elseif k=="clearTarget" then p.target=1;x.pin=nil
        elseif k=="nextTarget" then p.target=p.target%9+1;x.pin=nil
        elseif k=="clearRage" then p.rageTarget=1
        elseif k=="nextRage" then p.rageTarget=p.rageTarget%10+1
        elseif k=="ignore" then local b=pick(false);if b then x.ignore[b.id]=true;x.pin=nil;p.target=1 end
        elseif k=="cleanIgnore" then x.ignore={}
        elseif k=="centerAim" then p.offsetX=0;p.offsetY=0;m.aim={x=310,y=73}
        elseif k=="aimSave" then local saved={}
            for _,key in ipairs({"range","smooth","lead","part","assistPower","softSmooth","softPart","silentChance","silentPart","flickSmooth","flickPower","stickySmooth","stickyPower","stickyPart"}) do saved[key]=p[key] end
            for _,mode in ipairs(Modes) do
                for _,suffix in ipairs({"R","Hue"}) do local key=mode[1]..suffix;saved[key]=p[key] end
            end
            x.tuning[m.tool]=saved;say("Ajuste guardado para "..m.tools[m.tool])
        elseif k=="aimLoad" then
            local a=x.tuning[m.tool]
            if a then for key,value in pairs(a) do p[key]=value end else say("Sin ajuste guardado para esta herramienta.") end
        elseif k=="runRage" then rage()
        elseif k=="resetBoxes" then f.expand=false;f.boxes=false;p.radius=initial.radius
        elseif k=="spawn" then
            if m.phase~="play" then start(true) end
            local i=#m.bots+1
            for _,b in ipairs(m.bots) do if b.hp<=0 then i=b.id;break end end
            if i>8 then say("Máximo de ocho fichas.");return true end
            local a=({227,327,427,527,130,583,275,382})[i]
            local b=({34,100,51,110,101,46,74,112})[i]
            m.bots[i]={id=i,name=({"NOVA","ECO","LUX","AXI","SOL","RÍO","MIA","ZEN"})[i],
                x=a,y=b,hp=100,vx=0,vy=0,rate=24,facing=-1,mark=0,mod=i==2,guard=i==3,bounce=i==4}
            say("Nueva ficha  ·  "..m.bots[i].name)
        elseif k=="random" then
            local pool={}
            for n=1,3 do if n~=m.restricted and n~=m.tool then pool[#pool+1]=n end end
            m.tool=pool[math.random(1,#pool)];m.other=nil;m.equip=0
        elseif k=="kitSave" then x.kits[p.kit]={m.tool,p.batch,p.base,p.gap};say("Kit guardado")
        elseif k=="kitLoad" then
            local a=x.kits[p.kit]
            if a and a[1]~=m.restricted then
                m.tool=a[1];p.batch=a[2];p.base=a[3];p.gap=a[4];m.ammo=p.batch;m.equip=0;m.other=nil
            else say("Kit vacío o herramienta excluida.") end
        elseif k=="testMines" then
            x.mines=not x.mines;x.traps=x.mines and {{x=145,y=74},{x=474,y=83}} or {}
            say(x.mines and "Dos trampas activadas en el tablero." or "Trampas desactivadas.")
        elseif k=="testWatch" then x.watching=not x.watching;say(x.watching and "ECO está mirando la ronda." or "ECO se ha ido.")
        elseif k=="left" or k=="right" or k=="up" or k=="down" then
            x.nudge=k;x.signal=.18;m.paused=false
        elseif k=="jump" then jump()
        elseif k=="brake" then resetMotion();h.vx=0;h.vy=0;x.signal=0
        elseif k=="slide" then x.push=.35;m.paused=false
        elseif k=="vault" then warp({x=m.wall+(h.x<m.wall and 24 or -24),y=h.y});jump()
        elseif k=="wallJump" then
            h.x=m.wall+(h.x<m.wall and -9 or 9);h.vx=h.x<m.wall and -210 or 210;x.z=0;jump()
        elseif k=="drop" then
            if f.void then warp(x.safe) else hurt(48,"fall");warp({x=56,y=74}) end
        elseif k=="trainer" then
            m.action("practice");x.train=p.duration;x.score=0;x.tries=0;x.dot={x=310,y=73};m.paused=false
        elseif k=="endTrainer" then x.train=0;m.paused=true
        elseif k=="saveCam" then
            x.views[p.view]={x=x.cam.x,y=x.cam.y,zoom=p.zoom,fov=p.fovCam,freeZoom=p.freeZoom,freeFov=p.freeFov};say("Vista guardada.")
        elseif k=="goCam" then goView(p.view)
        elseif k=="delCam" then x.views[p.view]=nil;say("Vista borrada.")
        elseif k=="tour" then
            x.tour=0;x.viewTime=0;m.paused=false
            if not next(x.views) then x.tour=nil;say("Guarda alguna vista primero.") end
        elseif k=="homeCam" then
            x.tour=nil;x.cam={x=310,y=73};p.zoom=100;p.fovCam=70;p.shoulder=1;p.freeZoom=initial.freeZoom;p.freeFov=initial.freeFov
            f.spec=false;f.third=false;f.free=false;f.orbitCam=false
        elseif k=="effects" then x.smog=2;x.dazzle=1.2;x.burn=2.5;x.shoot=.4;x.trail=.6;m.paused=false
        elseif k=="saveWP" then x.way[p.slot]={x=h.x,y=h.y,name=p.pointName};say("Punto guardado")
        elseif k=="delWP" then x.way[p.slot]=nil
        elseif k=="goWP" then warp(x.way[p.slot])
        elseif k=="tp" then warp(pick(false,"tp"))
        elseif k=="peekSave" then x.origin=pos(h);say("Origen guardado.")
        elseif k=="peekBack" then warp(x.origin)
        elseif k=="death" then warp(x.death)
        elseif k=="camTP" then warp(x.cam)
        elseif k=="saveSpawn" then x.spawn=pos(h);f.spawnHere=true;say("Reaparición guardada.")
        elseif k=="delSpawn" then x.spawn=nil;f.spawnHere=false
        elseif k=="badges" then x.stats=x.stats+1;say("Insignias actualizadas  ·  "..x.stats)
        elseif k=="playEmote" then x.pose=2;m.paused=false
        elseif k=="cosReset" then p.skin=1;p.wrap=1;p.charm=1;p.emote=1;x.pose=0;f.colorWrap=false;p.hex=initial.hex;p.charmSize=10;p.charmX=20;p.charmY=0
        elseif k=="respawnNow" then
            if m.phase~="play" then start(true) else
                h.health=p.life;h.shield=p.shield;warp(f.spawnHere and x.spawn or {x=56,y=74})
            end
        elseif k=="replay" then replay()
        elseif k=="endReplay" then releaseReplay()
        elseif k=="rejoin" then start(true);m.paused=false;say("Sala local reiniciada.")
        elseif k=="logs" then x.logIndex=(x.logIndex or 0)%math.max(1,#x.log)+1
        elseif k=="diagnose" then say(#m.bots.." fichas · "..#m.pulses.." pulsos · "..#x.replay.." muestras")
        else return false end
        return true
    end
    local function intercept(k)
        if k=="pauseFilm" then
            if x.frame>0 then x.frozen=not x.frozen else say("Inicia el replay primero.") end
            return true
        end
        if k=="clearFilm" then releaseReplay();x.replay={};say("Grabación borrada.");return true end
        if x.frame>0 and k~="replay" then releaseReplay();if k=="pause" then return true end end
        if k=="reset" then
            x.ignore={};x.train=0;x.cam={x=310,y=73};x.tour=nil;x.frame=0
        elseif k=="practice" then
            for _,a in ipairs({"assist","assist2","soft","lock","autoAim","sticky","stickLock","snap","shake","trigger","fire","legit","rage","knife","clickTP","free","smart","rapid","oneshot","head","occlusion","team","npcOnly"}) do f[a]=false end
            x.ignore={};x.pin=nil;p.target=1;p.part=1
        elseif k=="aliasDefault" then
            for _,a in ipairs({"rank","streak","device","elo","glory","keysFake","ticket"}) do p[a]=initial[a] end
            for _,a in ipairs({"premium","verified","admin","influencer"}) do f[a]=false end
        elseif k=="dash" then x.trail=.35
        elseif k=="load" then x.pin=nil end
        return actor(k)
    end
    function m.touch(ax,ay)
        if x.frame>0 then releaseReplay();return end
        if x.train>0 then
            x.tries=x.tries+1
            if distance(x.dot,{x=ax,y=ay})<=15 then
                x.score=x.score+1;x.dot={x=math.random(30,590),y=math.random(25,121)}
            end
            return
        end
        if f.free then x.cam={x=ax,y=ay};return end
        if f.clickTP then warp({x=ax,y=ay});return end
        x.held=true;m.click(ax+p.offsetX,ay+p.offsetY)
    end
    function m.key(k,on)
        if on and (k=="I" or k=="J" or k=="L" or k=="M" or k=="U") then m.wake() end
        if k=="LeftAlt" and f.peekHold then
            if on then x.peekOrigin=pos(m.hero) elseif x.peekOrigin then warp(x.peekOrigin);x.peekOrigin=nil end
        end
        x.keys[k]=on
        if on and k=="U" then jump() end
        if on and (k=="J" or k=="L" or k=="I" or k=="M") then m.paused=false end
        if on and k=="N" then actor("nextTarget") end
        if on and k=="B" then actor("nextRage") end
    end
    function m.action(k)
        if k~="pause" and k~="idle" then m.wake() end
        m.afk=0
        if intercept(k) then return end
        if k=="aliasDefault" then
            p.alias=initial.alias;p.level=initial.level;p.emblem=initial.emblem
            say("Perfil visual restaurado");return
        end
        if k=="practice" then
            for _,key in ipairs({"flick","never","project","silent","auto","aura","win","burrow","peek","ban","strafe","loop","expand"}) do
                setFlag(key,false)
            end
            m.shots=0;m.hits=0;start(false);m.paused=false
            say("Práctica manual. Pulsa sobre las fichas del tablero.");return
        end
        if k=="clearHits" then
            m.shots=0;m.hits=0
            for _,a in ipairs(m.pulses) do a.unscored=true end
            say("Contadores de puntería a cero.");return
        end
        if k=="new" then start(false);m.paused=false;return end
        if k=="pause" then
            if m.phase=="idle" then phase("play");m.paused=false
            elseif m.phase=="won" or m.phase=="lost" then start(false);m.paused=false
            elseif m.phase=="offline" then phase("play");m.paused=false
            elseif m.phase=="lobby" then start(false);m.paused=false
            else
                m.paused=not m.paused
                if not m.paused then say("Arena en marcha.") end
            end
            return
        end
        if k=="claim" then claim();return end
        if k=="break" then
            if m.phase=="play" then phase("offline");m.paused=false
            elseif m.phase=="offline" then phase("play") end
            return
        end
        if k=="lobby" then phase("lobby");m.paused=false;return end
        if k=="next" then m.room=m.room%4+1;start(false);m.paused=false;return end
        if k=="same" then start(true);m.paused=false;return end
        if k=="idle" then m.afk=p.idle;m.paused=false;return end
        if k=="loss" then finish(false);return end
        if k=="reset" then
            for key in pairs(f) do f[key]=false end
            for key,value in pairs(initial) do p[key]=value end
            start(false);m.paused=true;say("Controles restablecidos");return
        end
        if k=="save" then profiles[p.profile]={p=copy(p),flags=copy(f)};say("Perfil "..p.profile.." guardado en la sesión");return end
        if k=="load" then
            local slot=profiles[p.profile]
            if not slot then say("Perfil vacío");return end
            for key,v in pairs(slot.p) do p[key]=v end
            for key in pairs(f) do f[key]=false end
            for key,v in pairs(slot.flags) do f[key]=v end
            start(false);m.paused=true;say("Perfil "..p.profile.." cargado en pausa");return
        end
        if k=="clear" then profiles[p.profile]=nil;say("Perfil borrado");return end
        if m.phase~="play" then say("Pulsa Nueva para iniciar una ronda");return end
        m.paused=false
        local h=m.hero
        local b=pick(false,k=="behind" and "tp" or "base")
        if k=="use" then k=({"pulse","wave","flash"})[m.tool] end
        if k=="pulse" then return launch()
        elseif k=="reload" then reload()
        elseif k=="wave" then
            if m.restricted==2 then say("Onda excluida esta ronda");return end
            if m.special or (m.grenades<=0 and not f.grenades) then say("Onda agotada o en curso");return end
            m.grenades=f.grenades and 1 or 0
            m.special={x=m.aim.x,y=m.aim.y,timer=1.1}
            if f.insta then pulseArea() end
        elseif k=="flash" then
            if m.restricted==3 then say("Destello excluido esta ronda");return end
            if m.flashes>0 or f.flashes then m.stun=3;m.flashes=f.flashes and 1 or 0
            else say("Destello agotado") end
        elseif k=="scope" then
            if m.zoom then m.zoom=false
            elseif f.instantScope then m.zoom=true else m.scopeEnd=0.45 end
        elseif k=="equip" and not m.other then
            local id=m.tool%3+1
            if id==m.restricted then id=id%3+1 end
            if f.instantEquip then m.tool=id else m.other=id;m.equip=0.55 end
        elseif k=="melee" and b and ready("attackcd",0.7) then
            if distance(b,h)<=p.orbit then
                local behind=f.back or (h.x-b.x)*b.facing<0
                hit(b,behind and 100 or p.base)
            else say("Acerca tu ficha con Dash") end
        elseif k=="dash" and ready("dashcd",1.3) then
            local goal=b or m.aim
            local len=math.max(distance(h,goal),1)
            local length=bound(len-16,0,p.move)/len
            h.x=h.x+(goal.x-h.x)*length;h.y=h.y+(goal.y-h.y)*length
        elseif k=="spin" and ready("spincd",1.7) then
            m.zoneX=h.x;m.zoneY=h.y;m.zoneHit=0.42
            for _,other in ipairs(m.bots) do if distance(h,other)<=p.burst then hit(other,p.base) end end
        elseif k=="fall" then hurt(48,"fall")
        elseif k=="katana" then hurt(35,"katana")
        elseif k=="damage" then hurt(150,"direct")
        elseif k=="near" and b then h.x=bound(b.x-22,10,610);h.y=b.y
        elseif k=="behind" and b then h.x=bound(b.x+22,10,610);h.y=b.y
        end
    end
    local function onFrame(dt)
        if x.frame>0 then
            if x.frozen then return true end
            x.clock=x.clock+dt*p.playSpeed/100
            while x.clock>=.1 do
                x.clock=x.clock-.1;x.frame=x.frame+1
                if x.frame>#x.replay then releaseReplay();break end
            end
            return true
        end
        if m.paused then return true end
        if x.train>0 then
            x.train=math.max(0,x.train-dt)
            if x.train==0 then m.paused=true;say("Prueba finalizada  ·  "..x.score.." aciertos") end
            return true
        end
        if m.phase=="lost" and f.respawn and m.phaseTime>=p.respDelay then start(true);return true end
        if m.phase~="play" then return false end
        for i=#x.parries,1,-1 do
            local q=x.parries[i];q.remaining=q.remaining-dt
            if q.remaining<=0 then table.remove(x.parries,i);if f.parry then hit(q.bot,p.base) end end
        end
        if x.pending then x.pending=false;rage() end
        local h=m.hero
        local carry=x.gap>0 and math.min(0,x.gap-dt) or 0
        for _,id in ipairs({"signal","push","grace","jumpWait","shoot","trail","pose","dazzle","smog","burn","gap"}) do x[id]=math.max(0,x[id]-dt) end
        if x.tour then
            x.viewTime=x.viewTime-dt
            if x.viewTime<=0 then
                repeat x.tour=x.tour+1 until x.views[x.tour] or x.tour>3
                if x.tour>3 then x.tour=nil else goView(x.tour);x.viewTime=1.5 end
            end
        end
        local dir=x.signal>0 and x.nudge or ""
        local dx=((x.keys.L or dir=="right") and 1 or 0)-((x.keys.J or dir=="left") and 1 or 0)
        local dy=((x.keys.M or dir=="down") and 1 or 0)-((x.keys.I or dir=="up") and 1 or 0)
        local speed=f.fly and p.flight or p.walk*(f.sprint and 1.65 or 1)*(f.duck and .45 or 1)
        if dx~=0 or dy~=0 then m.afk=0 end
        if f.antiToss then h.vx=0;h.vy=0 end
        if f.fly then
            local alpha=1-math.exp(-p.accel*dt)
            x.vx=x.vx+(dx*speed-x.vx)*alpha;x.vy=x.vy+(dy*p.vSpeed-x.vy)*alpha
        else x.vx=dx*speed;x.vy=dy*speed end
        local nx=h.x+x.vx*dt
        local ny=h.y+x.vy*dt
        if f.autoStrafe then nx=nx+math.sin(4*m.time)*p.strafeRate*dt end
        if x.push>0 then nx=nx+dt*(f.slideBoost and 205*p.slideX/100 or 205) end
        if not f.fly and (x.z>0 or x.vert>0) then
            x.vert=x.vert-dt*p.gravity*p.gravPct/100*(f.low and .42 or 1);x.z=math.max(0,x.z+x.vert*dt)
            if x.z==0 then
                x.vert=0;x.jumps=0
                if f.hopJump or x.jumpWait>0 then jump();x.jumpWait=0 end
            end
        elseif f.hopJump and not f.fly then jump() end
        if f.fly then x.z=0;x.vert=0 end
        if not (f.fly or f.noclip) and x.z<15 and crosses(h,{x=nx,y=ny}) then
            nx=m.wall+(h.x<m.wall and -3 or 3)
            if f.wallRun then ny=ny-speed*dt end
            x.grace=.12
        end
        if nx<8 or nx>612 or ny<9 or ny>137 then
            if f.void then nx=x.safe.x;ny=x.safe.y end
        else x.safe=pos(h) end
        if (h.x<130 and nx>=130) or (h.x>130 and nx<=130) then x.grace=.12 end
        h.x=bound(nx,13,607);h.y=bound(ny,18,128)
        if x.z==0 and not f.fly then
            for i=#x.traps,1,-1 do if distance(h,x.traps[i])<13 then table.remove(x.traps,i);hurt(20,"mine");x.burn=1 end end
        end
        local b=pick(true)
        if b and (p.activation==1 or x.keys.G) and (f.assist or f.assist2 or f.sticky or f.soft or f.autoAim or f.snap or f.lock or f.stickLock or f.legit) then
            if not f.legit or distance(m.aim,b)<35 then
                local mode=tracks()
                local a,d=anchor(b,mode)
                local smooth=p[mode.."Smooth"] or p.smooth
                local power=p[mode.."Power"] or 100
                local factor=f.snap and 1 or (1-math.exp(-dt*(110-smooth)*(mode=="soft" and .12 or f.legit and .09 or .38)))*power/100
                m.aim.x=m.aim.x+(a-m.aim.x)*factor;m.aim.y=m.aim.y+(d-m.aim.y)*factor
            end
        end
        if f.shake then
            m.aim.x=bound(m.aim.x+math.cos(m.time*42)*p.wobble*dt*14,0,620)
            m.aim.y=bound(m.aim.y+math.sin(m.time*39)*p.wobble*dt*14,0,146)
        end
        if f.trigger and b and distance(b,m.aim)<=12 and (p.triggerMode==1 or x.keys.H) then
            if b.id~=x.triggerID then x.delay=0 end
            x.triggerID=b.id;x.delay=x.delay+dt
        else x.delay=0;x.triggerID=nil end
        if f.fire or (x.held and f.rapid) or (x.triggerID and x.delay*1000>=p.wait) then
            local seconds=f.fire and 1/p.fireHz or (x.held and f.rapid) and p.rate/1000 or 1/p.triggerHz
            if x.gap<=.000001 then
                local interval=math.max(.001,seconds+carry)
                if launch(interval) then x.gap=interval end
            end
        end
        x.recent=x.recent+dt
        if p.record==2 then x.recent=0 end
        if x.recent>=.10 then
            x.recent=x.recent-.1
            local frame={hero=copy(h),bots={},aim=pos(m.aim),wall=m.wall,top=m.top,bottom=m.bottom}
            for i,t in ipairs(m.bots) do frame.bots[i]=copy(t) end
            if #x.replay>=60 then table.remove(x.replay,1) end
            x.replay[#x.replay+1]=frame
        end
        return false
    end
    function m.update(dt)
        if onFrame(dt) then return end
        dt=math.min(dt,0.12)*p.speed/100
        m.time=m.time+dt;m.phaseTime=m.phaseTime+dt;m.note=math.max(0,m.note-dt)
        if m.phase~="play" then
            if m.phase=="offline" and f.rescue and m.phaseTime>=p.next then phase("play");say("Sesión local recuperada")
            elseif m.phase=="lobby" and f.queue and m.phaseTime>=p.next then
                if p.queueMode==2 then m.action("practice")
                elseif p.queueMode==3 then m.action("trainer")
                else start(p.queueMode==4) end
                x.revision=x.revision+1
            elseif m.phase=="idle" and f.stay then phase("play");m.afk=0
            elseif (m.phase=="won" or m.phase=="lost") and m.phaseTime>=p.next then
                if f.hop then m.room=m.room%4+1;m.visits=m.visits+1;start(false)
                elseif f.rematch then start(true)
                elseif f.again then start(false)
                elseif f.queue then phase("lobby") end
            end
            return
        end
        if f.win then finish(true);return end
        m.afk=m.afk+dt
        if m.afk>=p.idle and not f.stay then phase("idle");return end
        m.ticks=m.ticks+dt
        for k,t in pairs(m.cool) do m.cool[k]=math.max(0,t-dt) end
        for _,key in ipairs({"stun","zoneHit","hitCue","blink"}) do m[key]=math.max(0,m[key]-dt) end
        if m.scopeEnd>0 then m.scopeEnd=math.max(0,m.scopeEnd-dt);if m.scopeEnd==0 then m.zoom=true end end
        if m.equip>0 then m.equip=math.max(0,m.equip-dt);if m.equip==0 then m.tool=m.other;m.other=nil end end
        if m.reload>0 then m.reload=math.max(0,m.reload-dt);if m.reload==0 then m.ammo=p.batch end end
        if m.special then m.special.timer=m.special.timer-dt;if m.special.timer<=0 then pulseArea() end end
        for i=#m.pulses,1,-1 do
            local a=m.pulses[i];a.elapsed=a.elapsed+dt
            if a.elapsed>=a.life then table.remove(m.pulses,i);impact(a) end
        end
        if m.phase~="play" then return end
        m.hidden=f.burrow or (f.peek and m.ticks%(p.peek/500)<p.peek/1000)
        local function drift(o)
            o.x=o.x+o.vx*dt;o.y=o.y+o.vy*dt
            local friction=math.exp(-2.6*dt)
            o.vx=o.vx*friction;o.vy=o.vy*friction
            if o.x<13 or o.x>607 then o.vx=-o.vx; o.x=bound(o.x,13,607) end
            if o.y<18 or o.y>128 then o.vy=-o.vy; o.y=bound(o.y,18,128) end
        end
        local h=m.hero
        drift(h)
        for _,b in ipairs(m.bots) do
            local ox,oy=b.x,b.y
            drift(b);b.mark=math.max(0,b.mark-dt)
            if m.stun<=0 and b.hp>0 and p.pattern~=3 then
                local speed=math.min(b.rate,50)*dt
                b.x=bound(b.x+math.cos(m.ticks*1.6+b.id)*speed,16,604)
                b.y=bound(b.y+math.sin(m.ticks*2.7+b.id)*speed*0.65,19,127)
                if p.pattern==2 then b.x=b.x+bound(h.x-b.x,-speed,speed)*0.7 end
            end
            b.dx=(b.x-ox)/math.max(.001,dt);b.dy=(b.y-oy)/math.max(.001,dt)
        end
        if f.peek and p.peekList>0 and not m.hidden then
            local q=pick(false,"peek")
            if q then h.x=bound(q.x-24,13,607);h.y=q.y end
        end
        local target=pick(false,"orbit")
        if (f.strafe or f.smart) and target then
            local radius=f.smart and math.max(12,math.min(p.orbit,target.x-14,606-target.x,target.y-16,130-target.y)) or p.orbit
            local angle=m.ticks*p.strafe*math.pi/180
            h.x=bound(target.x+radius*math.cos(angle),14,606)
            h.y=bound(target.y+radius*math.sin(angle),16,130)
        end
        if f.loop then
            m.nextPull=(m.nextPull or 0)-dt
            if m.nextPull<=0 then
                for _,b in ipairs(m.bots) do
                    local a=b.id*math.pi/2
                    b.x=bound(h.x+math.cos(a)*32,13,607);b.y=bound(h.y+math.sin(a)*32,18,128)
                end
                m.nextPull=p.toss/1000
            end
        else m.nextPull=0 end
        target=pick(false)
        if f.farm and pick(false,"farm") then
            m.queue=m.queue+dt
            if m.queue>=1 then m.wallet=m.wallet+1;m.queue=m.queue-1 end
        end
        if f.aura and ready("aura",0.52) then
            for _,b in ipairs(m.bots) do if distance(h,b)<p.auraDist then hit(b,p.base) end end
        end
        if f.auto and target and m.phase=="play" then
            m.aim.x=target.x;m.aim.y=target.y
            if m.ammo==0 then reload() end
            if m.blink<=0 then launch();m.blink=math.max(0.08,p.lockTime/1000) end
        end
        if m.stun<=0 and m.phase=="play" then
            m.nextBot=m.nextBot-dt
            if m.nextBot<=0 then
                m.nextBot=p.reflect;m.order=m.order+1
                hurt(11,m.order%2==0 and "katana" or "direct")
            end
        end
    end
    function m.tag(b)
        if f.mod and b.mod then return "MOD · "..b.name end
        if f.anomaly and b.rate>p.maxSpeed then return "Δ · "..b.name end
        return b.name
    end
    m.blocked=crosses
    start(false)
    say("Pulsa Ver radar para ver las fichas del tablero.")
    return m
end

-- Definiciones de las pestañas. Las etiquetas corresponden a las 50 opciones de la lista.
local groups={}
local panels
local function tab(name)
    panels={name=name,{},{}}
    groups[#groups+1]=panels
end
local function block(side,title,...)
    local list=panels[side]
    list[#list+1]={title=title,rows={...}}
end
local function check(id,label,help) return {kind="check",id=id,label=label,help=help} end
local function slider(id,label,lo,hi,step,suffix)
    return {kind="slider",id=id,label=label,lo=lo,hi=hi,step=step,suffix=suffix or ""}
end
local function options(id,label,items) return {kind="option",id=id,label=label,items=items} end
local function actions(...) return {kind="actions",items={...}} end
local function tip(s) return {kind="tip",text=s} end
local function meter(id) return {kind="meter",id=id} end
local function target() return options("target","Target",{"Auto","Nova","Eco","Lux","Axi","Sol","Río","Mia","Zen"}) end
local function pulseButtons() return actions({"pulse","Pulso"},{"scope","Zoom"},{"equip","Equipar"}) end

tab("Aim")
block(1,"Aim Assist",
    check("flick","Flickbot","Desplaza la mira hasta la ficha al lanzar un pulso dentro del radio."),
    check("never","No Miss","El pulso sigue a la ficha elegida. Las defensas y la pared siguen activas."),
    slider("range","FOV Radius",15,320,5," px"),
    slider("lead","Prediction",0,250,5," ms"),
    slider("pulseSpeed","Projectile speed",100,900,10," px/s"),
    target(),
    check("project","Projectile TP","El efecto del pulso llega al instante a la ficha seleccionada."))
block(1,"Cursor",
    slider("follow","Smoothing",0,100,1,"%"),
    slider("zone","Crosshair size",8,34,2," px"))
block(2,"Silent Aim",
    check("silent","Silent Aim","Corrige el destino del pulso sin mover la mira del tablero."),
    check("ignoreBounce","Silent Aim Ignore Deflecting","Omite AXI mientras refleje pulsos en la arena."),
    check("ignoreShield","Silent Aim Ignore Shielded","Omite LUX mientras tenga su barrera inicial."),
    slider("lockTime","Auto interval",80,850,10," ms"))
block(2,"Practice",
    options("pattern","Bot motion",{"Ondas","Acercarse","Quietos"}),
    options("style","Crosshair",{"Cruz","Punto","Anillo"}),
    meter("precision"),{kind="gauge",id="accuracy"},
    pulseButtons(),
    tip("Pulsa sobre una ficha. LUX tiene escudo y AXI refleja el primer pulso."))
tab("Rage")
block(1,"Automation",
    check("auto","Autokill","Envía pulsos automáticamente al objetivo del tablero."),
    check("aura","Melee Aura","Activa el toque a corta distancia dos veces por segundo."),
    check("parry","Auto Katana Parry","Devuelve al bot una señal de katana recibida."),
    check("back","Always Backstab","El toque cercano siempre aplica el bonus trasero."),
    check("insta","Insta Grenade","Activa la onda sin esperar al temporizador."),
    check("grenades","Always Grenade","Conserva una carga de onda en la arena."),
    check("flashes","Always Flashbang","Conserva un destello de pausa para los bots."))
block(1,"Timing",
    check("allcd","No Cooldowns","Quita las esperas del pulso, el toque, el dash y el giro."),
    check("shotcd","No Shoot Cooldown","Elimina la pausa entre dos pulsos del tablero."),
    check("attackcd","No Attack Cooldown","Permite repetir Toque sin esperar."),
    check("dashcd","No Dash Cooldown","Permite repetir Dash sin esperar."),
    check("spincd","No Spin Cooldown","Permite repetir Giro sin esperar."))
block(2,"Pulse",
    check("steady","No Recoil","Evita que la mira suba al pulsar."),
    check("accurate","No Spread","Elimina la desviación del punto de llegada."),
    check("instantScope","Instant Scope","Activa el zoom sin esperar 450 ms."),
    check("instantEquip","Instant Equip Weapons","Cambia la herramienta local sin espera."),
    check("reload","Auto Reload","Recarga las fichas de pulso al llegar a cero."),
    check("strafe","Target Strafe","La ficha verde gira alrededor del objetivo."),
    check("expand","Hitbox Expander","Amplía el radio de contacto de las fichas locales."))
block(2,"Round",
    check("farm","Autofarm","Suma una ficha de práctica por segundo."),
    check("win","Autowin","Termina la ronda de prueba con victoria local."),
    actions({"melee","Toque"},{"wave","Onda"},{"flash","Destello"}),
    pulseButtons())
tab("ESP")
block(1,"Detection",
    check("mod","Mod Detector","Identifica a ECO, el árbitro ficticio de la ronda."),
    check("anomaly","Hacker Detector","Marca la velocidad simulada que supere el umbral. No analiza personas."),
    slider("maxSpeed","Speed threshold",15,220,5," px/s"),
    meter("rates"),
    tip("ECO tiene el rol de árbitro. AXI tiene un valor de prueba de 185 px/s."))
block(2,"Barriers",
    check("wall","Wallbang","Permite que un pulso atraviese la barrera del tablero."),
    slider("radius","Expanded radius",13,45,1," px"),
    slider("spread","Pulse spread",0,20,1," px"),
    target(),
    actions({"pulse","Pulso"},{"reload","Recargar"}))
tab("Movement")
block(1,"Motion",
    check("fall","No Fall Damage","Cancela la penalización de la prueba Caída."),
    check("god","God Mode","Bloquea todos los daños de la arena."),
    slider("move","Dash length",40,320,5," px"),
    slider("orbit","Orbit Radius",24,94,2," px"),
    slider("strafe","Orbit speed",30,320,5," °/s"),
    actions({"dash","Dash"},{"spin","Giro"},{"fall","Caída"}))
block(2,"Position",
    target(),meter("position"),
    actions({"near","Ir al lado"},{"behind","Ir detrás"}),
    actions({"melee","Toque"},{"katana","Katana"}),
    tip("La posición de la ficha verde cambia con Dash, los saltos y Target Strafe."))
tab("World")
block(1,"Rules",
    check("vote","Auto Vote Maps","Usa el mapa elegido en la próxima ronda nueva."),
    options("map","Next map",{"Prisma","Jardín","Delta"}),
    check("ban","Auto Ban Weapons","Excluye una herramienta en la siguiente ronda nueva."),
    options("ban","Exclude",{"Luz","Onda","Destello"}),
    check("claim","Auto Claim Rewards","Recoge las fichas pendientes de cada victoria local."),
    meter("prize"),
    actions({"claim","Recoger"},{"new","Nueva ronda"}))
block(2,"Balance",
    slider("base","Pulse power",5,100,5,""),
    slider("batch","Charge capacity",1,15,1,""),
    slider("burst","Wave radius",20,125,5," px"),
    slider("gap","Pulse delay",50,1000,50," ms"),
    tip("El mapa y la exclusión cambian al pulsar Nueva. La revancha conserva las reglas actuales."))
tab("Teleports")
block(1,"Positions",
    check("loop","TP All Players Loop","Agrupa las cuatro fichas de bots en torno a la tuya cada cierto tiempo."),
    slider("toss","Group interval",300,3000,100," ms"),
    check("burrow","Underground Mode","Oculta tu ficha bajo la cuadrícula. No recibe ni lanza pulsos."),
    check("peek","Void Spam Peek","Alterna entre aparecer y ocultarse mientras corre el reloj."),
    slider("peek","Peek interval",200,2000,50," ms"),
    meter("position"))
block(2,"Impulse",
    target(),
    slider("force","Impulse",80,520,10," px/s"),
    check("tossSelf","Fling","Impulsa una vez tu ficha verde."),
    check("tossBot","Fling Target","Impulsa una vez el bot seleccionado."),
    check("tossAll","Fling All Players","Impulsa una vez las cuatro fichas de bots."),
    tip("Los impulsos se activan al pulsar. Prueba con los bots quietos para ver el recorrido."))
tab("Players")
block(1,"Defense",
    check("antiKatana","Anti-Katana","Ignora las señales de katana de esta ronda."),
    check("last","Anti-Kill","Mantiene un punto de vida cuando la ficha queda a cero."),
    check("infiniteShield","Infinite Shield","Mantiene el escudo cuando recibes daño en la práctica."),
    slider("life","Starting health",25,200,5," HP"),
    slider("shield","Starting shield",0,100,5," HP"),
    slider("reflect","Bot interval",1,10,1," s"))
block(2,"Test",
    meter("health"),
    actions({"katana","Katana"},{"damage","Impacto"},{"fall","Caída"}),
    actions({"near","Acercar"},{"new","Nueva"}),
    tip("Impacto aplica 150 puntos a tu ficha. Los valores iniciales se usan al empezar otra ronda."))
tab("Configs")
block(1,"Interface",
    slider("scale","Menu scale",70,135,5,"%"),
    slider("opacity","Opacity",60,100,1,"%"),
    slider("hue","Accent hue",0,360,1,"°"),
    slider("font","Text size",10,15,1," px"),
    slider("fps","Refresh rate",15,60,5," Hz"),
    options("style","Crosshair",{"Cruz","Punto","Anillo"}))
block(1,"Profiles",
    options("profile","Session slot",{"Perfil 1","Perfil 2","Perfil 3"}),
    actions({"save","Guardar"},{"load","Cargar"},{"clear","Borrar"},{"reset","Reset"}))
block(2,"Session simulator",
    options("menuKey","Menu key",{"K","Insert","RightShift","F6"}),
    check("rescue","Auto Rejoin","Recupera la sesión local tras pulsar Corte."),
    check("queue","Auto Queue","Inicia una partida de práctica desde la sala de espera."),
    check("hop","Auto Hop Servers","Cambia de sala ficticia al terminar la ronda."),
    check("rematch","Auto Rematch","Repite la misma arena al terminar."),
    check("again","Auto Play Again","Pasa al siguiente mapa al terminar."),
    check("stay","Anti-AFK","Evita la pausa de inactividad del minijuego. No envía entradas."),
    slider("next","Transition delay",1,10,1," s"),
    slider("idle","Idle timer",5,120,5," s"),
    slider("speed","Simulation speed",25,175,5,"%"),
    actions({"break","Corte"},{"lobby","Sala"},{"idle","Inactivo"}),
    actions({"loss","Fin de ronda"},{"next","Otra sala"}))

tab("Legit")
block(1,"Práctica manual",
    tip("Elige el movimiento de las fichas y pulsa Empezar para abrir una ronda sin ayudas de puntería."),
    options("pattern","Bot motion",{"Ondas","Acercarse","Quietos"}),
    actions({"practice","Empezar"},{"pause","Pausa / seguir"}),
    actions({"pulse","Pulso"},{"reload","Recargar"},{"scope","Zoom"}))
block(2,"Precisión",
    meter("precision"),meter("ratio"),
    actions({"clearHits","Borrar estadísticas de puntería"}),
    tip("Toca las fichas del tablero. Los pulsos que detengan las barreras también cuentan como intentos."))
tab("Spoof")
block(1,"Perfil local",
    {kind="input",id="alias",label="Alias"},
    slider("level","Nivel visible",1,999,1),
    options("emblem","Distintivo",{"Local","Estrella","Élite","Leyenda"}),
    actions({"aliasDefault","Restaurar perfil visual"}))
block(2,"Vista previa",
    meter("identity"),
    tip("El alias y el nivel solo aparecen en este menú. Usa hasta 16 caracteres para el alias."),
    actions({"toConfigs","Abrir perfiles en Configs"}))
tab("Credits")
block(1,"Omega Hub   /   v5.4.1",
    tip("Diseño del menú de JonIbis213. Arena de práctica con hasta ocho fichas locales para Roblox Studio."),
    meter("session"),
    actions({"toAim","Ir a Aim"},{"toConfigs","Abrir Configs"}))
block(2,"Controles",
    meter("keys"),
    tip("Arrastra la cabecera para mover la ventana. Minimizar pausa la arena. Al cerrar se borran los perfiles de esta sesión."),
    actions({"center","Centrar ventana"},{"reset","Restablecer"}))

-- El orden sigue el boceto de la ventana.
local ordering={"Aim","Rage","ESP","Movement","World","Legit","Teleports","Spoof","Configs","Players","Credits"}
local byName={}
for _,g in ipairs(groups) do byName[g.name]=g end
for i,k in ipairs(ordering) do groups[i]=assert(byName[k]) end
local badges={"LOCAL","ESTRELLA","ÉLITE","LEYENDA"}
local function shortAlias(s)
    s=s:gsub("%c",""):gsub("^%s+",""):gsub("%s+$","")
    if s=="" then return "JonIbis213" end
    return s:sub(1,(utf8.offset(s,17) or (#s+1))-1)
end

-- Más paneles para la arena. Todas las coordenadas se refieren al tablero 620 × 146.
local function at(name) panels=byName[name] end
local function c(id,title,info) return check(id,title,info or ("Arena local  ·  "..title)) end
local function choice(id,title,items) return options(id,title,items or {"Sí","No"}) end
local function edit(id,title) return {kind="input",id=id,label=title} end
at("Aim")
block(1,"Aimbot",
    c("assist","Aimbot","Sigue la ficha más próxima a la mira dentro del radio."),
    c("assist2","Aimbot V2","Anticipa la velocidad de la ficha al seguirla."),
    c("soft","Smoothlock","Suaviza la velocidad de seguimiento de la mira."),
    c("lock","Target Lock","Conserva el objetivo elegido aunque salga del círculo."),
    c("autoAim","Auto Aim","Busca un objetivo en todo el tablero."),
    c("sticky","Sticky Aim","Amplía el margen de retención al 150 %."),
    c("stickLock","Sticky Target Lock","Conserva la selección durante breves pérdidas de visibilidad."),
    c("snap","Aim Snap","Centra al instante la mira en el bot elegido."),
    slider("smooth","Aimbot Smoothness",0,100,1,"%"),c("fov","FOV Visible"),
    choice("activation","Activación",{"Continua","Mantén G"}),
    actions({"clearTarget","Clear Target"},{"nextTarget","Siguiente"}))
block(2,"Prediction",
    c("shake","Aim Shake"),slider("wobble","Intensidad",1,15,1," px"),
    c("head","Head Only Mode","Usa el punto superior de la ficha como zona de contacto."),
    choice("part","Hit Part",{"Body","Head","Random"}),
    c("leadOn","Projectile Lead Prediction"),
    slider("leadScale","Lead Scale",0,200,5,"%"),
    slider("chance","Hit Chance",0,100,1,"%"),
    choice("priority","Prioridad",{"Mira","Distancia","Menor vida"}),
    actions({"ignore","Ignorar elegido"},{"cleanIgnore","Quitar filtros"}),meter("ignore"))
block(2,"Move Crosshair",
    slider("offsetX","Offset X",-80,80,1," px"),slider("offsetY","Offset Y",-55,55,1," px"),
    actions({"centerAim","Centrar"},{"aimSave","Guardar ajuste"},{"aimLoad","Cargar"}),
    tip("Cada herramienta tiene su propio ajuste de radio, suavidad y predicción."))
at("Rage")
block(1,"Ragebot · fichas",
    c("rage","Ragebot","Al empezar una ronda mueve tu ficha detrás del bot elegido."),
    choice("rageTarget","Rage target",{"Ninguno","Auto","Nova","Eco","Lux","Axi","Sol","Río","Mia","Zen"}),
    actions({"clearRage","Clear Ragebot Target"},{"runRage","Probar ahora"}),
    c("knife","Kniferage","Aplica Toque al colocarte detrás de una ficha."),
    c("rapid","Rapid Fire","Mantén pulsado el tablero para repetir pulsos."),
    slider("rate","Intervalo rápido",50,450,10," ms"),
    c("smart","Smart Orbit Target","Ajusta el radio de la órbita en los bordes."),
    c("boxes","Show Hitboxes"),actions({"resetBoxes","Reset All Hitboxes"}))
block(2,"Laboratorio",
    c("oneshot","One Shot Mode","Los contactos válidos agotan la vida del bot."),
    c("infinite","Infinite Ammo","Evita el consumo de cargas del tablero."),
    actions({"spawn","Bot Spawner"},{"random","Randomizer"}),
    choice("kit","Loadout",{"Kit 1","Kit 2","Kit 3"}),
    actions({"kitSave","Guardar kit"},{"kitLoad","Equipar kit"}),meter("testTool"),meter("damage"))
at("ESP")
block(1,"Player ESP",
    choice("espMaster","ESP Enabled"),c("skeleton","Skeleton ESP"),c("box","Box ESP"),c("highlight","Highlights"),c("filled","Filled ESP"),
    choice("names","Name ESP"),choice("healthBar","Health Bar"),c("hpText","Health Text"),c("headDot","Head Dot"),
    c("distance","Distance"),c("arrows","Arrows ESP"),c("trace","Tracer ESP"),c("look","Look Direction"),
    choice("showMate","Teammates"),slider("maxDist","Max distance",40,650,10," px"),slider("espSize","ESP Text Size",8,15,1," px"))
block(2,"Projectile ESP",
    c("bullet","Bullet ESP"),c("tracers","Bullet Tracers"),c("radar","Minimap with player positions"),
    c("mapNames","Show names in minimap"),c("npc","NPC Detection"),
    c("npcOnly","Targets NPC Only","Ignora a ECO, la ficha de invitado simulada."),
    c("mines","Reveal Hidden Mines","Muestra las dos trampas de la prueba de minas."),
    actions({"testMines","Activar minas"},{"testWatch","Simular espectador"}),
    c("watch","Spectator Alert"),c("team","Team Check","LUX se considera del equipo verde."),
    c("occlusion","Wall Check","Excluye las fichas que quedan tras la barrera."))
block(2,"Colores ESP",slider("visibleHue","Visible Color",0,360,5,"°"),
    slider("hiddenHue","Hidden Color",0,360,5,"°"),slider("teamHue","Teammate Color",0,360,5,"°"),c("palette","Aplicar colores ESP"))
at("Movement")
block(1,"Movimiento libre",
    tip("J y L desplazan la ficha. I y M controlan el vuelo. Pulsa U para saltar o usa las flechas de este panel."),
    actions({"left","←"},{"up","↑"},{"down","↓"},{"right","→"},{"jump","Salta"}),
    c("fly","Fly"),c("noclip","Noclip","Permite atravesar la barrera con los controles de movimiento."),
    c("autoStrafe","Auto Strafe"),slider("strafeRate","Auto Strafe Speed",20,260,5," px/s"),
    slider("flight","Fly Speed",20,500,10," px/s"),slider("walk","Walk Speed",20,300,5," px/s"),
    c("sprint","Sprint"),c("duck","Crouch"),actions({"brake","Freno"},{"slide","Slide"},{"vault","Vault"}))
block(2,"Saltos",
    c("jumpAll","Infinite Jump"),c("double","Double Jump"),c("doubleAll","Infinite Double Jumps"),
    c("hopJump","Bunnyhop"),c("slideHop","Slide Hop"),c("spinSelf","Spinbot"),c("slideBoost","Slide Boost"),
    slider("jumpPower","Jump Boost",60,420,10," px/s"),slider("gravity","Gravity Changer",100,1200,25," px/s²"),
    c("long","Long Neck"),c("invis","Invisibility"),c("void","Anti Void","Recupera la posición segura en la prueba de vacío."),
    c("antiToss","Anti Fling"),c("wallRun","Wall Run"),c("buffer","Jump Buffer"),c("coyote","Coyote Time"),
    actions({"wallJump","Wall Jump"},{"drop","Probar vacío"}))
at("World")
block(1,"Aspecto del tablero",
    c("xray","X-Ray","Vuelve translúcida la barrera central."),c("clean","Remove Decorations"),
    choice("sky","Custom Sky",{"Bosque","Noche","Ámbar","Hielo"}),
    choice("texture","Textures",{"Cuadrícula","Rayas","Liso","Puntos"}),
    c("colorFix","Color Fixer"),slider("light","Lighting Changer",20,180,5,"%"),
    c("full","Fullbright"),c("fog","No Fog"),c("shadows","Remove Shadows"),
    slider("hour","Hour Changer",0,23,1," h"))
block(2,"Play Song (with ID)",
    edit("song","Audio ID"),slider("volume","Volumen",0,100,5,"%"),
    actions({"music","Reproducir"},{"mute","Parar"}),meter("audio"),
    tip("Solo se reproduce audio permitido en tu experiencia de Studio. Se detiene al cerrar."))
at("Legit")
block(1,"Precisión manual",
    c("legit","Legitbot","Ayuda suave solo a menos de 35 px del objetivo."),
    c("trigger","Triggerbot","Lanza pulsos al mantener la mira sobre una ficha."),
    c("fire","Auto Fire","Repite pulsos hacia el cursor mientras juegas."),
    slider("wait","Trigger delay",0,700,25," ms"),choice("triggerMode","Trigger",{"Continuo","Mantén H"}),
    actions({"trainer","Aim Trainer"},{"endTrainer","Terminar"}),meter("trainer"))
block(2,"Cámara del tablero",
    slider("zoom","Camera Zoom",100,275,5,"%"),slider("fovCam","Camera FOV",50,130,1,"°"),
    c("third","Third Person","Sigue la ficha verde con zoom."),
    c("free","Freecam","Toca la zona que quieras centrar en el tablero."),
    c("spec","Spectator"),choice("specTarget","Spectator",{"Nova","Eco","Lux","Axi"}),
    c("orbitCam","Orbital camera"),choice("shoulder","Hombro",{"Centro","Izquierdo","Derecho"}),
    choice("view","Vista",{"1","2","3"}),actions({"saveCam","Guardar"},{"goCam","Cargar"},{"delCam","Borrar"}),
    actions({"tour","Recorrido"},{"homeCam","Restablecer vista"}),c("camShake","No Camera Shake"))
block(1,"Visuals",
    choice("cross","Crosshair"),slider("crossHue","Crosshair hue",0,360,5,"°"),c("rgbAim","RGB Crosshair"),
    c("noScope","No Scope Overlay"),c("noRet","No Scope Reticle"),c("noTrail","No Gun Tracers"),
    c("noFlash","No Muzzle Flash"),c("noMark","No Hitmarker"),c("noBurn","No Burn Effect"),
    c("noVig","No ADS Vignette"),c("noSprint","No Sprint Animation"),c("noShot","No Shoot Animation"),
    c("noEquip","No Equip Animation"),c("noReload","No Reload Animation"),c("noMotion","No Viewmodel Motion"),
    actions({"effects","Probar efectos"},{"scope","Zoom"}))
at("Teleports")
block(1,"Waypoints System",
    choice("slot","Punto",{"1","2","3","4","5"}),edit("pointName","Nombre"),meter("wp"),
    actions({"saveWP","Guardar"},{"goWP","Visitar"},{"delWP","Borrar"}),
    c("points","Render Waypoints"),c("clickTP","Click Teleport","Al tocar el tablero mueve la ficha verde."),
    actions({"tp","Teleport"},{"behind","TP Behind Target"}),
    actions({"peekSave","Guardar origen"},{"peekBack","Peek Return"}))
block(2,"Retorno",
    c("deathMark","Render Last Death Position"),actions({"death","TP to Last Death Position"},{"camTP","TP to Freecam"}),
    actions({"saveSpawn","Guardar respawn"},{"delSpawn","Borrar respawn"}),
    c("spawnHere","Custom Respawn"))
at("Spoof")
block(1,"Ficha visual",
    choice("device","Device",{"PC","Mobile","Console","VR"}),
    choice("rank","Rank",{"Bronce","Plata","Oro","Diamante","Maestro"}),
    slider("streak","Streak",0,999,1),slider("elo","ELO",0,5000,10),slider("glory","Glory",0,9999,1),
    slider("keysFake","Keys",0,9999,1),slider("ticket","Skin Tickets",0,9999,1))
block(2,"Badges · solo vista previa",
    meter("cardRank"),meter("cardItems"),meter("cardBadges"),
    c("premium","Premium Badge Spoof"),c("verified","Verified Badge Spoof"),c("influencer","Influencer Badge Spoof"),
    c("admin","Admin Badge Spoof"),actions({"badges","Force Refresh Badges"}))
block(2,"Cosméticos locales",
    choice("skin","Unlock Skins",{"Original","Solar","Cielo","Lavanda","Rosa"}),
    choice("wrap","Unlock Wraps",{"Liso","Anillo","Doble","Franjas"}),
    choice("charm","Charms",{"Ninguno","Estrella","Omega","Corazón"}),
    choice("emote","Emotes",{"Saludo","Giro","Salto","Baile"}),
    actions({"playEmote","Ver emote"},{"cosReset","Restaurar aspecto"}))
at("Players")
block(1,"Efectos de la ficha",
    c("smoke","Anti Smoke"),c("dazzle","No Flashbang"),c("arms","Invisible Arms"),
    c("respawn","Auto Respawn"),slider("respDelay","Respawn delay",1,8,1," s"),
    actions({"effects","Probar efectos"},{"respawnNow","Reaparecer"}),
    actions({"toMove","Invisibility y Long Neck"}))
block(2,"Replay de la arena",
    c("autoReplay","Kill Replay automático"),actions({"replay","Ver últimos 6 s"},{"endReplay","Volver en vivo"}),
    meter("history"),tip("Reproduce las posiciones y la salud de las fichas. La simulación se pausa durante la repetición."))
at("Configs")
block(1,"Preferencias",
    choice("theme","Custom Theme",{"Personal","Menta","Océano","Rosa","Oro"}),c("silentLoad","Silent Load"),
    c("stream","Streamer Mode"),c("boost","FPS Boost","Reduce los efectos y la frecuencia de dibujo del tablero."),
    c("fpsPlot","FPS Graph"),c("pingPlot","Ping Graph"),meter("runtime"),meter("perf"),meter("memory"),
    slider("fpsAlert","Alerta de FPS",0,60,5," fps"),
    choice("fontFace","Fuente",{"Gotham","Ubuntu","Code"}),c("compact","Tamaño compacto"),
    actions({"undo","Deshacer"},{"redo","Rehacer"},{"reset","Emergencia"}),
    actions({"toAim","FOV y suavidad"},{"toCam","Zoom y FOV"}))
block(2,"Sesión y diagnóstico",
    actions({"rejoin","Rejoin Server · local"},{"gameID","Copy Game/ID"}),
    edit("share","Datos"),actions({"export","Exportar JSON"},{"import","Importar JSON"}),
    actions({"diagnose","Diagnóstico"},{"logs","Historial"}),meter("log"),
    tip("Copia o pega en Datos. Los perfiles se guardan en memoria hasta cerrar. El ping solo aparece si Studio proporciona una muestra."))
at("Credits")
block(1,"Atajos de la arena",
    tip("J / L desplazan la ficha. I / M controlan el vuelo. U salta. G y H se usan al elegir el modo de mantener."),
    tip("N cambia de objetivo. B cambia el de Rage. Usa el buscador y marca secciones con estrellas para volver a ellas."))
at("Players")
block(2,"Ajustes de replay",
    choice("record","Grabar"),slider("playSpeed","Velocidad del replay",25,200,25,"%"),
    actions({"pauseFilm","Pausa / seguir"},{"clearFilm","Borrar grabación"}))
at("Spoof")
block(1,"Accesorios",
    slider("charmSize","Tamaño",8,22,1," px"),slider("charmX","Posición X",-20,30,1," px"),
    slider("charmY","Posición Y",-15,20,1," px"),edit("hex","Color HEX"),
    c("colorWrap","Usar color HEX en el acabado"))
at("Configs")
block(2,"Acceso rápido",
    choice("language","Menú",{"Español","English"}),
    choice("hud","Estadísticas",{"Derecha","Izquierda","Ocultas"}),
    choice("tabs","Orden",{"Original","A–Z","Inverso"}),
    choice("effectsUI","Avisos"),
    actions({"report","Informe de sesión en Datos"}))
at("Movement")
block(1,"Opciones de vuelo",
    slider("accel","Aceleración",1,25,1),slider("vSpeed","Velocidad vertical",20,500,10," px/s"),
    c("low","Low Gravity"),c("peekHold","Peek Return · mantén Alt"))
local pages54={"General","Objetivos","Puntería","FOV","ESP","Ajustes","Studio"}
at("Configs")
local function card(view,col,title,...)
    block(col,title,...)
    local group=panels[col][#panels[col]]
    group.view=view
end
local targets={"General","Auto"}
for _,n in ipairs(Names) do targets[#targets+1]=n end
local function who(id,label) return choice(id.."Who",label,targets) end
local function several(id,label) return {kind="multi",id=id.."List",label=label} end
local function mirror(kind,id)
    for _,g in ipairs(groups) do for col=1,2 do for _,chunk in ipairs(g[col]) do
        for _,r in ipairs(chunk.rows) do
            if r.kind==kind and r.id==id then
                local o=copyTable(r);o.linked=true;return o
            end
        end
    end end end
    error("Control desconocido "..id)
end
local function shared(id) return mirror("slider",id) end
local function switch(id) return mirror("check",id) end
local function hue(id,name) return slider(id,name,0,360,1,"°") end
local function pct(id,name) return slider(id,name,0,100,1,"%") end
card(2,1,"Objetivo independiente",
    who("fling","Fling Target"),who("tp","Teleport"),who("assist","Aimbot"),who("soft","Smoothlock"),
    who("flick","Flickbot"),who("sticky","Sticky Aim"),who("farm","Auto Farm"),
    mirror("option","rageTarget"),actions({"clearRage","Clear Ragebot Target"},{"clearPicks","Limpiar selección"}),
    tip("General usa el Target de AIM. Auto elige entre las fichas disponibles. Añade SOL, RÍO, MIA y ZEN en RAGE."))
card(2,2,"Varios objetivos",
    several("silent","Silent Aim"),several("project","Projectile TP"),several("knife","Kniferage"),
    several("orbit","Orbit"),several("peek","Void Spam"),
    tip("Marca una o varias fichas. Sin marcas, Kniferage usa el objetivo de Rage. Void Spam se queda en su posición y los demás usan General."))
card(3,1,"Aimbot",switch("assist"),shared("smooth"),pct("assistPower","Strength"),mirror("option","part"))
card(3,1,"Silent Aim",switch("silent"),choice("silentPart","Hit Part",parts),pct("silentChance","Hit Chance"))
card(3,1,"Smoothlock",switch("soft"),pct("softSmooth","Smoothness"),choice("softPart","Part",parts))
card(3,2,"Flickbot",switch("flick"),pct("flickSmooth","Smoothness"),pct("flickPower","Strength"))
card(3,2,"Sticky Aim",switch("sticky"),pct("stickySmooth","Smoothness"),pct("stickyPower","Strength"),choice("stickyPart","Part",parts))
card(3,2,"Prioridad en la arena",tip("Seguimiento de la mira por orden de prioridad. Sticky, Smoothlock y Aimbot. Al lanzar, Projectile TP precede a Silent Aim y Flickbot."))
for i,t in ipairs(Modes) do
    local k=t[1]
    card(4,i%2==1 and 1 or 2,t[2].." · FOV",
        c(k.."Circle","Visible · "..t[2],"Dibuja el círculo sin activar el modo."),
        slider(k.."R","Radius",5,320,5," px"),hue(k.."Hue","Color"))
end
card(4,2,"Círculos",actions({"circles","Ver los cinco"},{"hideCircles","Ocultar todos"}),
    tip("Los radios se miden en píxeles de la arena. El control general FOV Radius cambia los cinco. Los círculos con el mismo radio se superponen."))
card(5,1,"ESP · apariencia",pct("glow","Lightness"),pct("alpha","Transparency"),shared("maxDist"),
    c("individual","Colores por elemento","Elige el color de cada elemento con su deslizador."),
    tip("La barra muestra el color elegido. Mover cualquier tono activa la paleta independiente."))
for i,t in ipairs(Tint) do
    local col=i<=9 and 1 or 2
    if i==1 or i==10 or i==17 then card(5,col,i==1 and "Fichas" or i==10 and "Líneas y mapa" or "Detección") end
    local list=panels[col][#panels[col]].rows
    list[#list+1]=hue("ink_"..t[1],t[2])
end
card(6,1,"Rage · radios y tiempos",
    slider("auraDist","Melee Aura · radio",8,220,1," px"),shared("orbit"),shared("strafe"),shared("radius"),
    slider("farmRadius","Auto Farm · radio",10,650,5," px"),slider("parryMs","Parry · retardo",0,1000,10," ms"))
card(6,1,"Movimiento",shared("flight"),shared("walk"),slider("spinRate","Spinbot · velocidad",0,1080,10," °/s"),
    slider("slideX","Slide Boost",100,500,5,"%"),shared("strafeRate"),slider("jumpX","Jump Boost",25,300,5,"%"),
    slider("neckLen","Long Neck",3,50,1," px"),slider("gravPct","Gravity Changer",10,300,5,"%"))
card(6,2,"Ritmo y práctica",slider("triggerHz","Triggerbot",1,15,1," /s"),slider("fireHz","Auto Fire",1,15,1," /s"),
    slider("duration","Aim Trainer",5,180,5," s"),actions({"trainer","Empezar práctica"},{"endTrainer","Terminar"}))
card(6,2,"Cámara y Freecam",shared("zoom"),shared("fovCam"),
    slider("freeSpeed","Freecam Speed",25,600,5," px/s"),slider("freeZoom","Freecam Zoom",100,300,5,"%"),
    slider("freeFov","Freecam FOV",50,130,1,"°"),tip("En Freecam usa las flechas o toca la arena para cambiar el centro."))
card(6,2,"Mundo y audio",pct("glass","X-Ray · transparencia"),shared("hour"),shared("volume"),
    slider("bass","Bass",-30,10,1," dB"),slider("mids","Mids",-30,10,1," dB"),slider("treble","Treble",-30,10,1," dB"))
card(1,1,"Tema original · V5.3",
    choice("oldTheme","Tema V5.3",{"Crimson","Ocean","Violet","Emerald","Amber","Mono","Custom"}),
    edit("customBg","Fondo HEX"),edit("customBtn","Botones HEX"),edit("customAccent","Acento HEX"),
    c("use53","Usar tema V5.3"),actions({"setCustom","Aplicar tema personalizado"}))
card(1,2,"Reglas de la arena",
    switch("vote"),mirror("option","map"),switch("ban"),mirror("option","ban"),switch("queue"),
    choice("queueMode","Queue",{"Estándar","Práctica","Solo dianas","Revancha"}),
    actions({"lobby","Entrar en cola"},{"new","Nueva ronda"}))
card(7,1,"Join Server · mismo lugar",
    edit("serverId","Server ID"),actions({"join","Join Server"},{"cancelJoin","Cancelar"}),meter("join"),
    tip("Usa el JobId de una instancia pública de tu propio lugar. Pulsa dos veces para confirmar. Requiere el modelo instalado."))
card(7,1,"Escena 3D · V5.3",
    c("liveLight","Iluminación 3D"),slider("brightness3d","Brillo",0,5,1),shared("hour"),
    c("liveCC","Corrección de color 3D"),slider("contrast","Contraste",-100,100,1,"%"),slider("saturation","Saturación",-100,100,1,"%"),
    c("liveZoom","Zoom de la cámara 3D"),slider("camDist","Distancia",1,50,1," studs"),
    slider("panTime","Duración del paneo",5,30,1," s"),slider("panAngle","Ángulo",5,45,5,"°"),
    actions({"pan","Paneo"},{"undoScene","Restaurar 3D"}))
card(7,2,"Visor 3D de emotes · V5.3",
    {kind="preview",id="preview"},edit("emoteId","Animation ID"),
    actions({"emoteNext","Siguiente"},{"emotePlay","Ver"},{"emotePause","Pausa"},{"emoteStop","Parar"}),
    meter("emoteStatus"),slider("emoteSpeed","Velocidad",25,200,25,"%"),slider("emoteZoom","Distancia",60,180,10,"%"),
    slider("emoteYaw","Rotación",0,360,5,"°"),c("loopEmote","Repetir emote"),
    tip("Prueba una animación permitida para tu avatar. Solo cambia la vista previa del menú."))

local function launchMenu()
    local client=game:GetService("Players").LocalPlayer
    assert(client,"Usa un LocalScript en StarterPlayerScripts.")
    local host=assert(client:WaitForChild("PlayerGui",20),"No se ha cargado PlayerGui.")
    local uis=game:GetService("UserInputService")
    local rs=game:GetService("RunService")
    local name="OmegaStudio54"
    local previous=host:FindFirstChild("OmegaArena533")
    if previous then previous:Destroy() end
    local old=host:FindFirstChild(name)
    if old then old:Destroy() end
    local m=gameModel()
    local p,f=m.p,m.flags
    local alive=true
    local focused=true
    local releaseStudio,chromeButtons=nil,{}
    local events={}
    local pendingError=false
    local function on(signal,fn)
        events[#events+1]=signal:Connect(function(...)
            if not alive then return end
            local ok,err=pcall(fn,...)
            if not ok and alive and not pendingError then
                pendingError=true
                warn("[Omega 5.4.1] "..tostring(err))
                local window=host:FindFirstChild(name)
                if window then
                    local detail=Instance.new("TextLabel")
                    detail.Name="OmegaError";detail.TextWrapped=true
                    detail.BackgroundColor3=Color3.fromRGB(66,20,17);detail.TextColor3=Color3.fromRGB(255,230,204)
                    detail.Position=UDim2.new(.07,0,.78,0);detail.Size=UDim2.new(.86,0,0,82)
                    detail.TextSize=14;detail.ZIndex=20
                    detail.Text="Error en Omega 5.4.1. Copia esta línea para revisar el fallo.\n"..tostring(err):sub(1,270)
                    detail.Parent=window
                end
            end
        end)
    end
    local function retire()
        if not alive then return end
        alive=false
        if releaseStudio then releaseStudio() end
        for _,e in ipairs(events) do e:Disconnect() end
        events={}
    end
    local screen=Instance.new("ScreenGui")
    screen.Name=name;screen.IgnoreGuiInset=false;screen.ResetOnSpawn=false
    screen.DisplayOrder=35;screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    screen.Parent=host
    on(screen.Destroying,retire)
    local rgb=Color3.fromRGB
    local deep,inset,edge,track=rgb(5,14,16),rgb(8,21,23),rgb(32,57,51),rgb(22,46,40)
    local muted,bright,alert,aqua=rgb(138,162,154),rgb(225,237,230),rgb(248,156,120),rgb(113,200,215)
    local accent=Color3.fromHSV(p.hue/360,0.56,0.99)
    local px=UDim2.fromOffset
    local function box(parent,kind,key,x,y,w,h,fill,z)
        local o=Instance.new(kind)
        o.Name=key;o.Position=px(x,y);o.Size=px(w,h)
        o.BackgroundColor3=fill or deep;o.BackgroundTransparency=fill and 0 or 1
        o.BorderSizePixel=0;o.ZIndex=z or 1
        if kind=="TextButton" or kind=="TextLabel" or kind=="TextBox" then
            o.Text="";o.TextColor3=bright;o.TextSize=12;o.Font=Enum.Font.Gotham
            o.TextXAlignment=Enum.TextXAlignment.Left;o.TextTruncate=Enum.TextTruncate.AtEnd
            if kind=="TextButton" then o.AutoButtonColor=false end
        end
        o.Parent=parent
        return o
    end
    local function panel(parent,key,x,y,w,h,bg,z) return box(parent,"Frame",key,x,y,w,h,bg,z) end
    local function corner(o,r)
        local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r);c.Parent=o
    end
    local function border(o,col,thick)
        local a=Instance.new("UIStroke")
        a.Color=col;a.Thickness=thick or 1;a.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
        a.Parent=o;return a
    end
    local function label(parent,key,text,x,y,w,h,col,size,bold,align,z)
        local t=box(parent,"TextLabel",key,x,y,w,h,nil,z)
        t.Text=text;t.TextColor3=col or bright;t.TextSize=size or 12
        if bold then t.Font=Enum.Font.GothamBold end
        t.TextXAlignment=Enum.TextXAlignment[align or "Left"]
        return t
    end
    local function button(parent,key,text,x,y,w,h,callback,bg,z)
        local o=box(parent,"TextButton",key,x,y,w,h,bg,z)
        o.Text=text;o.TextSize=11;o.TextXAlignment=Enum.TextXAlignment.Center
        o.Font=Enum.Font.GothamBold
        if bg then
            corner(o,3)
            if bg==track then table.insert(chromeButtons,{o=o,base=bg}) end
            if key:sub(1,4)~="Tab_" and key~="Main_pause" then
                on(o.MouseEnter,function() o.BackgroundColor3=bg:Lerp(bright,0.12) end)
                on(o.MouseLeave,function() o.BackgroundColor3=bg end)
            end
        end
        on(o.Activated,function() if alive then callback(o) end end)
        return o
    end
    local width,height,compact,left,top,headH=920,632,false,nil,nil,60
    local expanded,drag,sliding,maximized=true,nil,nil,false
    local selected,scrollRows,tabItems,controls,heads=1,{},{},{},{}
    local fit,refresh,render,changeTab,finishDrag,dispatch
    local menuKeys={"K","Insert","RightShift","F6"}
    local ui={cuts={},keys={},frames=0,delta=0}
    local root=panel(screen,"OmegaWindow",0,0,width,height,deep)
    root.Active=true;corner(root,16)
    local line=border(root,edge,1)
    local scale=Instance.new("UIScale");scale.Parent=root
    local upper=panel(root,"Top",0,0,width,headH,nil,10)
    local logo=label(upper,"Omega","Ω",14,0,34,60,accent,29,true,"Center")
    ui.title=label(upper,"Heading","OMEGA HUB",54,0,106,60,bright,15,true)
    ui.alias=label(upper,"User","",176,9,126,24,bright,13,true)
    ui.badge=label(upper,"Level","",176,30,126,19,muted,10,true)
    ui.name=label(upper,"Suite","ARENA LOCAL",315,0,166,60,bright,13,true,"Center")
    ui.omegaL=label(upper,"MarkLeft","Ω",311,0,28,60,muted,18,true,"Center")
    ui.omegaR=label(upper,"MarkRight","Ω",457,0,28,60,muted,18,true,"Center")
    local badge=label(upper,"Version","V5.3.5 FIX",493,0,68,60,accent,13,true,"Center")
    for j,x in ipairs({160,302,493,561,808}) do
        ui.cuts[j]=panel(upper,"Separator",x,11,1,38,edge)
    end
    ui.headerRule=panel(upper,"HeaderRule",1,headH-1,width-2,1,edge)
    local grip=panel(upper,"Drag",0,0,561,headH,nil,7);grip.Active=true
    local content=panel(root,"Content",0,headH,width,height-headH,nil)
    local tabStrip=panel(content,"SideTabs",0,0,142,420,nil,5)
    local divider=panel(content,"Rule",142,0,1,420,edge,4)
    ui.bottomRule=panel(content,"BottomRule",1,420,width-2,1,edge,4)
    ui.live=panel(tabStrip,"Live",17,392,6,6,accent);corner(ui.live,3)
    ui.fps=label(tabStrip,"Fps","",30,382,62,26,muted,10,true)
    local count=label(tabStrip,"Enabled","",81,382,46,26,muted,10,true,"Right")
    local function minimize()
        finishDrag()
        expanded=not expanded;content.Visible=expanded
        -- La ventana suspendida no debe cambiar la pausa elegida por el jugador.
        m.x.keys={};m.x.held=false;m.goalX=nil;m.goalY=nil
        fit();refresh();render()
    end
    local function shutdown()
        retire();screen:Destroy()
    end
    local function maximize()
        finishDrag();maximized=not maximized;expanded=true;content.Visible=true
        left=nil;top=nil;fit();refresh();render()
    end
    local minus=button(upper,"Minimize","−",820,16,27,27,minimize,track,9)
    minus.TextSize=17
    ui.max=button(upper,"Maximize","",852,16,27,27,maximize,track,9)
    ui.windowIcon=panel(ui.max,"Box",8,8,11,10,nil,2)
    ui.windowLine=border(ui.windowIcon,bright,1);corner(ui.windowIcon,1)
    local close=button(upper,"Close","×",884,16,27,27,shutdown,rgb(53,34,34),9)
    close.TextColor3=rgb(255,168,152);close.TextSize=18
    for j,cap in ipairs({"Reset","Menú","Cerrar"}) do
        local key=j
        local b=button(upper,"Hotkey"..j,"",0,0,80,30,function()
            if key==1 then dispatch("reset") elseif key==2 then minimize() else shutdown() end
        end,nil,8)
        local k=label(b,"Key"..j,({"Z","K","Supr"})[j],0,4,22,22,accent,10,true,"Center")
        k.BackgroundColor3=track;k.BackgroundTransparency=0;corner(k,4)
        local l=label(b,"Action"..j,cap,27,0,43,30,muted,11,true)
        ui.keys[j]={button=b,code=k,label=l}
    end
    local function position(x,y)
        local v=screen.AbsoluteSize
        local w,h=width*scale.Scale,(expanded and height or headH)*scale.Scale
        left=bound(x,0,math.max(0,v.X-w));top=bound(y,0,math.max(0,v.Y-h))
        root.Position=px(math.floor(left),math.floor(top))
    end
    local function validInput(i)
        return i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch
    end
    local function matches(start,i)
        if start.UserInputType==Enum.UserInputType.Touch then return i==start end
        return i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.MouseButton1
    end
    on(grip.InputBegan,function(i)
        if validInput(i) and not drag and not sliding then
            drag={input=i,x=i.Position.X,y=i.Position.Y,ox=left,oy=top}
        end
    end)
    local x=m.x
    local aux={prev={},next={},stars={},index={},find=0,metrics={},uptime=0,low=false,refresh=-1}
    local sound=Instance.new("Sound");sound.Name="ArenaAudio";sound.Looped=true;sound.Parent=screen
    local function snapshot()
        local a=copy(p);a.share=nil;a.serverId=nil
        return {options=a,flags=copy(f)}
    end
    local function remember()
        if sliding and sliding.recorded then return end
        if sliding then sliding.recorded=true end
        if #aux.prev>=32 then table.remove(aux.prev,1) end
        aux.prev[#aux.prev+1]=snapshot();aux.next={}
    end
    local function apply(slot, fromImport)
        if type(slot)~="table" or type(slot.flags)~="table" or type(slot.options)~="table" then return false end
        local params,switch=copy(p),{}
        for _,a in ipairs(controls) do
            local r=a.def
            if r.id then
                local val=slot.options[r.id]
                if r.kind=="check" then switch[r.id]=slot.flags[r.id]==true
                elseif val~=nil and r.kind=="multi" then
                    if type(val)~="number" or val%1~=0 or val<0 or val>255 then return false end
                    params[r.id]=val
                elseif val~=nil and r.kind=="slider" then
                    if type(val)~="number" or val~=val or val<r.lo or val>r.hi then return false end
                    params[r.id]=r.lo+math.floor((val-r.lo)/r.step+.5)*r.step
                elseif val~=nil and r.kind=="option" then
                    if type(val)~="number" or not r.items[val] then return false end
                    params[r.id]=val
                elseif r.kind=="input" and r.id~="share" and r.id~="serverId" and type(val)=="string" then
                    params[r.id]=(r.id=="song" or r.id=="emoteId") and val:gsub("%D",""):sub(1,18) or shortAlias(val)
                end
            end
        end
        if fromImport then remember() end
for k,v in pairs(params) do p[k]=v end
        for k in pairs(f) do f[k]=false end
        for k,v in pairs(switch) do f[k]=v end
        m.ammo=math.min(m.ammo,p.batch);x.pin=nil;maximized=false
        fit();return true
    end
    local studio={section=1,nav={},readTheme=originalTheme(),circles={},join="Introduce un JobId público.",custom={},pending=nil}
    local equalizer=Instance.new("EqualizerSoundEffect")
    equalizer.Name="OmegaEQ";equalizer.Parent=sound
    studio.scene=newScene(client,function(msg) m.say(msg) end)
    local channels=panel(content,"ConfigSections",0,0,500,32,nil,5)
    channels.Visible=false
    local function switchSection(n)
        finishDrag()
        studio.section=n
        for i,b in ipairs(studio.nav) do
            b.BackgroundColor3=i==n and accent or track;b.TextColor3=i==n and deep or bright
        end
        if n~=7 and studio.avatar then studio.avatar.Stop() end
        if scrollRows[9] then scrollRows[9].page.CanvasPosition=Vector2.new(0,0) end
        fit();refresh();render()
    end
    for i,title in ipairs(pages54) do
        local n=i
        local b=button(channels,"Section"..i,title,0,0,70,25,function() switchSection(n) end,track,5)
        b.Position=UDim2.new((i-1)/#pages54,1,0,1)
        b.Size=UDim2.new(1/#pages54,-3,0,25)
        studio.nav[i]=b
    end
    ui.radar=button(upper,"QuickRadar","Ver radar",346,30,103,23,function()
        if not expanded then minimize() end
        remember();m.wake()
        m.set("radar",not f.radar)
        changeTab(3)
        m.say(f.radar and "Radar activo en la esquina superior izquierda del tablero." or "Radar oculto.")
        refresh();render()
    end,track,9)
    local function controller()
        local store=game:GetService("ReplicatedStorage")
        return store:FindFirstChild("Omega54Join")
    end
    local function join()
        if not serverFormat(p.serverId) then studio.join="ID no válido. Usa el JobId completo.";return end
        if p.serverId:lower()==tostring(game.JobId):lower() then studio.join="Ya estás en esa instancia.";return end
        local remote=controller()
        if not remote or not remote:IsA("RemoteEvent") then studio.join="Instala el modelo en ServerScriptService.";return end
        if studio.pending~=p.serverId or aux.uptime>(studio.untilTime or 0) then
            studio.pending=p.serverId;studio.untilTime=aux.uptime+6;studio.join="Pulsa de nuevo en 6 s para salir de esta sala.";return
        end
        studio.pending=nil;studio.join="Solicitando traslado…"
        remote:FireServer(p.serverId)
    end
    local function attachJoin()
        local event=controller()
        if event and event:IsA("RemoteEvent") and studio.remote~=event then
            studio.remote=event
            on(event.OnClientEvent,function(msg) if type(msg)=="string" then studio.join=msg end end)
        end
    end
    attachJoin()
    on(game:GetService("ReplicatedStorage").ChildAdded,attachJoin)
    local function command54(id)
        if id=="join" then join()
        elseif id=="cancelJoin" then studio.pending=nil;studio.join="Confirmación anulada."
        elseif id=="setCustom" then
            for _,key in ipairs({"customBg","customBtn","customAccent"}) do
                if not p[key]:match("^#?%x%x%x%x%x%x$") then m.say("Usa seis cifras hexadecimales.");return true end
            end
            remember();p.oldTheme=7;f.use53=true
        elseif id=="undoScene" then
            f.liveCC=false;f.liveLight=false;f.liveZoom=false;studio.scene.stopScene()
        elseif id=="pan" then studio.scene.pan()
        elseif id:sub(1,5)=="emote" then
            local api=studio.avatar
            if not api then m.say("El visor 3D no está disponible.");return true end
            if id=="emotePlay" then
                local ok,msg=api.SelectAnimation(p.emoteId)
                if ok then ok,msg=api.Play() end
                if not ok then m.say(msg or "Animación no disponible.") end
            elseif id=="emoteStop" then api.Stop()
            elseif id=="emotePause" then api.TogglePause()
            elseif id=="emoteNext" then
                local list=api.Rescan()
                if #list==0 then m.say("Sin animaciones disponibles. Escribe un ID.");return true end
                studio.idx=(studio.idx or 0)%#list+1
                local item=list[studio.idx]
                p.emoteId=tostring(item.id);api.SelectAnimation(item.id,item.label)
            end
        else return false end
        return true
    end
    local function syncStudio()
        local skin=studio.readTheme(p)
        root.BackgroundColor3=f.use53 and skin.background or deep
        if f.use53 then accent=skin.accent end
        for _,b in ipairs(chromeButtons) do
            b.o.BackgroundColor3=f.use53 and skin.button or b.base
        end
        for i,b in ipairs(studio.nav) do
            b.BackgroundColor3=i==studio.section and accent or (f.use53 and skin.button or track)
            b.TextColor3=i==studio.section and deep or bright
        end
        for _,a in ipairs(heads) do a.card.BackgroundColor3=f.use53 and skin.holder or inset end
        equalizer.LowGain=p.bass;equalizer.MidGain=p.mids;equalizer.HighGain=p.treble
        studio.scene.sync(p,f)
        if studio.avatar then
            studio.avatar.SetSpeed(p.emoteSpeed/100);studio.avatar.SetLoop(f.loopEmote==true)
            studio.avatar.SetView(p.emoteYaw,p.emoteZoom/100)
        end
    end
    local function command(id)
        if command54(id) then return true end
        if id=="report" then
            local ok,str=pcall(function()
                return game:GetService("HttpService"):JSONEncode({version="5.3.5 FIX",runtime=math.floor(aux.uptime),
                    fps=ui.fps.Text,ping=aux.ping,rounds=m.turn,wins=m.wins,shots=m.shots,hits=m.hits,
                    damage=x.damage,bots=#m.bots,events=x.log})
            end)
            p.share=ok and str or "";m.say(ok and "Informe en Configs · Datos" or "Sin datos")
        elseif id=="undo" or id=="redo" then
            local from,to=aux.prev,aux.next
            if id=="redo" then from,to=to,from end
            if #from==0 then m.say("Historial vacío.") else to[#to+1]=snapshot();apply(table.remove(from)) end
        elseif id=="export" then
            local ok,str=pcall(function() return game:GetService("HttpService"):JSONEncode(snapshot()) end)
            p.share=ok and str or "";m.say(ok and "Selecciona Datos y copia el texto." or "No se pudo exportar.")
        elseif id=="import" then
            local ok,obj=pcall(function() return game:GetService("HttpService"):JSONDecode(p.share) end)
            if ok and apply(obj, true) then
    m.say("Preferencias importadas.")
else
    m.say("JSON incorrecto. Revisa los datos.")
end
        elseif id=="gameID" then
            p.share=tostring(game.PlaceId);m.say("El ID está en Datos. Selecciónalo y cópialo.")
        elseif id=="music" then
            if not p.song:match("^%d+$") then m.say("Escribe un ID numérico permitido.");return true end
            local ok=pcall(function() sound:Stop();sound.SoundId="rbxassetid://"..p.song;sound.Volume=p.volume/100;sound:Play() end)
            m.say(ok and "Audio solicitado. Comprueba los permisos del recurso." or "Audio no disponible.")
        elseif id=="mute" then sound:Stop()
        elseif id=="toMove" then changeTab(4)
        elseif id=="toCam" then changeTab(6);aux.seek("Camera Zoom",false,true)
        else return false end
        return true
    end
    local toolsBar=panel(content,"SearchBar",0,0,500,32,nil,5)
    local query=box(toolsBar,"TextBox","Find",0,3,200,25,inset,2)
    query.PlaceholderText="  Buscar función…";query.PlaceholderColor3=muted;query.ClearTextOnFocus=false
    query.TextXAlignment=Enum.TextXAlignment.Center;corner(query,5);border(query,edge)
    query.Size=UDim2.new(1,-137,0,25)
    local function clean(v) return tostring(v):lower():gsub("[^%w]","") end
    function aux.seek(text,stars,first)
        local q=clean(text)
        if first or q~=aux.term or stars~=aux.starSearch then aux.find=0 end
        aux.term=q;aux.starSearch=stars
        for j=1,#aux.index do
            local i=(aux.find+j-1)%#aux.index+1
            local a=aux.index[i]
            if (stars and aux.stars[i]) or (not stars and a.words:find(q,1,true)) then
                aux.find=i;changeTab(a.tab);if a.tab==9 then switchSection(a.view or 1) end
                local page=scrollRows[a.tab].page
                page.CanvasPosition=Vector2.new(0,bound(a.card.Position.Y.Offset-3,0,math.max(0,page.CanvasSize.Y.Offset-page.Size.Y.Offset)))
                m.say("Sección  ·  "..a.title);return
            end
        end
        m.say(stars and "Marca una sección con la estrella." or "Sin coincidencias.");render()
    end
    on(query.FocusLost,function(enter) if enter then aux.seek(query.Text,false,true) end end)
    local more=button(toolsBar,"FindNext","Buscar  ›",0,3,75,25,function() aux.seek(query.Text,false,false) end,track)
    more.Position=UDim2.new(1,-130,0,3)
    local fav=button(toolsBar,"Favorites","★  ›",0,3,48,25,function() aux.seek("",true,false) end,track)
    fav.Position=UDim2.new(1,-49,0,3)
    local extraNames={
        tpWho="Teleport Target Lock",rageTarget="Ragebot Targetlock",peekList="Void Spam Targetlock",
        orbitList="Orbit Targetlock",flingWho="Fling Targetlock",farmWho="Auto Farm Target",
        queueMode="Auto Queues",maxDist="ESP radius",parryMs="Auto Katana Parry delay",radius="Hitbox Expander Size",
        spinRate="Spinbot Speed",neckLen="Long Neck Tamaño",glass="Xray transparency",
        triggerHz="Triggerbot shots per second",fireHz="Autofire shots per second",duration="Aim Trainer time",
        texture="Custom Textures",trainer="Aim Trainer",zoom="Custom Camera Zoom",fovCam="Custom Camera FOV",
        cross="Custom Crosshair",behind="Teleport Behind Target",camTP="TP to Freecam Position",
        alias="Name Spoof Spoofed Name",level="Level Spoof Spoofed Level",streak="Win Streak Spoof Spoofed Win Streak",
        device="Device Spoof Spoof As",rank="Rank Spoof",elo="ELO Spoof",glory="Glory Spoof",keysFake="Key Spoof",
        ticket="Skin Ticket Spoof",runtime="Runtime",rejoin="Rejoin Server",accurate="No Bullet Spread",
        charm="Unlock Charms",emote="Unlock Emotes",respDelay="Control real del respawn",
        replay="Kill Replay Camera Replay",shade="Overlay removals",rate="Rapid Fire real",death="TP to last death position",
        smooth="Aimbot Smoothnes",flight="Fly speed",kit="Loadout Presets",random="Weapon Randomizer",
        testTool="Weapon Testing",damage="Kill Counter Damage Counter",smoke="Anti Smoke",
        sky="Custom Sky",noMotion="Viewmodel Pivot Stabilizer",noScope="Overlay Removals",
        noShoot="No Shoot Animation",soft="Smooth Lock",badges="Force Refresh Badges",
        slide="Slide",part="Hit Part",priority="Priority",cleanIgnore="Ignore list",look="ESP Look Direction"
    }
    local function indexCard(card,section,tab)
        local list={section.title}
        for _,r in ipairs(section.rows) do
            if r.label then
                list[#list+1]=r.label
                if section.view==2 then list[#list+1]=r.label.." targetlock" end
                if section.view==3 or section.view==4 then list[#list+1]=section.title.." "..r.label end
            end
            if extraNames[r.id] then list[#list+1]=extraNames[r.id] end
            if r.kind=="actions" then for _,a in ipairs(r.items) do list[#list+1]=a[2].." "..(extraNames[a[1]] or "") end end
        end
        local n=#aux.index+1
        aux.index[n]={tab=tab,view=section.view,card=card,words=clean(table.concat(list," ")),title=section.title}
        local star=button(card,"Star"..n,"☆",0,3,26,24,function(o)
            aux.stars[n]=not aux.stars[n];o.Text=aux.stars[n] and "★" or "☆"
            o.TextColor3=aux.stars[n] and accent or muted
        end,nil,4)
        star.Position=UDim2.new(1,-32,0,3);star.TextSize=15;star.TextColor3=muted
    end
    dispatch=function(id)
        if command(id) then refresh();render();return end
        if id=="reset" then studio.pending=nil;studio.scene.stopScene();if studio.avatar then studio.avatar.Stop() end;sound:Stop();aux.prev={};aux.next={} end
        if id=="toConfigs" then changeTab(9);return end
        if id=="toAim" then changeTab(1);return end
        if id=="center" then left=nil;top=nil;fit();return end
        if id=="reset" or id=="load" then
            finishDrag();maximized=false
            if id=="reset" then left=nil;top=nil end
        end
        m.action(id)
        if id=="load" and f.silentLoad then m.note=0 end
        if id=="load" or id=="reset" then fit() end
        refresh();render()
    end
    local function change(r,value)
        if r.kind=="slider" then value=bound(math.floor((value-r.lo)/r.step+0.5)*r.step+r.lo,r.lo,r.hi) end
        remember()
        if r.id=="target" or r.id:match("Who$") or r.kind=="multi" then x.pin=nil end
        if r.id:match("^ink_") then f.individual=true end
        if r.id=="oldTheme" then f.use53=true end
        if r.id=="theme" or r.id=="hue" then f.use53=false end
        if r.id=="range" then for _,d in ipairs(Modes) do p[d[1].."R"]=value end end
        p[r.id]=value;m.wake()
        if r.id=="batch" then m.ammo=math.min(m.ammo,p.batch) end
        if r.id=="scale" then maximized=false end
        if r.id=="menuKey" or (r.id=="scale" and not sliding) then fit() end
        if r.id=="map" or r.id=="ban" or r.id=="life" or r.id=="shield" then
            m.say("Se aplicará al comenzar una nueva ronda.")
        end
        refresh();render()
    end
    local function slideAt(i)
        local tr=sliding.bar
        local a=bound((i.Position.X-tr.AbsolutePosition.X)/math.max(1,tr.AbsoluteSize.X),0,1)
        local r=sliding.row
        change(r,r.lo+(r.hi-r.lo)*a)
    end
    finishDrag=function()
        if sliding then
            local resize=sliding.row.id=="scale"
            sliding.page.ScrollingEnabled=true;sliding=nil
            if resize then fit() end
        end
        drag=nil
    end
    on(uis.InputChanged,function(i)
        if drag and matches(drag.input,i) then position(drag.ox+i.Position.X-drag.x,drag.oy+i.Position.Y-drag.y)
        elseif sliding and matches(sliding.input,i) then slideAt(i) end
    end)
    on(uis.InputEnded,function(i)
        if (drag and matches(drag.input,i)) or (sliding and matches(sliding.input,i)) then finishDrag() end
    end)
    on(uis.WindowFocusReleased,function()
        focused=false;x.keys={};x.held=false;m.goalX=nil;m.goalY=nil;finishDrag()
    end)
    on(uis.WindowFocused,function()
        focused=true
        if alive and expanded then fit();refresh();render() end
    end)
    on(uis.InputEnded,function(i)
        if validInput(i) then x.held=false end
        if i.KeyCode then m.key(i.KeyCode.Name,false) end
    end)
    on(uis.InputBegan,function(i,used)
        if used or uis:GetFocusedTextBox() then return end
        if i.KeyCode==Enum.KeyCode[menuKeys[p.menuKey]] then minimize()
        elseif i.KeyCode==Enum.KeyCode.Z then dispatch("reset")
        elseif i.KeyCode==Enum.KeyCode.Delete then shutdown()
        elseif expanded and i.KeyCode then m.key(i.KeyCode.Name,true);refresh();render() end
    end)
    local oneShot={tossSelf=true,tossBot=true,tossAll=true}
    local rowHeights={preview=154,multi=71,check=24,slider=39,option=31,tip=46,actions=31,meter=27,input=33,gauge=21}
    local function makeRow(parent,page,r,y)
        local k=r.kind
        local row=panel(parent,"Row_"..(r.id or k),12,y,294,rowHeights[k])
        row.Size=UDim2.new(1,-24,0,rowHeights[k])
        local a={def=r,frame=row}
        controls[#controls+1]=a
        if k=="check" then
            a.tick=panel(row,"Check",1,5,12,12,deep);corner(a.tick,2)
            a.outline=border(a.tick,edge)
            a.inner=panel(a.tick,"Light",2,2,8,8,accent);corner(a.inner,1)
            a.caption=label(row,"Title",r.label,22,0,266,23,bright,12,false)
            a.caption.Size=UDim2.new(1,-24,0,23)
            if oneShot[r.id] then
                a.tick.Visible=false
                label(row,"Impulse","›",0,0,14,21,bright,18,true,"Center")
            end
            local b=button(row,"Toggle_"..r.id,"",0,0,290,23,function()
                m.wake()
                if oneShot[r.id] then
                    m.set(r.id,true);m.set(r.id,false);m.paused=false;a.untilTime=m.time+0.3
                else
                    remember()
                    m.set(r.id,not f[r.id])
                    if r.id=="compact" then fit() end
                    if f[r.id] and (r.id=="again" or r.id=="hop" or r.id=="rematch") then
                        for _,other in ipairs({"again","hop","rematch"}) do
                            if r.id~=other then m.set(other,false) end
                        end
                    end
                end
                if oneShot[r.id] then m.say(r.help)
                elseif f[r.id] then
                    if r.id=="rage" and p.rageTarget==1 and not (f.knife and p.knifeList>0) then m.say("Elige Rage target y pulsa Probar ahora.")
                    elseif r.id=="fly" then m.say("Vuelo en el tablero. I y M suben y bajan. J y L desplazan.")
                    elseif r.id=="vote" or r.id=="ban" then m.say("Elige la regla y pulsa Nueva para aplicarla.")
                    else m.say("ON  ·  "..r.help:gsub("^Arena local  ·  ","")) end
                else m.say("OFF  ·  "..r.label) end
                refresh();render()
            end,nil,4)
            b.Size=UDim2.fromScale(1,1)
            on(b.MouseEnter,function() if not sliding then m.say(r.help) end end)
        elseif k=="slider" then
            a.caption=label(row,"Title",r.label,1,0,198,19,bright,12)
            a.caption.Size=UDim2.new(1,-78,0,19)
            a.value=label(row,"Value","",0,0,88,19,accent,11,true,"Right")
            a.value.Position=UDim2.new(1,-90,0,0)
            local sub=button(row,"Down_"..r.id,"−",0,17,21,21,function() change(r,p[r.id]-r.step) end,nil,3)
            sub.TextSize=15;sub.TextColor3=muted
            local add=button(row,"Up_"..r.id,"+",0,17,21,21,function() change(r,p[r.id]+r.step) end,nil,3)
            add.Position=UDim2.new(1,-21,0,17);add.TextSize=14;add.TextColor3=muted
            local bg=panel(row,"Track",24,25,244,5,track);bg.Size=UDim2.new(1,-48,0,5);corner(bg,2)
            a.fill=panel(bg,"Fill",0,0,1,5,accent);corner(a.fill,2)
            a.knob=panel(bg,"Thumb",0,-2,7,9,bright,3);corner(a.knob,2)
            local pad=panel(row,"Slider_"..r.id,24,16,244,23,nil,5)
            pad.Size=UDim2.new(1,-48,0,23);pad.Active=true
            on(pad.InputBegan,function(i)
                if validInput(i) and not drag and not sliding then
                    page.ScrollingEnabled=false;sliding={input=i,row=r,bar=pad,page=page}
                    slideAt(i)
                end
            end)
        elseif k=="gauge" then
            a.stat=label(row,"Stat_"..r.id,"",1,-3,106,21,muted,11,true)
            local gauge=panel(row,"Accuracy",107,6,150,4,track)
            gauge.Size=UDim2.new(1,-109,0,4);corner(gauge,2)
            a.level=panel(gauge,"LevelBar",0,0,0,4,accent);corner(a.level,2)
        elseif k=="preview" then
            studio.holder=label(row,"AvatarPreview","Vista previa privada del avatar",0,1,250,146,muted,11,false,"Center")
            studio.holder.Size=UDim2.new(1,0,1,-2);studio.holder.BackgroundTransparency=0
            studio.holder.BackgroundColor3=deep;corner(studio.holder,6)
        elseif k=="multi" then
            a.chips={}
            a.caption=label(row,"Title",r.label,1,0,188,19,bright,11,true)
            local clear=button(row,"Clear_"..r.id,"Limpiar",0,0,64,18,function() change(r,0) end)
            clear.Position=UDim2.new(1,-64,0,0);clear.TextColor3=muted;clear.TextSize=10
            for i,n in ipairs(Names) do
                local idx=i
                local b=button(row,"Multi_"..r.id.."_"..i,n,0,0,62,20,function()
                    local mask=p[r.id];change(r,mask+(hasBit(mask,idx) and -1 or 1)*2^(idx-1))
                end,track,3)
                b.Position=UDim2.new(((i-1)%4)/4,1,0,21+math.floor((i-1)/4)*23)
                b.Size=UDim2.new(.25,-3,0,20);b.TextSize=10
                a.chips[i]=b
            end
        elseif k=="input" then
            a.caption=label(row,"Title",r.label,1,2,100,27,bright)
            a.edit=box(row,"TextBox",r.id=="alias" and "AliasInput" or "Input_"..r.id,108,3,179,25,track,3)
            a.edit.Size=UDim2.new(1,-109,0,25);corner(a.edit,3)
            a.edit.TextXAlignment=Enum.TextXAlignment.Center
            a.edit.ClearTextOnFocus=false;a.edit.MultiLine=false
            on(a.edit.FocusLost,function()
                if not alive then return end
                if r.id ~= "share" then remember() end
if r.id == "share" then
    if #a.edit.Text > 32000 then
        p.share = ""
        m.say("Datos demasiado largos. Máximo 32000 bytes.")
        return
    end
    p.share = a.edit.Text
                elseif r.id=="song" or r.id=="emoteId" then p[r.id]=a.edit.Text:gsub("%D",""):sub(1,18)
                elseif r.id=="serverId" then
                    local value=a.edit.Text:gsub("%s",""):sub(1,64)
                    if value~=p.serverId then studio.pending=nil end
                    p.serverId=value
                else p[r.id]=shortAlias(a.edit.Text) end
                a.edit.Text=p[r.id]
                refresh();render()
            end)
        elseif k=="option" then
            a.caption=label(row,"Title",r.label,1,2,110,27,bright)
            a.option=button(row,"Choose_"..r.id,"",108,3,179,24,function() change(r,p[r.id]%#r.items+1) end,track)
            a.option.Size=UDim2.new(1,-109,0,24)
        elseif k=="tip" then
            a.caption=label(row,"Hint",r.text,1,0,283,45,muted,11)
            a.caption.Size=UDim2.new(1,-3,0,45);a.caption.TextWrapped=true
        elseif k=="meter" then
            a.stat=label(row,"Stat_"..r.id,"",1,0,284,28,muted,11,true)
            a.stat.Size=UDim2.new(1,-2,0,28)
        else
            local n=#r.items
            for i,item in ipairs(r.items) do
                local id=item[1]
                local b=button(row,"Do_"..id,item[2],0,2,80,25,function() dispatch(id) end,track,3)
                b.Position=UDim2.new((i-1)/n,2,0,2);b.Size=UDim2.new(1/n,-4,0,25)
            end
        end
    end
    -- Iconos dibujados en la interfaz para poder cambiar el color sin cargar imágenes.
    local function drawIcon(parent,index)
        local g=panel(parent,"Icon",12,8,18,18,nil,2)
        local strokes,parts={},{}
        local function rect(x,y,w,h,r)
            local o=panel(g,"Outline",x,y,w,h)
            corner(o,r or 1)
            strokes[#strokes+1]=border(o,muted,1.35)
        end
        local function bar(x,y,w,h,angle)
            local o=panel(g,"Line",x,y,w,h,muted)
            o.Rotation=angle or 0
            corner(o,1);parts[#parts+1]=o
        end
        if index==1 then
            rect(3,3,12,12,7);bar(8,0,2,5);bar(8,13,2,5);bar(0,8,5,2);bar(13,8,5,2);bar(8,8,2,2)
        elseif index==2 then
            bar(0,8,18,2,45);bar(0,8,18,2,-45);bar(1,12,6,2,45);bar(11,12,6,2,-45)
        elseif index==3 then
            rect(2,4,14,10,5);rect(6,6,6,6,3)
        elseif index==4 then
            bar(1,5,9,2,50);bar(1,11,9,2,-50);bar(8,5,9,2,50);bar(8,11,9,2,-50)
        elseif index==5 then
            rect(2,2,14,14,7);rect(6,2,6,14,6);bar(2,8,14,2)
        elseif index==6 then
            rect(2,2,14,14,7);bar(4,9,5,2,45);bar(6,8,9,2,-45)
        elseif index==7 then
            rect(3,1,12,12,6);rect(7,5,4,4,2);bar(7,14,4,2,90)
        elseif index==8 then
            rect(1,6,7,7,3);rect(10,6,7,7,3);bar(7,7,4,2)
        elseif index==9 then
            for n,x in ipairs({5,12,7}) do
                local y=n*5-1
                bar(1,y,16,1);bar(x-1,y-2,3,5)
            end
        elseif index==10 then
            rect(6,1,6,6,3);rect(3,10,12,6,3)
        else
            rect(2,2,14,14,7);bar(8,5,2,2);bar(8,9,2,4)
        end
        return {root=g,lines=strokes,fills=parts}
    end
    for i,group in ipairs(groups) do
        local id=i
        local t=button(tabStrip,"Tab_"..group.name,"",0,0,122,32,function() changeTab(id) end,track)
        local caption=label(t,"Caption",group.name:upper(),38,0,86,32,bright,11,true)
        local rule=panel(t,"Current",0,6,3,20,accent,2);corner(rule,2)
        tabItems[i]={b=t,rule=rule,caption=caption,icon=drawIcon(t,i)}
        local page=box(content,"ScrollingFrame","Page_"..group.name,9,36,642,292,nil,3)
        page.ScrollBarThickness=3;page.ScrollingDirection=Enum.ScrollingDirection.Y
        page.ScrollBarImageColor3=accent;page.CanvasSize=px(0,0);page.Visible=i==1
        page.ClipsDescendants=true
        local data={page=page,{},{}}
        scrollRows[i]=data
        for side=1,2 do
            for _,section in ipairs(group[side]) do
                local card=panel(page,"Card_"..section.title,2,3,305,20,inset)
                indexCard(card,section,i)
                local out=border(card,edge);corner(card,7)
                local head=label(card,"Section",section.title,13,1,265,30,accent,13,true)
                local bar=panel(card,"SectionRule",12,31,264,1,edge)
                bar.Size=UDim2.new(1,-24,0,1)
                heads[#heads+1]={text=head,card=card,stroke=out}
                local y=36
                for _,r in ipairs(section.rows) do makeRow(card,page,r,y);y=y+rowHeights[r.kind] end
                data[side][#data[side]+1]={o=card,h=y+6,view=section.view or 1}
            end
        end
    end

    local arena=panel(content,"Arena",10,337,640,235,inset,4);corner(arena,9);border(arena,edge)
    local match=label(arena,"Match","",10,0,267,25,accent,11,true)
    local stats=label(arena,"Stats","",265,0,364,25,bright,11,true,"Right")
    local board=panel(arena,"Board",10,25,620,146,deep,3)
    board.ClipsDescendants=true;corner(board,3)
    local plane=panel(board,"Scene",0,0,620,146,nil,2)
    plane.Size=UDim2.fromScale(1,1)
    local function place(o,x,y,w,h)
        o.Position=UDim2.fromScale(x/620,y/146)
        if w then o.Size=UDim2.fromScale(w/620,h/146) end
    end
    for i=1,15 do local v=panel(plane,"Column",0,0,1,146,rgb(13,33,32));place(v,i*39,0,1,146) end
    for i=1,4 do local h=panel(plane,"Row",0,0,620,1,rgb(13,33,32));place(h,0,i*30,620,1) end
    local wall=panel(plane,"Barrier",0,0,4,50,rgb(132,151,154),2);corner(wall,2)
    local function dot(key,size,c,z)
        local o=panel(plane,key,0,0,size,size,c,z)
        o.AnchorPoint=Vector2.new(0.5,0.5);corner(o,1600)
        return o
    end
    local hero=dot("Hero",15,accent,4);border(hero,bright)
    local mark=label(plane,"LocalPlayer","TÚ",0,0,56,14,accent,10,true,"Center",5)
    mark.AnchorPoint=Vector2.new(0.5,0.5)
    local bots,particles={},{}
    for i=1,8 do
        local b=dot("Bot"..i,17,alert,3)
        local circle=dot("Radius"..i,21,deep,2);circle.BackgroundTransparency=1
        local halo=border(circle,muted,1)
        local txt=label(plane,"BotName"..i,"",0,0,94,14,bright,10,true,"Center",5)
        txt.AnchorPoint=Vector2.new(0.5,0.5)
        local bar=panel(plane,"Health"..i,0,0,30,3,track,6)
        bar.AnchorPoint=Vector2.new(0.5,0.5)
        local fill=panel(bar,"Remaining",0,0,30,3,alert)
        bots[i]={dot=b,bar=bar,fill=fill,halo=halo,circle=circle,txt=txt}
    end
    for i=1,48 do particles[i]=dot("Pulse"..i,5,bright,5);particles[i].Visible=false end
    local ring=dot("Area",50,accent,5);ring.BackgroundTransparency=0.85;border(ring,accent)
    local cursor=dot("Pointer",5,bright,7)
    local sight=border(cursor,accent,1)
    local vline=panel(cursor,"Vertical",-1,0,2,18,accent,2)
    local hline=panel(cursor,"Horizontal",0,-1,18,2,accent,2)
    vline.AnchorPoint=Vector2.new(0.5,0.5);hline.AnchorPoint=Vector2.new(0.5,0.5)
    vline.Position=UDim2.fromScale(0.5,0.5);hline.Position=UDim2.fromScale(0.5,0.5)
    local overlay=label(board,"RoundCaption","",0,0,300,32,bright,13,true,"Center",8)
    overlay.BackgroundTransparency=0.12;overlay.BackgroundColor3=track;corner(overlay,4)
    overlay.AnchorPoint=Vector2.new(0.5,0.5);place(overlay,310,73)
    local field=panel(board,"FieldInput",0,0,620,146,nil,9)
    field.Size=UDim2.fromScale(1,1);field.Active=true
    local function relative(i)
        local x=(i.Position.X-field.AbsolutePosition.X)*620/math.max(1,field.AbsoluteSize.X)
        local y=(i.Position.Y-field.AbsolutePosition.Y)*146/math.max(1,field.AbsoluteSize.Y)
        local z=aux.mag or 1
        return bound((x-310)/z+(aux.cx or 310),0,620),bound((y-73)/z+(aux.cy or 73),0,146)
    end
    on(field.InputBegan,function(i)
        if validInput(i) then m.goalX=nil;m.goalY=nil;m.touch(relative(i));render() end
    end)
    on(field.InputChanged,function(i)
        if i.UserInputType==Enum.UserInputType.MouseMovement and not drag and not sliding and not f.auto then
            local x,y=relative(i)
            m.goalX=x+p.offsetX;m.goalY=y+p.offsetY;m.afk=0
        end
    end)
    on(field.MouseLeave,function() m.goalX=nil;m.goalY=nil end)
    local footer=panel(arena,"Commands",8,178,624,27)
    local foot={}
    for i,item in ipairs({{"pause","Jugar"},{"new","Nueva"},{"pulse","Pulso"},{"dash","Dash"},{"spin","Giro"},{"melee","Toque"},{"reload","Recargar"}}) do
        local id=item[1]
        local b=button(footer,"Main_"..id,item[2],0,0,72,25,function() dispatch(id) end,track,2)
        b.Position=UDim2.new((i-1)/7,2,0,0);b.Size=UDim2.new(1/7,-4,0,25)
        foot[i]=b
    end
    local help=label(arena,"Hint","",10,206,620,24,muted,11)
    help.TextWrapped=true

    local v={spots={},extra={},markers={},mines={},dots={},graphs={},grid={},trails={},sides={}}
    local okAvatar,avatar=pcall(originalPreview,{
        Player=client,RunService=rs,Gui=screen,Holder=studio.holder,UIS=uis,
        ReplicatedStorage=game:GetService("ReplicatedStorage"),
        Active=function() return alive end,Enabled=function() return alive and expanded end,
        MenuOpen=function() return expanded and selected==9 and studio.section==7 end,
        Notify=function(msg) m.say(msg) end
    })
    if okAvatar then studio.avatar=avatar else m.say("Visor 3D no disponible.") end
    releaseStudio=function()
        if studio.avatar then pcall(studio.avatar.Destroy) end
        pcall(studio.scene.stopScene)
    end
    for i,def in ipairs(Modes) do
        local ring=dot("FOV_"..def[1],1,deep,1)
        ring.BackgroundTransparency=1
        studio.circles[i]={o=ring,line=border(ring,accent,1)}
    end
    local function drawFov(frame,mag)
        for i,def in ipairs(Modes) do
            local k,c=def[1],studio.circles[i]
            c.o.Visible=f[k.."Circle"]==true
            if c.o.Visible then
                local rad=p[k.."R"]
                place(c.o,frame.aim.x,frame.aim.y)
                local diameter=2*rad*mag*board.Size.X.Offset/620
                c.o.Size=px(diameter,diameter)
                c.line.Color=Color3.fromHSV(p[k.."Hue"]/360,.72,1)
            end
        end
    end
    local function ink(name,fallback)
        if f.individual then return Color3.fromHSV(p["ink_"..name]/360,.68,math.max(0,p.glow/100)) end
        return fallback:Lerp(deep,1-p.glow/100)
    end
    local function overlayStyle(a,w,b,col)
        local alpha=p.alpha/100
        local function paint(o,key,base)
            o.BackgroundColor3=ink(key,col);o.BackgroundTransparency=base+(1-base)*alpha
        end
        a.frame.BackgroundColor3=ink("filled",col)
        a.frame.BackgroundTransparency=f.filled and (.63+.37*alpha) or 1
        a.stroke.Color=ink(f.highlight and "highlight" or "box",f.highlight and accent or col)
        a.stroke.Transparency=alpha
        w.halo.Transparency=alpha
        w.txt.TextColor3=ink((f.mod and b.mod and "mod") or (f.anomaly and b.rate>p.maxSpeed and "anomaly") or "names",col)
        if f.team and b.id==3 then w.txt.TextColor3=ink("team",w.txt.TextColor3)
        elseif f.occlusion and m.blocked(m.hero,b) then w.txt.TextColor3=ink("wall",w.txt.TextColor3) end
        w.txt.TextTransparency=alpha;paint(w.fill,"healthBar",0);w.bar.BackgroundTransparency=alpha
        paint(a.head,"headDot",0);paint(a.bones,"skeleton",0)
        for _,q in ipairs(a.bones:GetChildren()) do if q:IsA("Frame") then paint(q,"skeleton",0) end end
        a.arrow.TextColor3=ink("arrows",col);a.arrow.TextTransparency=alpha
        paint(a.line,"trace",0);paint(a.eye,"look",0);paint(a.mini,"radar",0)
        a.legend.TextColor3=ink("mapNames",bright);a.legend.TextTransparency=alpha
        local parts={}
        local function word(k,str)
            local color=ink(k,muted)
            parts[#parts+1]=string.format('<font color="rgb(%d,%d,%d)">%s</font>',math.floor(color.R*255),math.floor(color.G*255),math.floor(color.B*255),str)
        end
        if f.npc then word("npc",b.id==2 and "INV" or "NPC") end
        if f.hpText then word("hpText",b.hp.." HP") end
        if f.distance then word("distance",math.floor(distance(m.hero,b)).." px") end
        a.info.RichText=true;a.info.Text=table.concat(parts," ");a.info.TextTransparency=alpha
    end
    local function caption(parent,key,str,w,col,z)
        local a=label(parent,key,str,0,0,w,16,col,10,true,"Center",z or 7)
        a.AnchorPoint=Vector2.new(.5,.5);return a
    end
    local function linked(key)
        local obj=panel(plane,key,0,0,2,1,bright,2);obj.AnchorPoint=Vector2.new(.5,.5)
        return obj
    end
    local function link(obj,a,b,col)
        local u=(b.x-a.x)*(compact and 382 or 541)/620
        local w=(b.y-a.y)*(compact and 118 or 114)/146
        obj.Size=px(math.sqrt(u*u+w*w)*(aux.mag or 1),1)
        obj.Rotation=math.deg(math.atan2(w,u))
        place(obj,(a.x+b.x)/2,(a.y+b.y)/2)
        obj.BackgroundColor3=col
    end
    for _,a in ipairs(plane:GetChildren()) do if a.Name=="Row" or a.Name=="Column" then v.grid[#v.grid+1]=a end end
    for i=1,36 do v.dots[i]=dot("TexturePoint",2,edge,1);place(v.dots[i],(i-1)%12*52+22,math.floor((i-1)/12)*47+28) end
    v.map=panel(board,"Radar",5,5,129,45,inset,6);corner(v.map,4);border(v.map,edge)
    v.mapHero=panel(v.map,"RadarHero",0,0,5,5,accent);corner(v.mapHero,3)
    for i=1,8 do
        local a={}
        a.frame=panel(plane,"Bounds"..i,0,0,25,32,alert,3);a.frame.AnchorPoint=Vector2.new(.5,.5)
        a.stroke=border(a.frame,alert)
        a.head=dot("Head"..i,5,bright,7)
        a.shadow=dot("Shadow"..i,17,deep,1)
        a.arrow=caption(plane,"Arrow"..i,"▼",18,alert)
        a.info=caption(plane,"Info"..i,"",119,muted)
        a.line=linked("Trace"..i);a.eye=linked("Gaze"..i)
        a.bones=panel(plane,"Skeleton"..i,0,0,2,11,bright,6);a.bones.AnchorPoint=Vector2.new(.5,.5)
        panel(a.bones,"Arms",-5,3,12,2,bright)
        for j=-1,1,2 do panel(a.bones,"Leg",j*2,8,2,6,bright).Rotation=-j*35 end
        a.mini=panel(v.map,"Radar"..i,0,0,4,4,alert,2);corner(a.mini,2)
        a.legend=caption(v.map,"Label"..i,"",36,bright);a.legend.TextSize=7
        v.extra[i]=a
    end
    for i=1,48 do v.trails[i]=linked("Trail"..i) end
    for i=1,5 do v.markers[i]=caption(plane,"Marker"..i,"",90,aqua) end
    for i=1,2 do v.mines[i]=caption(plane,"Mine"..i,"◆",15,alert) end
    v.death=caption(plane,"Death","× FIN",42,alert)
    v.fov=dot("FieldRadius",0,deep,1);v.fov.BackgroundTransparency=1;v.fovStroke=border(v.fov,accent)
    v.arm=panel(hero,"Arm",-3,6,22,3,bright,2);corner(v.arm,2)
    v.neck=panel(hero,"Neck",6,-11,3,14,accent)
    v.adorn=caption(hero,"Charm","",18,bright);v.adorn.Position=px(20,0)
    v.coat=dot("Wrap",22,deep,4);v.coat.BackgroundTransparency=1;v.trim=border(v.coat,bright)
    v.badge=caption(plane,"Emote","",54,bright)
    v.flare=dot("Flash",8,alert,6)
    v.motion=linked("SprintTrail")
    v.reticle=caption(plane,"Reticle","◎",46,bright);v.reticle.TextSize=16
    v.cross=caption(plane,"Hitmarker","×",18,bright)
    v.target=dot("TrainerGoal",24,alert,8);border(v.target,bright,2)
    v.note=caption(board,"Alert","",192,alert,8);v.note.Position=UDim2.fromScale(.5,.12)
    v.tint=panel(board,"Effect",0,0,10,10,muted,4);v.tint.Size=UDim2.fromScale(1,1)
    v.scope=panel(board,"Scope",0,0,10,10,deep,3);v.scope.Size=UDim2.fromScale(1,1);v.scope.BackgroundTransparency=.77
    v.shade=border(v.scope,deep,4)
    for n=1,2 do
        local a={bars={}}
        a.box=panel(board,n==1 and "FPSGraph" or "PingGraph",0,0,98,37,inset,7);corner(a.box,3)
        a.box.Position=UDim2.new(1,-102,0,4+(n-1)*40)
        a.text=label(a.box,"Value",n==1 and "FPS" or "PING",4,0,92,15,bright,9,true)
        for i=1,23 do a.bars[i]=panel(a.box,"Bar",i*4,35,3,0,n==1 and aqua or alert) end
        v.graphs[n]=a
    end
    local function sample(fps)
        local ok,result=pcall(function() return client:GetNetworkPing() end)
        aux.ping=ok and type(result)=="number" and result>0 and math.floor(result*1000+.5) or nil
        local okMem,mem=pcall(function() return gcinfo()/1024 end)
        aux.memory=okMem and mem or nil
        aux.low=fps<p.fpsAlert
        if #aux.metrics>=23 then table.remove(aux.metrics,1) end
        aux.metrics[#aux.metrics+1]={fps,aux.ping}
        for n,g in ipairs(v.graphs) do
            g.text.Text=n==1 and (fps.." FPS") or (aux.ping and (aux.ping.." ms") or "Sin ping")
            for j,a in ipairs(aux.metrics) do
                local len=bound((a[n] or 0)/(n==1 and 5 or 10),0,19)
                g.bars[j].Position=px(j*4,35-len);g.bars[j].Size=px(3,len)
            end
        end
    end
    local function paint(frame)
        local h=frame.hero
        local center=f.spec and frame.bots[p.specTarget] or f.third and h or f.free and x.cam or frame.aim
        local mag=bound((f.free and p.freeZoom or p.zoom)/100*70/(f.free and p.freeFov or p.fovCam),.62,4)
        if f.third or f.spec or f.orbitCam then mag=math.max(mag,1.55) elseif f.free then mag=math.max(mag,1) end
        local cx,cy=center.x,center.y
        if f.orbitCam then cx=310+math.sin(m.time)*108;cy=73+math.cos(m.time)*23 end
        cx=cx+({0,-34,34})[p.shoulder]
        if x.shoot>0 and not f.camShake then cy=cy+math.sin(m.time*60)*4 end
        cx=mag<=1 and 310 or bound(cx,310/mag,620-310/mag)
        cy=mag<=1 and 73 or bound(cy,73/mag,146-73/mag)
        if m.hitCue>0 and not f.camShake then cx=cx+math.sin(m.time*45)*3 end
        aux.mag=mag;aux.cx=cx;aux.cy=cy
        plane.Size=UDim2.fromScale(mag,mag);plane.Position=UDim2.fromScale(.5-cx*mag/620,.5-cy*mag/146)
        local sky=({deep,rgb(17,19,49),rgb(54,34,19),rgb(15,50,59)})[p.sky]
        local sun=(.45+.55*math.sin(math.pi*p.hour/24))*p.light/100
        if f.full then sun=2.1 end
        local base=sky:Lerp(sun<1 and rgb(0,0,0) or bright,math.abs(sun-1)*.25)
        if f.colorFix then base=base:Lerp(rgb(38,63,76),.35) end
        if not f.fog then base=base:Lerp(muted,.035) end
        board.BackgroundColor3=base;plane.BackgroundColor3=base;plane.BackgroundTransparency=0
        wall.BackgroundTransparency=f.xray and p.glass/100 or 0
        for _,q in ipairs(v.grid) do q.Visible=not f.clean and not f.boost and (p.texture==1 or (p.texture==2 and q.Name=="Column")) end
        for _,q in ipairs(v.dots) do q.Visible=not f.clean and not f.boost and p.texture==4 end
        local lift=x.frame>0 and 0 or math.min(h.y-10,x.z)
        local cyHero=h.y-lift
        if x.pose>0 and p.emote==3 then cyHero=cyHero-12*math.abs(math.sin(x.pose*5)) end
        local hx=h.x+(x.pose>0 and p.emote==4 and math.sin(x.pose*9)*10 or 0)
        if x.shoot>0 and not (f.noMotion or f.noShot) then hx=hx-4 end
        hero.Visible=not f.invis;mark.Visible=not f.invis
        hero.Size=px(f.duck and 12 or 15,f.duck and 11 or 15)
        hero.Rotation=(f.spinSelf or (x.pose>0 and p.emote==2)) and m.time*p.spinRate%360 or 0
        local tint=({accent,rgb(249,194,81),aqua,rgb(174,157,251),rgb(255,154,203)})[p.skin]
        if m.hitCue<=0 then hero.BackgroundColor3=tint end
        place(hero,hx,cyHero);place(mark,hx,math.max(9,cyHero-(f.long and (p.neckLen+17) or 19)))
        v.arm.Visible=not f.arms;v.neck.Visible=f.long or false;v.neck.Size=px(3,p.neckLen);v.neck.Position=px(6,3-p.neckLen);v.neck.BackgroundColor3=tint
        v.arm.Rotation=(not f.noMotion and ((m.reload>0 and not f.noReload) or (m.equip>0 and not f.noEquip))) and m.time*400%360 or 0
        v.arm.BackgroundColor3=p.wrap==4 and alert or bright
        v.adorn.TextSize=p.charmSize;v.adorn.Size=px(p.charmSize+6,p.charmSize+6);v.adorn.Position=px(p.charmX,p.charmY)
        v.adorn.Text=({"","★","Ω","♥"})[p.charm]
        v.coat.Visible=(p.wrap>1 or f.colorWrap) and not f.invis or false;v.trim.Thickness=p.wrap==3 and 3 or 1
        local hex=p.hex:match("^#?(%x%x%x%x%x%x)$")
        v.trim.Color=f.colorWrap and hex and rgb(tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16)) or p.wrap==4 and alert or tint;place(v.coat,hx,cyHero)
        v.badge.Visible=x.pose>0 and not f.invis;v.badge.Text=({"¡Hola!","↻","↑","♪"})[p.emote];place(v.badge,hx+22,cyHero-15)
        v.flare.Visible=x.shoot>0 and not f.noFlash and not f.invis;place(v.flare,hx+14,cyHero)
        v.motion.Visible=(x.trail>0 or f.sprint and (x.keys.L or x.keys.J)) and not f.noSprint and not f.invis or false
        if v.motion.Visible then link(v.motion,{x=h.x-25,y=h.y},h,accent) end
        v.map.Visible=f.radar==true
        v.mapHero.Position=UDim2.fromScale(h.x/650,h.y/156);v.mapHero.BackgroundColor3=tint
        local marked=false
        for i,a in ipairs(v.extra) do
            local b=frame.bots[i]
            local valid=b and b.hp>0 or false
            local hud=valid and p.espMaster==1 and (p.showMate==1 or i~=3) and distance(h,b)<=p.maxDist
            local w=bots[i]
            a.frame.Visible=hud and (f.box or f.filled or f.highlight) or false
            a.line.Visible=hud and f.trace or false;a.eye.Visible=hud and f.look or false
            a.bones.Visible=hud and f.skeleton or false;a.head.Visible=hud and f.headDot or false
            a.info.Visible=hud and (f.distance or f.hpText or f.npc) or false
            a.arrow.Visible=hud and f.arrows or false;a.shadow.Visible=valid and not f.shadows and not f.boost
            a.mini.Visible=valid;a.legend.Visible=valid and f.mapNames or false
            if valid then
                local col=w.dot.BackgroundColor3
                if f.palette then col=Color3.fromHSV((i==3 and p.teamHue or m.blocked(h,b) and p.hiddenHue or p.visibleHue)/360,.6,1) end
                w.dot.BackgroundColor3=col;w.txt.TextColor3=col;w.txt.TextSize=p.espSize
                w.txt.Visible=hud and p.names==1;w.bar.Visible=hud and p.healthBar==1
                w.circle.Visible=hud or f.boxes or false
                if f.boxes then w.halo.Color=accent;w.halo.Thickness=2 end
                a.frame.BackgroundColor3=col;a.frame.BackgroundTransparency=f.filled and .63 or 1
                a.stroke.Color=f.highlight and accent or col;a.stroke.Thickness=f.highlight and 2 or 1
                place(a.frame,b.x,b.y);place(a.head,b.x,b.y-7);place(a.bones,b.x,b.y)
                place(a.shadow,b.x+3,b.y+5);place(a.arrow,b.x-17,b.y)
                a.arrow.TextColor3=col
                a.info.Text=(f.npc and (i==2 and "INV " or "NPC ") or "")..(f.hpText and (b.hp.." HP ") or "")..(f.distance and (math.floor(distance(h,b)).." px") or "")
                place(a.info,b.x,b.y>107 and b.y-32 or b.y+29)
                if a.line.Visible then link(a.line,h,b,col) end
                if a.eye.Visible then link(a.eye,b,{x=b.x+b.facing*23,y=b.y},col) end
                a.mini.Position=UDim2.fromScale(b.x/650,b.y/160);a.mini.BackgroundColor3=col
                a.legend.Text=b.name;a.legend.Position=UDim2.fromScale(b.x/650,b.y/160+.16)
                overlayStyle(a,w,b,col)
                if b.mark>0 then marked=true;place(v.cross,b.x,b.y) end
            end
        end
        v.cross.Visible=marked and not f.noMark
        for i,t in ipairs(v.trails) do
            local a=m.pulses[i]
            t.Visible=a~=nil and x.frame==0 and f.tracers and not f.noTrail and not f.boost or false
            if a then
                if x.frame>0 then particles[i].Visible=false end
                local size=f.bullet and 9 or 5
                particles[i].Size=px(size,size);particles[i].BackgroundColor3=f.bullet and ink("bullet",aqua) or bright;particles[i].BackgroundTransparency=f.bullet and p.alpha/100 or 0
                if t.Visible then link(t,a,a.goal,ink("tracers",aqua));t.BackgroundTransparency=p.alpha/100 end
            end
        end
        for i,t in ipairs(v.markers) do
            local point=x.way[i];t.Visible=f.points and point~=nil or false
            if point then t.Text="◆ "..point.name;place(t,point.x,point.y) end
        end
        for i,t in ipairs(v.mines) do
            local a=x.traps[i];t.Visible=f.mines and a~=nil or false
            if a then place(t,a.x,a.y);t.TextColor3=ink("mines",alert);t.TextTransparency=p.alpha/100 end
        end
        v.death.Visible=f.deathMark and x.death~=nil or false
        if x.death then place(v.death,x.death.x,x.death.y) end
        drawFov(frame,mag)
        v.note.TextColor3=ink("watch",alert);v.note.TextTransparency=p.alpha/100
        v.fov.Visible=f.fov or false;v.fovStroke.Color=accent;place(v.fov,frame.aim.x,frame.aim.y)
        local radius=2*p.range*board.Size.X.Offset/620*mag
        v.fov.Size=px(radius,radius)
        local color=Color3.fromHSV(f.rgbAim and (aux.uptime*.2)%1 or p.crossHue/360,.62,1)
        cursor.Visible=p.cross==1 and m.phase=="play" and x.train==0
        place(cursor,frame.aim.x,frame.aim.y)
        vline.BackgroundColor3=color;hline.BackgroundColor3=color;sight.Color=color
        v.reticle.Visible=m.zoom and not f.noRet;place(v.reticle,frame.aim.x,frame.aim.y)
        v.scope.Visible=m.zoom and not f.noScope
        v.shade.Thickness=f.noVig and 0 or 4
        v.tint.Visible=false
        if x.dazzle>0 and not f.dazzle then v.tint.BackgroundColor3=bright;v.tint.BackgroundTransparency=.73;v.tint.Visible=true
        elseif x.smog>0 and not f.smoke then v.tint.BackgroundColor3=muted;v.tint.BackgroundTransparency=.58;v.tint.Visible=true
        elseif x.burn>0 and not f.noBurn then v.tint.BackgroundColor3=alert;v.tint.BackgroundTransparency=.81;v.tint.Visible=true end
        v.graphs[1].box.Visible=p.hud~=3 and f.fpsPlot or false;v.graphs[2].box.Visible=p.hud~=3 and f.pingPlot or false
        for n,g in ipairs(v.graphs) do
            g.box.Position=UDim2.new(p.hud==2 and 0 or 1,p.hud==2 and 4 or -102,0,4+(n-1)*40)
        end
        if p.effectsUI==2 and not m.paused and m.phase=="play" and m.note>0 then help.Text="" end
        v.note.Text=(f.watch and x.watching) and "ECO · ESPECTADOR" or aux.low and "FPS BAJOS" or ""
        v.target.Visible=x.train>0
        if x.train>0 then place(v.target,x.dot.x,x.dot.y);help.Text="Toca la diana naranja · "..math.ceil(x.train).." s · "..x.score.." aciertos" end
        if x.frame>0 then
            overlay.Visible=false;match.Text="REPLAY   /   "..x.frame.." de "..#x.replay
            stats.Text="Vida "..h.health.."    ·    Escudo "..h.shield
            help.Text="Toca el tablero para regresar a la ronda."
        end
    end
    local function layout()
        local side=compact and 94 or 142
        local main=compact and 445 or 454
        local function set(o,x,y,w,h) o.Position=px(x,y);o.Size=px(w,h) end
        local function responsive(o,x,y,w,h,u,v,a,b)
            if compact then set(o,u,v,a,b) else set(o,x,y,w,h) end
        end
        set(upper,0,0,width,headH)
        set(content,0,headH,width,height-headH)
        set(ui.headerRule,1,headH-1,width-2,1)
        set(ui.bottomRule,1,main,width-2,1)
        responsive(logo,14,0,34,60,8,2,27,36)
        logo.TextSize=compact and 23 or 29
        responsive(ui.title,54,0,106,60,38,2,93,36)
        ui.title.TextSize=compact and 13 or 15
        responsive(ui.alias,176,9,119,24,138,1,102,22)
        ui.alias.TextSize=compact and 11 or 13
        responsive(ui.badge,176,30,119,19,138,20,102,16)
        ui.badge.TextSize=compact and 9 or 10
        responsive(ui.name,315,4,166,24,7,37,115,13)
        responsive(ui.radar,346,30,104,23,10,50,109,18)
        ui.name.TextSize=compact and 9 or 11
        ui.omegaL.Visible=not compact;ui.omegaR.Visible=not compact
        responsive(badge,493,0,68,60,244,2,57,36)
        badge.TextSize=compact and 11 or 13
        for _,s in ipairs(ui.cuts) do s.Visible=not compact end
        responsive(grip,0,0,561,60,0,0,309,38)
        local y0=compact and 7 or 16
        set(minus,width-100,y0,27,27)
        set(ui.max,width-68,y0,27,27)
        set(close,width-36,y0,27,27)
        local x=compact and 131 or 571
        for i,k in ipairs(ui.keys) do
            local wide=i==3 or (i==2 and p.menuKey==3)
            local w=wide and 38 or 23
            set(k.button,x,compact and 37 or 15,w+48,30)
            set(k.code,0,4,w,22);set(k.label,w+6,0,42,30)
            x=x+w+48+(compact and 9 or 0)
        end
        set(tabStrip,0,0,side,main)
        set(divider,side,0,1,main)
        for i,v in ipairs(tabItems) do
            set(v.b,compact and 5 or 9,10+(i-1)*37,side-(compact and 10 or 18),32)
            v.icon.root.Visible=not compact
            v.caption.TextSize=compact and 10 or 11
            responsive(v.caption,38,0,86,32,8,0,75,32)
        end
        responsive(ui.live,18,428,6,6,10,428,5,5)
        responsive(ui.fps,30,418,57,26,19,418,63,26)
        count.Visible=not compact
        count.Position=px(79,418)
        local margin=compact and 5 or 9
        local area=width-side-2*margin
        set(toolsBar,side+margin+3,margin,area-10,32)
        set(channels,side+margin+2,margin+34,area-7,29)
        for i,b in ipairs(studio.nav) do
            b.Text=compact and ({"Base","Target","Aim","FOV","ESP","Más","3D"})[i] or pages54[i]
            b.TextSize=compact and 9 or 11
        end
        for pi,list in ipairs(scrollRows) do
            local gap=pi==9 and 65 or 34
            set(list.page,side+margin,margin+gap,area,main-margin*2-gap)
            local w=compact and area-10 or math.floor((area-20)/2)
            local y,greatest=3,0
            for col=1,2 do
                if not compact then y=3 end
                for _,c in ipairs(list[col]) do
                    c.o.Visible=pi~=9 or c.view==studio.section
                    if c.o.Visible then
                    set(c.o,3+(compact and 0 or col-1)*(w+10),y,w,c.h)
                    y=y+c.h+10
                    end
                end
                greatest=math.max(greatest,y)
            end
            list.page.CanvasSize=px(0,math.max(0,greatest-7))
            local bottom=math.max(0,greatest-7-list.page.Size.Y.Offset)
            list.page.CanvasPosition=Vector2.new(0,bound(list.page.CanvasPosition.Y,0,bottom))
        end
        local ah=height-headH-main-20
        set(arena,10,main+10,width-20,ah)
        if compact then
            set(board,9,42,width-38,118);m.x.fovAspect=620*118/(146*(width-38))
            set(match,10,2,width-40,20)
            set(stats,10,20,width-40,20)
            set(footer,6,165,width-32,26)
            set(help,10,192,width-40,ah-194)
        else
            set(board,9,9,541,ah-18);m.x.fovAspect=620*(ah-18)/(146*541)
            set(match,564,5,326,21)
            set(stats,564,24,326,19)
            set(footer,562,46,330,54)
            set(help,564,99,326,31)
        end
        for i,b in ipairs(foot) do
            local n=compact and 7 or (i<=4 and 4 or 3)
            local j=(compact or i<=4) and i-1 or i-5
            b.Position=UDim2.new(j/n,2,0,(not compact and i>4) and 28 or 0)
            b.Size=UDim2.new(1/n,-4,0,24)
            b.TextSize=compact and 10 or 11
        end
        stats.TextXAlignment=Enum.TextXAlignment.Left
        stats.TextSize=11
    end
    fit=function()
        local v=screen.AbsoluteSize
        local sx,sy=math.max(v.X,1),math.max(v.Y,1)
        compact=sx<730 and sx<sy
        width,height,headH=compact and 420 or 920,compact and 760 or 666,compact and 70 or 60
        root.Size=px(width,expanded and height or headH)
        layout()
        minus.Text=expanded and "−" or "+"
        local lim=math.max(0.01,math.min((sx-12)/width,(sy-12)/height))
        local value=maximized and lim or math.min(p.scale/100*(f.compact and .83 or 1),lim)
        scale.Scale=value
        position(left or (sx-width*value)*0.5,top or (sy-height*value)*0.5)
    end
    local function refreshTab()
        channels.Visible=selected==9
        for i,t in ipairs(tabItems) do
            local active=i==selected
            local col=active and accent or muted
            t.b.BackgroundColor3=accent:Lerp(deep,0.86)
            t.b.BackgroundTransparency=active and 0 or 1
            t.caption.TextColor3=col
            for _,s in ipairs(t.icon.lines) do s.Color=col end
            for _,s in ipairs(t.icon.fills) do s.BackgroundColor3=col end
            t.rule.BackgroundColor3=accent;t.rule.Visible=active
            scrollRows[i].page.Visible=active
            scrollRows[i].page.ScrollBarImageColor3=accent
        end
    end
    local function repaintCheck(a)
        local value=f[a.def.id] or (a.untilTime and a.untilTime>m.time) or false
        a.inner.Visible=value;a.inner.BackgroundColor3=accent
        a.outline.Color=value and accent or edge
        a.caption.TextColor3=value and accent or bright
    end
    refresh=function()
        accent=Color3.fromHSV((({p.hue,147,202,338,44})[p.theme])/360,0.56,0.99)
        syncStudio()
        root.BackgroundTransparency=1-p.opacity/100
        arena.BackgroundTransparency=(100-p.opacity)/100
        line.Color=accent:Lerp(deep,0.44)
        logo.TextColor3=accent;badge.TextColor3=accent
        local order={}
        for i,g in ipairs(groups) do order[i]={id=i,name=g.name} end
        if p.tabs==2 then table.sort(order,function(a,b) return a.name<b.name end) end
        for i,g in ipairs(order) do
            local topIndex=p.tabs==3 and #order-i or i-1
            local t=tabItems[g.id].b
            t.Position=px(compact and 5 or 9,10+topIndex*37)
        end
        local english=p.language==2
        ui.keys[2].label.Text=english and "Menu" or "Menú"
        ui.keys[3].label.Text=english and "Close" or "Cerrar"
        query.PlaceholderText=english and "Find a control…" or "Buscar función…"
        more.Text=english and "Find  ›" or "Buscar  ›"
        ui.fps.Visible=p.hud~=3
        ui.live.Visible=p.hud~=3
        count.Visible=not compact and p.hud~=3
        ui.alias.Text=f.stream and "Invitado" or p.alias
        sound.Volume=p.volume/100
        ui.badge.Text=badges[p.emblem].."   ·   NIV. "..p.level
        ui.omegaL.TextColor3=accent;ui.omegaR.TextColor3=accent
        ui.live.BackgroundColor3=accent
        ui.windowLine.Color=maximized and accent or bright
        ui.keys[2].code.Text=({"K","Ins","Shift R","F6"})[p.menuKey]
        for _,k in ipairs(ui.keys) do
            k.code.TextColor3=accent
            k.code.BackgroundColor3=accent:Lerp(deep,0.86)
        end
        ui.radar.Text=f.radar and "Ocultar radar" or "Ver radar"
        ui.radar.TextColor3=accent
        mark.TextColor3=accent;match.TextColor3=accent
        vline.BackgroundColor3=accent;hline.BackgroundColor3=accent
        hero.BackgroundColor3=accent;sight.Color=accent
        for _,h in ipairs(heads) do
            h.card.BackgroundTransparency=1-p.opacity/100
            h.text.TextColor3=accent;h.text.TextSize=p.font+1
            h.stroke.Color=accent:Lerp(inset,0.83)
        end
        local n=0
        for _,a in ipairs(controls) do
            local r=a.def
            if a.caption then a.caption.Font=({Enum.Font.Gotham,Enum.Font.Ubuntu,Enum.Font.Code})[p.fontFace] end
            if a.caption and r.kind~="tip" then
                a.caption.TextSize=(#r.label>27 or r.kind=="option") and math.min(p.font,13) or p.font
            end
            if r.kind=="check" then
                repaintCheck(a)
                if f[r.id] and not r.linked then n=n+1 end
            elseif r.kind=="slider" then
                local value=p[r.id]
                local alpha=(value-r.lo)/(r.hi-r.lo)
                a.value.Text=tostring(value)..r.suffix
                a.value.TextColor3=accent
                local colored=r.id:match("Hue$") or r.id:match("^ink_") or r.id=="hue"
                a.fill.BackgroundColor3=colored and Color3.fromHSV(value/360,.68,1) or accent
                if colored then a.value.TextColor3=a.fill.BackgroundColor3 end
                a.fill.Size=UDim2.new(alpha,0,0,5)
                a.knob.Position=UDim2.new(alpha,-3,0,-2)
            elseif r.kind=="multi" then
                for i,b in ipairs(a.chips) do
                    local marked=hasBit(p[r.id],i)
                    b.BackgroundColor3=marked and accent or track;b.TextColor3=marked and deep or bright
                end
            elseif r.kind=="input" then
                if not a.edit:IsFocused() then a.edit.Text=p[r.id] end
                a.edit.Visible=not (f.stream and (r.id=="alias" or r.id=="share" or r.id=="serverId"))
            elseif r.kind=="option" then
                a.option.Text="‹   "..r.items[p[r.id]].."   ›"
            end
        end
        count.Text=n.." ON"
        refreshTab()
    end
    changeTab=function(i)
        finishDrag()
        if selected==i then scrollRows[i].page.CanvasPosition=Vector2.new(0,0) end
        selected=i;refreshTab()
        if i~=9 and studio.avatar then studio.avatar.Stop() end
        local notes={
            "Pulsa una ficha en el tablero inferior para lanzar un pulso.",
            "Elige un objetivo en Rage y pulsa Probar ahora.",
            "Ajusta los indicadores de las fichas y la barrera.",
            "Prueba el movimiento de la ficha verde en la arena.",
            "Nueva aplica los cambios de mapa y las reglas.",
            "Pulsa Empezar para practicar sin ayudas de puntería.",
            "Los impulsos se aplican al tocar cada botón.",
            "Tu perfil visual solo se muestra dentro de este menú.",
            "Guarda tus ajustes en uno de los tres perfiles de sesión.",
            "Prueba el escudo y la vida de la ficha verde.",
            "Omega Hub   ·   Arena local de práctica"
        }
        m.say(notes[i]);render()
    end
    local phases={won="VICTORIA",lost="FIN DE RONDA",offline="SIMULANDO UN CORTE",lobby="SALA DE ESPERA",idle="PAUSA POR INACTIVIDAD"}
    local function counter(n) return math.floor(n+0.5) end
    local function updateStat(key)
        local h=m.hero
        if key=="join" then return studio.join end
        if key=="emoteStatus" then return studio.avatar and studio.avatar.GetState().message or "Visor no disponible." end
        if key=="trainer" then return string.format("%d s    ·    %d aciertos de %d",math.ceil(x.train),x.score,x.tries or 0) end
        if key=="wp" then
            local a=x.way[p.slot]
            return a and (a.name.."   ·   "..counter(a.x)..", "..counter(a.y)) or "Punto vacío"
        end
        if key=="ignore" then
            local list={}
            for i,b in ipairs( m.bots ) do if x.ignore[i] then list[#list+1]=b.name end end
            return #list>0 and ("Ignorados   "..table.concat(list,", ")) or "Sin fichas ignoradas"
        end
        if key=="cardRank" then return ({"Bronce","Plata","Oro","Diamante","Maestro"})[p.rank].."   ·   "..p.elo.." ELO   ·   "..p.streak.." racha   ·   "..({"PC","Mobile","Console","VR"})[p.device] end
        if key=="cardItems" then return "Glory "..p.glory.."   ·   Keys "..p.keysFake.."   ·   Tickets "..p.ticket end
        if key=="cardBadges" then
            local a={}
            for _,k in ipairs({"premium","verified","influencer","admin"}) do if f[k] then a[#a+1]=k:upper() end end
            return #a>0 and table.concat(a," · ") or "Sin insignias"
        end
        if key=="history" then return string.format("Grabado   %.1f s   ·   %d fichas",#x.replay*.1,#m.bots) end
        if key=="audio" then return sound.Playing and (sound.IsLoaded and "Reproduciendo" or "Pendiente de carga o permiso") or "Audio parado" end
        if key=="damage" then return "Daño   "..x.damage.."      ·      Fichas eliminadas   "..m.points end
        if key=="testTool" then return m.tools[m.tool].."    ·    Potencia "..p.base.."    ·    "..m.ammo.."/"..p.batch.."    ·    "..p.gap.." ms" end
        if key=="perf" then return ui.fps.Text.."    ·    "..(aux.ping and (aux.ping.." ms") or "Ping sin datos") end
        if key=="memory" then return aux.memory and string.format("Memoria Lua    %.1f MB",aux.memory) or "Memoria no disponible" end
        if key=="runtime" then return string.format("Runtime   %02d:%02d:%02d",math.floor(aux.uptime/3600),math.floor(aux.uptime/60)%60,math.floor(aux.uptime)%60) end
        if key=="log" then return x.log[x.logIndex or 1] or "Sin eventos" end
        if key=="identity" then return (f.stream and "Invitado" or p.alias).."    ·    "..badges[p.emblem].."    ·    NIV. "..p.level end
        if key=="ratio" or key=="accuracy" then return m.shots>0 and ("Precisión    "..counter(100*m.hits/m.shots).." %") or "Precisión    —" end
        if key=="session" then return "Rondas iniciadas    "..m.turn.."      ·      Victorias    "..m.wins end
        if key=="keys" then return "Z  Reiniciar     "..menuKeys[p.menuKey].."  Menú     Supr  Cerrar" end
        if key=="position" then return string.format("X %d     Y %d     ·     %s",counter(h.x),counter(h.y),m.hidden and "Oculto" or "Visible") end
        if key=="prize" then return "Fichas   "..m.wallet.."     ·     Pendientes   "..m.owed end
        if key=="health" then return "Vida   "..h.health.."     ·     Escudo   "..h.shield end
        if key=="precision" then return "Aciertos   "..m.hits.." / "..m.shots.."      ·      Rondas ganadas   "..m.wins end
        if key=="rates" then return "Nova 15    Eco 22    Lux 28    Axi 185" end
        return ""
    end
    render=function()
        if not alive or not expanded then return end
        local frame=x.replay[x.frame] or m
        local h=frame.hero
        wall.BackgroundColor3=f.wall and edge or muted
        place(wall,frame.wall-2,frame.top,4,frame.bottom-frame.top)
        place(hero,h.x,h.y)
        hero.BackgroundTransparency=m.hidden and 0.81 or 0
        hero.BackgroundColor3=m.hitCue>0 and alert or accent
        mark.Text=m.hidden and "OCULTO" or "TÚ";place(mark,h.x,math.max(10,h.y-19))
        local chosen=m.pick(true)
        for i=#frame.bots+1,8 do
            local t=bots[i];t.dot.Visible=false;t.bar.Visible=false;t.txt.Visible=false;t.circle.Visible=false
        end
        for i,b in ipairs(frame.bots) do
            local draw=bots[i]
            local isLive=b.hp>0
            draw.dot.Visible=isLive;draw.bar.Visible=isLive;draw.circle.Visible=isLive;draw.txt.Visible=isLive
            if isLive then
                local color=b.guard and aqua or b.bounce and rgb(200,158,250) or alert
                draw.txt.Text=m.tag(b);draw.txt.TextColor3=color
                draw.dot.BackgroundColor3=b.mark>0 and bright or color
                draw.halo.Color=b==chosen and accent or edge
                draw.halo.Thickness=b==chosen and 2 or 1
                local size=(f.expand and p.radius or 12)*2
                draw.circle.Size=px(size,size);draw.fill.Size=UDim2.new(b.hp/100,0,1,0)
                draw.fill.BackgroundColor3=color
                place(draw.dot,b.x,b.y);place(draw.circle,b.x,b.y)
                place(draw.txt,b.x,math.max(10,b.y-21));place(draw.bar,b.x,math.min(143,b.y+20))
            end
        end
        for i,o in ipairs(particles) do
            local a=m.pulses[i]
            if a then
                local t=math.min(1,a.elapsed/a.life)
                place(o,a.x+(a.goal.x-a.x)*t,a.y+(a.goal.y-a.y)*t)
                o.Visible=true
            elseif o.Visible then o.Visible=false end
        end
        ring.Visible=m.zoneHit>0 or m.special~=nil
        if ring.Visible then
            local pos=m.special or {x=m.zoneX,y=m.zoneY}
            place(ring,pos.x,pos.y,p.burst*2,p.burst*2)
            ring.BackgroundColor3=m.special and alert or accent
        end
        cursor.Visible=m.phase=="play"
        place(cursor,m.aim.x,m.aim.y)
        local size=(m.zoom and p.zone*1.6 or p.zone)
        cursor.Size=p.style==3 and px(size,size) or px(5,5)
        cursor.BackgroundTransparency=p.style==3 and 1 or 0
        vline.Visible=p.style==1;hline.Visible=p.style==1
        vline.Size=px(2,size);hline.Size=px(size,2)
        overlay.Visible=m.phase~="play"
        overlay.Text=phases[m.phase] or ""
        local unfinished=m.phase=="play"
        foot[1].Text=not unfinished and (m.phase=="idle" and "Seguir" or m.phase=="offline" and "Volver" or "Jugar") or m.paused and "Jugar" or "Pausa"
        ui.name.Text=x.frame>0 and "REPLAY LOCAL" or not unfinished and "ARENA LOCAL" or m.paused and "EN PAUSA" or "ARENA LOCAL"
        ui.name.TextColor3=m.paused and alert or accent
        foot[1].BackgroundColor3=accent;foot[1].TextColor3=deep
        foot[7].Text=compact and "Carga" or "Recargar"
        match.Text=string.format("%s   ·   %s   ·   RONDA %02d   ·   %ds",
            m.paused and "PAUSA" or m.phase=="play" and "EN JUEGO" or ("SALA "..m.room),
            m.maps[m.activeMap]:upper(),m.turn,math.floor(m.phaseTime))
        stats.Text=string.format("HP %d    Escudo %d    %s %d/%d    Fichas %d",h.health,h.shield,m.tools[m.tool],m.ammo,p.batch,m.wallet)
        if m.phase=="play" then
            local times={m.cool.shotcd,m.cool.dashcd,m.cool.spincd,m.cool.attackcd}
            local titles={"Pulso","Dash","Giro","Toque"}
            local skips={"shotcd","dashcd","spincd","attackcd"}
            for i=1,4 do
                local t=times[i] or 0
                foot[i+2].Text=(t>0 and not f.allcd and not f[skips[i]]) and string.format("%.1f s",t) or titles[i]
            end
        end
        local status=m.paused and "En pausa. Pulsa Jugar o toca el tablero para empezar." or "Toca la cuadrícula para lanzar un pulso. Perfiles en Configs."
        if m.stun>0 then status="Bots en pausa por destello" end
        if m.reload>0 then status="Recargando…" end
        if m.note>0 then status=m.msg end
        if m.phase=="idle" then status="Pulsa Seguir para reanudar la arena."
        elseif m.phase=="won" or m.phase=="lost" then status="Fin de ronda. Pulsa Nueva para volver a jugar."
        elseif m.paused and x.frame==0 then status="En pausa. Pulsa Jugar para mover las fichas." end
        help.Text=status
        if p.language==2 then
            local eng={Jugar="Play",Nueva="New",Pulso="Pulse",Giro="Spin",Toque="Tap",Recargar="Reload",Carga="Reload",Pausa="Pause",Seguir="Resume"}
            for _,b in ipairs(foot) do b.Text=eng[b.Text] or b.Text end
        end
        paint(frame)
        for _,a in ipairs(controls) do
            if a.stat then a.stat.Text=updateStat(a.def.id) end
            if a.level then
                a.level.BackgroundColor3=accent
                a.level.Size=UDim2.new(m.shots>0 and bound(m.hits/m.shots,0,1) or 0,0,1,0)
            end
            if a.untilTime and a.untilTime<=m.time then a.untilTime=nil;repaintCheck(a) end
        end
    end
    on(screen:GetPropertyChangedSignal("AbsoluteSize"),function()
        if alive then finishDrag();fit();refresh();render() end
    end)
    local elapsed=0
    on(rs.Heartbeat,function(dt)
        if screen.Parent==nil then retire();return end
        aux.uptime=aux.uptime+dt
        if studio.pending and aux.uptime>studio.untilTime then studio.pending=nil;studio.join="Confirmación caducada." end
        studio.scene.animate(dt)
        if f.free and expanded and not uis:GetFocusedTextBox() then
            local dx=(x.keys.Right and 1 or 0)-(x.keys.Left and 1 or 0)
            local dy=(x.keys.Down and 1 or 0)-(x.keys.Up and 1 or 0)
            x.cam.x=bound(x.cam.x+dx*p.freeSpeed*dt,0,620)
            x.cam.y=bound(x.cam.y+dy*p.freeSpeed*dt,0,146)
        end
        if not alive or not expanded or not focused then return end
        ui.delta=ui.delta+dt;ui.frames=ui.frames+1
        if ui.delta>=0.5 then
            ui.fps.Text=counter(ui.frames/ui.delta).." FPS"
            sample(counter(ui.frames/ui.delta))
            ui.frames=0;ui.delta=0
        end
        elapsed=elapsed+dt
        if elapsed<1/(f.boost and math.min(25,p.fps) or p.fps) then return end
        local step=math.min(0.12,elapsed);elapsed=0
        if m.goalX and not f.auto and not m.paused then
            local blend=1-math.exp(-step*(110-p.follow)*0.34)
            m.aim.x=m.aim.x+(m.goalX-m.aim.x)*blend
            m.aim.y=m.aim.y+(m.goalY-m.aim.y)*blend
        end
        if m.paused or x.train>0 then m.note=math.max(0,m.note-step) end
        m.update(step)
        if x.revision~=aux.refresh then aux.refresh=x.revision;refresh() end
        render()
    end)
    fit();refresh();render()
end
local ok,why=pcall(launchMenu)
if not ok then
    warn("[Omega 5.4.1] "..tostring(why))
    local player=game:GetService("Players").LocalPlayer
    if not player then error("Omega necesita un LocalScript en StarterPlayerScripts y el modo Play. "..tostring(why),0) end
    local gui=player:FindFirstChild("PlayerGui")
    if gui then
        local failed=gui:FindFirstChild("OmegaStudio54")
        if failed then failed:Destroy() end
        local alert=Instance.new("ScreenGui")
        alert.Name="OmegaStudio54";alert.DisplayOrder=36
        local detail=Instance.new("TextLabel")
        detail.Name="OmegaError";detail.TextWrapped=true;detail.TextSize=15
        detail.TextColor3=Color3.fromRGB(255,225,199);detail.BackgroundColor3=Color3.fromRGB(51,25,24)
        detail.Position=UDim2.new(.08,0,.33,0);detail.Size=UDim2.new(.84,0,0,110)
        detail.Text="Omega 5.4.1 no pudo abrir el menú. Copia el mensaje de error.\n"..tostring(why):sub(1,350)
        detail.Parent=alert;alert.Parent=gui
    end
    error(tostring(why),0)
end

