-- Ω  OMEGA HUB  5.4.2  |  Panel local para un proyecto propio de Roblox.
-- LocalScript, StarterPlayer > StarterPlayerScripts. Solo usa las API del cliente.
-- K minimiza, Z restablece los efectos y Supr cierra. Los perfiles viven en la sesión.
-- No usa peticiones al servidor, carga de código remoto, fichas ni automatización de juego.
local Stats=game:GetService("Stats")
local function copyTable(source)
    local result = {}
    for key, value in pairs(source) do
        result[key] = value
    end
    return result
end

local function clamp(value, minimum, maximum)
    if minimum > maximum then
        error("minimum must be less than or equal to maximum", 2)
    end
    if value < minimum then return minimum end
    if value > maximum then return maximum end
    return value
end
local function readPing()
    local ok, value = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    if ok and type(value) == "number" and value >= 0 then
        return string.format("Ping: %.0f ms", value)
    end
    return "Ping: no disponible"
end
local function normalizedHex(value, fallback)
    if type(value) ~= "string" then return fallback end
    value = value:gsub("^#", ""):upper()
    if #value ~= 6 or not value:match("^%x%x%x%x%x%x$") then return fallback end
    return value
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
    local Lighting = game:GetService("Lighting")
    local scene = {zoom=false, lighting=false, correction=false, cinema=false}
    local savedLighting, appliedLighting = {}, {}
    local zoomSaved, zoomApplied, correction, shot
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
            if not ok then record("Restauración de escena · "..tostring(err),true) end
        end
        restore(restoreZoom)
        restore(stopShot)
        for _,key in ipairs({"Brightness","ClockTime"}) do restore(lightingProperty,key,nil) end
        if correction then restore(function() correction:Destroy() end);correction=nil end
    end
    function v47.applyScene()
        local ok,err=pcall(function()
            if scene.zoom then
                local target=settings.ZoomDistance
                if not zoomSaved then zoomSaved={min=me.CameraMinZoomDistance,max=me.CameraMaxZoomDistance} end
                if not zoomApplied or zoomApplied.max~=target then
                    setZoomRange(target,target)
                    zoomApplied={min=me.CameraMinZoomDistance,max=me.CameraMaxZoomDistance}
                end
            else restoreZoom() end
            lightingProperty("Brightness",(scene.lighting and settings.SceneBrightness or nil))
            lightingProperty("ClockTime",scene.lighting and settings.SceneHour or nil)
            if scene.correction then
                if not correction then correction=Instance.new("ColorCorrectionEffect");correction.Name="OmegaLocalColor";correction.Parent=Lighting end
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
        if not ok then record("Escena · "..tostring(err),true);v47.stopScene() end
    end
    function v47.animate(dt)
        if shot then
            if workspace.CurrentCamera~=shot.cam or shot.cam.CameraType~=Enum.CameraType.Scriptable then
                scene.cinema=false;stopShot()
            else
                shot.elapsed=shot.elapsed+dt
                local t=clamp(shot.elapsed/shot.seconds,0,1)
                local angle=math.sin(t*math.pi)*shot.angle
                shot.cam.CFrame=shot.original*CFrame.Angles(0,angle,0);shot.last=shot.cam.CFrame
                if t>=1 then scene.cinema=false;stopShot() end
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
        v47.applyScene()
    end
    function v47.pan() scene.cinema=not scene.cinema;v47.applyScene() end
    return v47
end

-- Todas las claves se validan de la misma manera en los controles y en los perfiles.
local defaults, specs, tabs={}, {}, {}
local function page(id,label,heading,icon)
    tabs[#tabs+1]={id=id,label=label,title=heading,icon=icon,groups={}}
end
local function group(side,title)
    local list=tabs[#tabs].groups
    list[#list+1]={side=side,title=title,rows={}}
end
local function row(kind,id,title,h,initial,extra)
    local groups=tabs[#tabs].groups
    local entry=extra or {}
    entry.kind=kind;entry.id=id;entry.title=title;entry.h=h
    table.insert(groups[#groups].rows,entry)
    if initial~=nil then
        assert(defaults[id]==nil,"Ajuste duplicado "..id)
        defaults[id]=initial;specs[id]=entry
    end
end
local function toggle(id,name,v) row("toggle",id,name,31,v) end
local function slide(id,name,v,a,b,step,suffix)
    row("slider",id,name,44,v,{lo=a,hi=b,step=step,suffix=suffix or ""})
end
local function choice(id,name,v,list) row("choice",id,name,35,v,{items=list}) end
local function textField(id,name,v,format) row("input",id,name,36,v,{format=format}) end
local function note(text) row("note",nil,text,51) end
local function action(id,name) row("action",id,name,34) end
local function meter(id,name) row("meter",id,name,31) end
local function tone(k,title,v) slide(k,title,v,0,360,1,"°") end
local function percent(k,title,v) slide(k,title,v,0,100,1,"%") end
local keys={"K","Insert","RightShift","F6"}
local keyNames={"K","Insert","Shift der.","F6"}
local dots={140,195,271,31,335}
page("Sight","MIRA","Mira y guías",1)
group(1,"Diseño")
toggle("show","Mostrar mira",true)
choice("style","Forma",1,{"Cruz","Punto","Anillo","Cruz y punto"})
tone("color","Color",140)
slide("length","Longitud",10,2,38,1," px")
slide("weight","Grosor",2,1,6,1," px")
slide("gap","Separación",5,0,24,1," px")
percent("strength","Opacidad",95)
group(2,"Vista previa")
row("preview","sample","",154)
action("hide","Minimizar y ver en pantalla")
group(2,"Guías de pantalla")
meter("total","Círculos activos")
action("rings","Configurar círculos")
action("clearGuides","Ocultar todas las guías")
page("Circles","CÍRCULOS","Círculos FOV",2)
for i,hue in ipairs(dots) do
    group(i%2==1 and 1 or 2,"Círculo 0"..i)
    toggle("ring"..i,"Visible",i==1)
    slide("radius"..i,"Radio",({52,82,112,142,172})[i],5,320,1," px")
    tone("hue"..i,"Color",hue)
end
group(2,"Ajustes comunes")
slide("line","Grosor",1,1,5,1," px")
percent("alpha","Opacidad",78)
action("showAll","Mostrar los cinco")
action("hideAll","Ocultar los cinco")
action("hide","Ver en pantalla")
note("Cada círculo es una guía fija centrada en tu pantalla. El zoom se ajusta en Cámara.")
page("Camera","CÁMARA","Cámara local",3)
group(1,"Campo de visión")
toggle("cam","Personalizar FOV",false)
slide("fov","Ángulo",70,50,120,1,"°")
meter("actualFov","FOV de la cámara")
group(1,"Zoom")
toggle("liveZoom","Fijar distancia",false)
slide("camDist","Distancia",12,1,50,1," studs")
action("resetCamera","Restaurar cámara")
group(2,"Paneo")
slide("panAngle","Ángulo",20,5,45,5,"°")
slide("panTime","Duración",8,5,30,1," s")
action("pan","Iniciar o detener paneo")
note("La cámara gira suavemente y vuelve a su posición al terminar. Puedes minimizar el panel para verlo.")
page("Scene","ESCENA","Luz y color",5)
group(1,"Iluminación")
toggle("liveLight","Iluminación local",false)
slide("hour","Hora",12,0,23,1," h")
slide("brightness3d","Brillo",2,0,5,1)
group(2,"Corrección de color")
toggle("liveCC","Activar corrección",false)
slide("contrast","Contraste",0,-100,100,1,"%")
slide("saturation","Saturación",0,-100,100,1,"%")
action("resetScene","Restaurar iluminación y color")
note("Estos controles afectan a tu vista del proyecto. La iluminación se restaura al desactivarlos.")
page("Audio","AUDIO","Reproductor",8)
group(1,"Audio por ID")
textField("song","ID de audio","","digits")
toggle("loop","Repetir",true)
percent("volume","Volumen",25)
action("play","Reproducir")
action("stop","Detener")
meter("audioStatus","Estado")
group(2,"Ecualizador")
for i,k in ipairs({"bass","mid","treble"}) do slide(k,({"Graves","Medios","Agudos"})[i],0,-30,10,1," dB") end
action("flat","Restablecer ecualizador")
note("Usa un audio que tu experiencia tenga permiso para reproducir. El ecualizador solo cambia este reproductor.")
page("Stats","DATOS","Rendimiento",4)
group(1,"Lecturas del cliente")
meter("fps","Fotogramas")
meter("ping","Latencia")
meter("time","Tiempo abierto")
row("graph","history","",85)
note("Cada barra muestra la media de FPS durante medio segundo. La gráfica abarca los últimos 15 segundos.")
group(2,"Indicadores en pantalla")
toggle("hud","Mostrar indicadores",true)
toggle("showFps","FPS",true)
toggle("showPing","Ping",true)
toggle("showTime","Tiempo",false)
choice("dock","Posición",1,{"Superior derecha","Superior izquierda","Inferior derecha","Inferior izquierda"})
percent("hudAlpha","Fondo",85)
page("Colors","TEMAS","Tema del menú",9)
group(1,"Apariencia")
choice("oldTheme","Tema",4,{"Crimson","Ocean","Violet","Emerald","Amber","Mono","Personalizado"})
slide("scale","Escala",100,70,125,5,"%")
slide("opacity","Opacidad",98,65,100,1,"%")
toggle("stream","Ocultar nombre",false)
action("center","Centrar ventana")
group(2,"Tema personalizado")
textField("customBg","Fondo","#071412","hex")
textField("customBtn","Botones","#19312C","hex")
textField("customAccent","Acento","#6FFA92","hex")
action("applyColor","Aplicar colores HEX")
note("Escribe seis cifras por color. Por ejemplo, #70F6B1 es un verde menta.")
page("Profiles","PERFILES","Configuraciones",10)
group(1,"Tres perfiles de sesión")
choice("profile","Ranura",1,{"Perfil 1","Perfil 2","Perfil 3"})
meter("saved","Estado")
action("save","Guardar ajustes")
action("load","Cargar perfil")
action("erase","Vaciar perfil")
note("Los perfiles se conservan hasta que cierres el panel. Exporta el JSON para reutilizarlos otro día.")
group(2,"Importar y exportar")
row("json","json","Datos",106)
action("export","Generar JSON")
action("import","Aplicar JSON")
action("empty","Limpiar texto")
note("Para guardar fuera del juego, genera el JSON y copia el texto. Para recuperarlo, pégalo y pulsa Aplicar JSON.")
page("Keys","ATAJOS","Teclado y ventana",6)
group(1,"Teclas")
choice("hotkey","Menú",1,keyNames)
meter("resetKey","Restablecer")
meter("exitKey","Cerrar")
note("Los atajos se suspenden mientras escribes. Al minimizar, pulsa el botón Ω o la tecla elegida para volver.")
group(2,"Ventana")
action("hide","Minimizar")
action("resize","Maximizar o restaurar")
action("center","Centrar")
action("reset","Restablecer ajustes")
note("Arrastra la cabecera para mover la ventana. Restablecer conserva los tres perfiles de la sesión.")
page("Health","ESTADO","Diagnóstico local",7)
group(1,"Comprobaciones")
meter("build","Versión")
meter("screen","Resolución")
meter("camera","Cámara")
meter("format","Servicio JSON")
meter("last","Eventos recibidos")
action("test","Comprobar el panel")
group(2,"Último aviso")
row("log","output","",128)
action("dismiss","Borrar aviso")
note("Si algún control falla, aquí verás la última incidencia. El panel también avisa en la salida del cliente.")
page("Info","CRÉDITOS","Omega Hub",11)
group(1,"Diseño")
note("Diseño original de JonIbis213. Interfaz local en Lua con temas de la V5.3 y controles de la V5.4.1.")
meter("buildHere","Versión")
action("home","Volver a la mira")
group(2,"Uso")
note("Configura la mira y los círculos. Pulsa el signo menos para ver los cambios sobre la pantalla de tu propio proyecto.")
note("No incluye tablero, selección de jugadores ni controles de combate. Solo cambia tu interfaz y las opciones locales indicadas.")


local function launch()
    local player=assert(game:GetService("Players").LocalPlayer,"Coloca el código en un LocalScript del cliente.")
    local host=assert(player:WaitForChild("PlayerGui",20),"PlayerGui aún no disponible.")
    local input=game:GetService("UserInputService")
    local run=game:GetService("RunService")
    local http=game:GetService("HttpService")
    local id="OmegaLocal542"
    local old=host:FindFirstChild(id)
    if old then
        local closer=old:FindFirstChild("Release")
        if closer and closer:IsA("BindableEvent") then pcall(function() closer:Fire() end) end
        old:Destroy()
    end
    local gui=Instance.new("ScreenGui")
    gui.Name=id;gui.DisplayOrder=37;gui.ResetOnSpawn=false
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.IgnoreGuiInset=true;gui.Parent=host
    local px=UDim2.fromOffset
    local rgb=Color3.fromRGB
    local bright,muted,deep,warning=rgb(232,246,241),rgb(159,185,176),rgb(5,15,16),rgb(255,157,128)
    local p=copyTable(defaults)
    local readTheme=originalTheme()
    local skin=readTheme(p)
    local slots,connections,redraw,meters,sections,nav,pages={},{},{},{},{},{},{}
    local alive,open,large,selected=true,true,false,1
    local ui={events=0,clock=0,frames=0,elapsed=0,fps=0,ping="Sin datos",measures={},fault="",message="Pulsa el signo menos para ver la mira a pantalla completa."}
    local layout,refresh,swap,act,change,finish,collapse,close
    local dragging,sliding
    local function notice(msg,fault)
        ui.message=tostring(msg)
        if fault then ui.fault=ui.message;warn("[Omega] "..ui.fault) end
        if ui.note then ui.note.Text=ui.message;ui.note.TextColor3=fault and warning or muted end
        if ui.log then ui.log.Text=ui.fault~="" and ui.fault or ui.message end
    end
    local function on(event,func)
        connections[#connections+1]=event:Connect(function(...)
            if not alive then return end
            local ok,err=pcall(func,...)
            if not ok and tostring(err)~=ui.fault then notice(err,true) end
        end)
    end
    local function paint(fn) redraw[#redraw+1]=fn end
    local function set(o,x,y,w,h) o.Position=px(x,y);o.Size=px(w,h) end
    local function panel(parent,name,x,y,w,h,col,z,kind)
        local a=Instance.new(kind or "Frame")
        a.Name=name;set(a,x,y,w,h)
        a.BackgroundColor3=col or deep;a.BackgroundTransparency=col and 0 or 1
        a.BorderSizePixel=0;a.ZIndex=z or 1
        if kind=="TextLabel" or kind=="TextButton" or kind=="TextBox" then
            a.Text="";a.TextSize=12;a.Font=Enum.Font.Gotham
            a.TextColor3=bright;a.TextXAlignment=Enum.TextXAlignment.Left
            if kind=="TextButton" then a.AutoButtonColor=false end
        end
        a.Parent=parent;return a
    end
    local function corner(o,r)
        local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r);c.Parent=o
    end
    local function border(o,col,w)
        local c=Instance.new("UIStroke")
        c.Thickness=w or 1;c.Color=col;c.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;c.Parent=o;return c
    end
    local function label(o,key,str,x,y,w,h,size,col,bold,align)
        local t=panel(o,key,x,y,w,h,nil,2,"TextLabel")
        t.Text=str;t.TextSize=size or 12;t.TextColor3=col or bright
        t.TextXAlignment=Enum.TextXAlignment[align or "Left"]
        t.TextTruncate=Enum.TextTruncate.AtEnd
        if bold then t.Font=Enum.Font.GothamBold end
        return t
    end
    local function btn(parent,key,name,x,y,w,h,fn,blank)
        local b=panel(parent,key,x,y,w,h,not blank and skin.button or nil,4,"TextButton")
        b.Text=name;b.TextXAlignment=Enum.TextXAlignment.Center
        b.TextSize=12;b.Font=Enum.Font.GothamBold
        if not blank then
            corner(b,5)
            local over=false
            local function draw()
                b.BackgroundColor3=over and skin.button:Lerp(skin.accent,.18) or skin.button
                b.TextColor3=key=="Close" and warning or key=="Reopen" and skin.accent or (skin.button.G>.64 and deep or bright)
            end
            on(b.MouseEnter,function() over=true;draw() end)
            on(b.MouseLeave,function() over=false;draw() end)
            paint(draw)
        end
        on(b.Activated,function() ui.events=ui.events+1;fn() end)
        return b
    end
    -- Iconos dibujados en la interfaz para poder cambiar el color sin cargar imágenes.
    local function drawIcon(parent,index)
        local g=panel(parent,"Icon",9,8,18,18,nil,2)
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
            rect(1,1,16,16,10);rect(5,5,8,8,9)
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

    local scene=newScene(player,notice)
    local cam,prevFov,setFov
    local function restoreFov()
        if cam and prevFov and cam.FieldOfView==setFov then cam.FieldOfView=prevFov end
        cam=nil;prevFov=nil;setFov=nil
    end
    local function applyFov()
        local current=workspace.CurrentCamera
        if cam and (not p.cam or not current or current~=cam) then restoreFov() end
        if p.cam and current then
            if not cam then cam=current;prevFov=cam.FieldOfView end
            if setFov~=p.fov then cam.FieldOfView=p.fov;setFov=cam.FieldOfView end
        end
    end
    local sound=Instance.new("Sound");sound.Name="OmegaMusic";sound.Parent=gui
    local eq=Instance.new("EqualizerSoundEffect");eq.Name="Bands";eq.Parent=sound
    local function cleanup()
        if not alive then return end
        alive=false
        for _,c in ipairs(connections) do c:Disconnect() end
        pcall(scene.stopScene);pcall(restoreFov);pcall(function() sound:Stop() end)
    end
    close=function() cleanup();gui:Destroy() end
    on(gui.Destroying,cleanup)
    on(gui.AncestryChanged,function() if not gui.Parent then cleanup() end end)
    local release=Instance.new("BindableEvent")
    release.Name="Release";release.Parent=gui
    on(release.Event,cleanup)
    on(workspace:GetPropertyChangedSignal("CurrentCamera"),applyFov)

    -- Dos vistas de los mismos ajustes. La vista completa se muestra al minimizar.
    local function guides(parent,small)
        local layer=panel(parent,"Guides",0,0,1,1,nil,2)
        layer.Size=UDim2.fromScale(1,1);layer.ClipsDescendants=small
        local function item(name,z)
            local o=panel(layer,name,0,0,1,1,bright,z)
            o.AnchorPoint=Vector2.new(.5,.5);o.Position=UDim2.fromScale(.5,.5)
            return o
        end
        local rings={}
        for i=1,5 do
            local o=item("Circle"..i,1);o.BackgroundTransparency=1
            corner(o,1000);rings[i]={o=o,stroke=border(o,bright)}
        end
        local bars={}
        for i=1,4 do bars[i]=item("Arm"..i,3) end
        local dot=item("Dot",4);corner(dot,50)
        local disk=item("Outline",2);corner(disk,100);disk.BackgroundTransparency=1
        local edge=border(disk,bright)
        paint(function()
            local ratio=1
            if small then
                local limit=math.max(p.length+p.gap,52)
                for i,a in ipairs(rings) do if p["ring"..i] then limit=math.max(limit,p["radius"..i]) end end
                ratio=math.min(1,65/limit)
            end
            for i,a in ipairs(rings) do
                local r=p["radius"..i]*ratio
                a.o.Visible=p["ring"..i];a.o.Size=px(2*r,2*r)
                a.stroke.Color=Color3.fromHSV(p["hue"..i]/360,.65,1)
                a.stroke.Thickness=p.line;a.stroke.Transparency=1-p.alpha/100
            end
            local hue=Color3.fromHSV(p.color/360,.7,1)
            local len,space,w=math.max(2,p.length*ratio),p.gap*ratio,p.weight
            for i,a in ipairs(bars) do
                local pos=(i%2==1 and 1 or -1)*(space+len*.5)
                a.Position=UDim2.new(.5,i<3 and pos or 0,.5,i<3 and 0 or pos)
                a.Size=px(i<3 and len or w,i<3 and w or len)
                a.BackgroundColor3=hue;a.BackgroundTransparency=1-p.strength/100
                a.Visible=p.show and (p.style==1 or p.style==4)
            end
            dot.Visible=p.show and (p.style==2 or p.style==4)
            dot.Size=px(w+2,w+2);dot.BackgroundColor3=hue;dot.BackgroundTransparency=1-p.strength/100
            disk.Visible=p.show and p.style==3;disk.Size=px(len*2,len*2)
            edge.Thickness=w;edge.Color=hue;edge.Transparency=1-p.strength/100
        end)
    end
    ui.overlay=panel(gui,"Display",0,0,1,1,nil,1);ui.overlay.Size=UDim2.fromScale(1,1)
    guides(ui.overlay,false)
    ui.hud=label(gui,"HUD","",0,0,228,25,11,bright,true,"Center")
    corner(ui.hud,7)
    local root=panel(gui,"OmegaWindow",0,0,830,532,deep,5)
    root.Active=true;corner(root,14);ui.edge=border(root,skin.accent)
    local scale=Instance.new("UIScale");scale.Parent=root
    local upper=panel(root,"Top",0,0,830,56,nil,7)
    ui.logo=label(upper,"Omega","Ω",14,0,35,56,29,skin.accent,true,"Center")
    ui.title=label(upper,"Title","OMEGA HUB",55,0,111,56,15,bright,true)
    ui.ver=label(upper,"Version","V5.3.6",163,0,54,56,12,skin.accent,true)
    ui.user=label(upper,"Name","",220,0,142,56,12,muted,true)
    ui.key=label(upper,"Key","",366,0,327,56,11,muted,true,"Right")
    ui.grip=panel(upper,"Handle",0,0,700,54,nil,3);ui.grip.Active=true
    ui.topLine=panel(upper,"Divider",0,55,830,1,deep)
    ui.min=btn(upper,"Minimize","−",0,0,29,27,function() collapse(true) end)
    ui.max=btn(upper,"Maximize","□",0,0,29,27,function() act("resize") end)
    ui.x=btn(upper,"Close","×",0,0,29,27,close)
    ui.min.TextSize=18;ui.max.TextSize=15;ui.x.TextSize=18
    ui.mini=btn(gui,"Reopen","Ω",13,64,43,38,function() collapse(false) end)
    ui.mini.TextSize=23;ui.mini.Visible=false;ui.mini.ZIndex=10
    ui.miniEdge=border(ui.mini,skin.accent)
    ui.sidebar=panel(root,"Navigation",0,56,141,436)
    ui.line=panel(root,"SideLine",142,56,1,436,deep)
    ui.heading=label(root,"Heading","",158,57,330,49,18,bright,true)
    ui.counter=label(root,"Index","",684,57,115,49,12,muted,true,"Right")
    ui.bottom=panel(root,"BottomLine",0,493,830,1,deep)
    ui.note=label(root,"Note",ui.message,16,495,590,35,11,muted)
    ui.reset=btn(root,"Reset","Restablecer",680,498,124,26,function() act("reset") end)
    local function primary(i)
        return i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1
    end
    local function matches(first,current)
        if first.UserInputType==Enum.UserInputType.Touch then return first==current end
        return current.UserInputType==Enum.UserInputType.MouseMovement or current.UserInputType==Enum.UserInputType.MouseButton1
    end
    finish=function()
        local resize=sliding and sliding.spec.id=="scale"
        if sliding then sliding.page.ScrollingEnabled=true end
        dragging=nil;sliding=nil
        if resize then layout() end
    end
    local function move(x,y)
        local size=gui.AbsoluteSize
        local sx,sy=math.max(1,size.X),math.max(1,size.Y)
        local top=math.min(46,sy*.10)
        ui.left=clamp(x,0,math.max(0,sx-ui.w*scale.Scale))
        ui.top=clamp(y,top,math.max(top,sy-ui.h*scale.Scale))
        root.Position=px(ui.left,ui.top)
    end
    on(ui.grip.InputBegan,function(i)
        if primary(i) and not sliding then
            dragging={input=i,x=i.Position.X,y=i.Position.Y,l=ui.left,t=ui.top}
        end
    end)
    local function slideAt(i)
        local b,r=sliding.bar,sliding.spec
        local a=clamp((i.Position.X-b.AbsolutePosition.X)/math.max(1,b.AbsoluteSize.X),0,1)
        change(r,r.lo+a*(r.hi-r.lo))
    end
    on(input.InputChanged,function(i)
        if dragging and matches(dragging.input,i) then
            move(dragging.l+i.Position.X-dragging.x,dragging.t+i.Position.Y-dragging.y)
        elseif sliding and matches(sliding.input,i) then slideAt(i) end
    end)
    on(input.InputEnded,function(i)
        if (dragging and matches(dragging.input,i)) or (sliding and matches(sliding.input,i)) then finish() end
    end)
    on(input.WindowFocusReleased,finish)


    local function createRow(box,page,r,y)
        local k,key=r.kind,r.id
        local row=panel(box,"Row_"..(key or k),12,y,260,r.h)
        row.Size=UDim2.new(1,-24,0,r.h)
        local function caption(x,width)
            local a=label(row,"Title",r.title,x,0,180,r.h-4,12)
            a.Size=UDim2.new(1,-width,0,r.h-4)
            return a
        end
        local function edit(name)
            local t=panel(row,name,0,1,120,r.h-5,deep,3,"TextBox")
            t.ClearTextOnFocus=false;t.TextXAlignment=Enum.TextXAlignment.Center
            corner(t,4);local line=border(t,deep)
            paint(function() line.Color=skin.track end)
            return t
        end
        if k=="toggle" then
            local a=caption(0,51)
            local track=panel(row,"Track",0,4,34,18,skin.track,2);corner(track,10)
            track.Position=UDim2.new(1,-35,0,4)
            local knob=panel(track,"Handle",3,3,12,12,bright);corner(knob,10)
            local b=btn(row,"Toggle_"..key,"",0,0,0,r.h-3,function() change(r,not p[key]) end,true)
            b.Size=UDim2.new(1,0,0,r.h-3)
            paint(function()
                knob.Position=px(p[key] and 19 or 3,3)
                knob.BackgroundColor3=p[key] and deep or muted
                track.BackgroundColor3=p[key] and skin.accent or skin.track
                a.TextColor3=p[key] and skin.accent or bright
            end)
        elseif k=="slider" then
            local title=caption(0,76);title.Size=UDim2.new(1,-74,0,20)
            local val=label(row,"Value","",0,0,72,20,12,bright,true,"Right")
            val.Position=UDim2.new(1,-72,0,0)
            local minus=btn(row,"Minus_"..key,"−",0,17,20,24,function() change(r,p[key]-r.step) end,true)
            local plus=btn(row,"Plus_"..key,"+",0,17,20,24,function() change(r,p[key]+r.step) end,true)
            plus.Position=UDim2.new(1,-20,0,17)
            minus.TextSize=16;plus.TextSize=15
            local back=panel(row,"Track",23,27,120,5,deep);corner(back,3)
            back.Size=UDim2.new(1,-46,0,5)
            local fill=panel(back,"Fill",0,0,50,5,bright);corner(fill,3)
            local knob=panel(back,"Thumb",0,-3,9,11,bright,3);corner(knob,4)
            local pad=panel(row,"Slider_"..key,23,17,125,24,nil,5)
            pad.Active=true;pad.Size=UDim2.new(1,-46,0,24)
            on(pad.InputBegan,function(i)
                if primary(i) and not dragging and not sliding then
                    page.ScrollingEnabled=false;sliding={bar=pad,spec=r,input=i,page=page};slideAt(i)
                end
            end)
            paint(function()
                local a=(p[key]-r.lo)/(r.hi-r.lo)
                val.Text=tostring(p[key])..r.suffix
                local col=r.hi==360 and Color3.fromHSV(p[key]/360,.65,1) or skin.accent
                val.TextColor3=col;back.BackgroundColor3=skin.track;fill.BackgroundColor3=col
                fill.Size=UDim2.new(a,0,1,0);knob.Position=UDim2.new(a,-4,0,-3)
            end)
        elseif k=="choice" then
            caption(0,155)
            local b=btn(row,"Choose_"..key,"",0,1,151,27,function() change(r,1+p[key]%#r.items) end)
            b.Position=UDim2.new(1,-151,0,1);b.TextSize=11
            paint(function() b.Text="‹   "..r.items[p[key]].."   ›" end)
        elseif k=="input" then
            caption(0,156)
            local t=edit("Input_"..key);t.Position=UDim2.new(1,-151,0,2);t.Size=px(151,27)
            on(t.FocusLost,function() change(r,t.Text);t.Text=p[key] end)
            paint(function() if not t:IsFocused() then t.Text=p[key] end end)
        elseif k=="json" then
            ui.json=edit("Data");ui.json.Size=UDim2.new(1,0,0,r.h-7)
            ui.json.TextWrapped=true;ui.json.MultiLine=true
            ui.json.PlaceholderText="Pega aquí el JSON de Omega"
        elseif k=="note" or k=="log" then
            local t=caption(0,0);t.TextWrapped=true;t.TextColor3=muted;t.TextSize=11
            if k=="log" then ui.log=t end
        elseif k=="action" then
            local b=btn(row,"Do_"..key,r.title,0,1,125,27,function() act(key) end)
            b.Size=UDim2.new(1,0,0,27)
        elseif k=="meter" then
            local a=caption(0,0);a.Size=UDim2.new(.5,0,0,26);a.TextColor3=muted
            local v=label(row,"Meter_"..key,"",0,0,100,26,11,bright,true,"Right")
            v.Position=UDim2.fromScale(.5,0);v.Size=UDim2.new(.5,0,0,26)
            meters[key]=v
        elseif k=="preview" then
            local sceneView=panel(row,"Sample",0,0,280,145,deep)
            sceneView.Size=UDim2.new(1,0,0,145);corner(sceneView,6)
            for i=-6,6 do
                local l=panel(sceneView,"Grid",0,0,1,145,rgb(17,40,37))
                l.Position=UDim2.new(.5,i*21,0,0)
            end
            for i=-3,3 do
                local l=panel(sceneView,"Grid",0,0,1,1,rgb(17,40,37))
                l.Position=UDim2.new(0,0,.5,i*21);l.Size=UDim2.new(1,0,0,1)
            end
            guides(sceneView,true)
        elseif k=="graph" then
            local b=panel(row,"Plot",0,0,250,77,deep);b.Size=UDim2.new(1,0,0,77);corner(b,5)
            ui.bars={}
            for i=1,30 do
                local l=panel(b,"Bar"..i,0,0,1,1,skin.accent)
                l.AnchorPoint=Vector2.new(0,1);l.Position=UDim2.new((i-1)/30,2,1,-5)
                ui.bars[i]=l
            end
        end
    end
    for i,tab in ipairs(tabs) do
        local n=i
        local b=btn(ui.sidebar,"Tab_"..tab.id,"",8,8+38*(i-1),126,34,function() swap(n) end,true)
        corner(b,5)
        local t=label(b,"Caption",tab.label,35,0,88,34,11,bright,true)
        local icon=drawIcon(b,tab.icon)
        local line=panel(b,"Selected",0,6,3,22,bright,3);corner(line,2)
        nav[i]={button=b,caption=t,icon=icon}
        paint(function()
            local active=selected==n
            local hue=active and skin.accent or muted
            t.TextColor3=hue;b.BackgroundTransparency=active and 0 or 1
            b.BackgroundColor3=skin.accent:Lerp(skin.background,.86)
            line.Visible=active;line.BackgroundColor3=hue
            for _,o in ipairs(icon.lines) do o.Color=hue end
            for _,o in ipairs(icon.fills) do o.BackgroundColor3=hue end
        end)
        local page=panel(root,"Page_"..tab.id,0,0,100,100,nil,3,"ScrollingFrame")
        page.ScrollBarThickness=4;page.ScrollingDirection=Enum.ScrollingDirection.Y
        page.ClipsDescendants=true;page.CanvasSize=px(0,0);page.Visible=n==1
        pages[i]=page;sections[i]={}
        for j,g in ipairs(tab.groups) do
            local card=panel(page,"Group"..j,2,2,304,20,deep);corner(card,9)
            local edge=border(card,deep)
            local head=label(card,"Heading",g.title,12,3,235,29,13,bright,true)
            head.Size=UDim2.new(1,-23,0,29)
            local rule=panel(card,"Rule",12,34,210,1,bright);rule.Size=UDim2.new(1,-24,0,1)
            paint(function()
                card.BackgroundColor3=skin.holder;card.BackgroundTransparency=(100-p.opacity)/100
                head.TextColor3=skin.accent;edge.Color=skin.track;rule.BackgroundColor3=skin.track
            end)
            local y=42
            for _,r in ipairs(g.rows) do createRow(card,page,r,y);y=y+r.h end
            table.insert(sections[i],{frame=card,side=g.side,height=y+7})
        end
    end
    local function updateMetrics()
        local tm=string.format("%02d:%02d",math.floor(ui.clock/60),math.floor(ui.clock)%60)
        local view=gui.AbsoluteSize
        local fields={fps=tostring(ui.fps).." FPS",ping=ui.ping,time=tm}
        local camNow=workspace.CurrentCamera
        fields.saved=slots[p.profile] and "Guardado" or "Vacío"
        fields.resetKey="Z";fields.exitKey="Supr";fields.build="5.4.2";fields.buildHere=fields.build
        fields.screen=string.format("%.0f × %.0f",view.X,view.Y)
        fields.camera=camNow and "Disponible" or "Sin cámara"
        fields.actualFov=camNow and string.format("%.0f°",camNow.FieldOfView) or "Sin datos"
        fields.audioStatus=sound.Playing and (sound.IsLoaded and "Sonando" or "Cargando…") or "Parado"
        fields.last=tostring(ui.events);fields.format=ui.jsonStatus or "Sin comprobar"
        local count=0
        for i=1,5 do if p["ring"..i] then count=count+1 end end
        fields.total=count.." / 5"
        for k,o in pairs(meters) do o.Text=fields[k] or "—" end
        local parts={}
        if p.showFps then parts[#parts+1]=fields.fps end
        if p.showPing then parts[#parts+1]=fields.ping end
        if p.showTime then parts[#parts+1]=tm end
        ui.hud.Visible=p.hud and #parts>0
        ui.hud.Text=table.concat(parts,"   ·   ")
        local peak=60
        for _,value in ipairs(ui.measures) do peak=math.max(peak,value) end
        for i,b in ipairs(ui.bars) do
            local f=ui.measures[i-30+#ui.measures] or 0
            b.BackgroundColor3=skin.accent;b.Size=UDim2.new(1/30,-3,0,math.max(1,math.floor(f*65/peak)))
        end
    end
    layout=function()
        local view=gui.AbsoluteSize
        local sx,sy=math.max(view.X,1),math.max(view.Y,1)
        local narrow=sx<730 and sy>sx
        local w,h=narrow and 428 or 836,narrow and 695 or 551
        ui.w=w;ui.h=h
        local side=narrow and 99 or 144
        local aw,ah=w-side-18,h-153
        root.Size=px(w,h)
        local limit=math.max(.001,math.min((sx-10)/w,(sy-math.min(46,sy*.10)-10)/h))
        scale.Scale=large and limit or math.min(p.scale/100,limit)
        move(ui.left or (sx-w*scale.Scale)/2,ui.top or (sy-h*scale.Scale)/2)
        upper.Size=px(w,56);ui.grip.Size=px(w-114,54);ui.topLine.Size=px(w,1)
        set(ui.min,w-108,14,28,27);set(ui.max,w-74,14,28,27);set(ui.x,w-40,14,28,27)
        ui.key.Visible=not narrow;ui.user.Visible=not narrow
        set(ui.sidebar,0,56,side,h-99);set(ui.line,side,56,1,h-99)
        set(ui.heading,side+14,58,aw-65,44);set(ui.counter,w-80,58,60,44)
        set(ui.bottom,0,h-43,w,1);set(ui.note,14,h-41,w-148,39)
        ui.note.TextWrapped=true;set(ui.reset,w-126,h-35,115,26)
        for i,item in ipairs(nav) do
            local height=narrow and 46 or 39
            set(item.button,7,10+(i-1)*height,side-14,height-5)
            item.icon.root.Visible=not narrow
            set(item.caption,narrow and 6 or 35,0,side-(narrow and 22 or 49),height-5)
            item.caption.TextSize=narrow and 10 or 11
            local page=pages[i]
            set(page,side+10,104,aw,ah)
            local width=narrow and aw-12 or math.floor((aw-22)/2)
            local nextY={3,3}
            for _,g in ipairs(sections[i]) do
                local col=narrow and 1 or g.side
                set(g.frame,3+(col-1)*(width+10),nextY[col],width,g.height)
                nextY[col]=nextY[col]+g.height+10
            end
            local ch=math.max(nextY[1],nextY[2])-7
            page.CanvasSize=px(0,ch)
            page.CanvasPosition=Vector2.new(0,clamp(page.CanvasPosition.Y,0,math.max(0,ch-ah)))
        end
        local right,down=p.dock%2==1,p.dock>2
        ui.hud.Position=UDim2.new(right and 1 or 0,right and -242 or 13,down and 1 or 0,down and -36 or 48)
        ui.mini.Position=UDim2.new(0,13,0,not right and not down and 82 or 48)
    end
    collapse=function(value)
        finish();open=not value
        root.Visible=open;ui.mini.Visible=not open;ui.overlay.Visible=not open
        if open then layout() end
    end
    refresh=function()
        skin=readTheme(p)
        root.BackgroundColor3=skin.background;root.BackgroundTransparency=(100-p.opacity)/100
        ui.edge.Color=skin.accent:Lerp(skin.background,.48);ui.topLine.BackgroundColor3=skin.track
        ui.line.BackgroundColor3=skin.track;ui.bottom.BackgroundColor3=skin.track
        ui.user.Text=p.stream and "Invitado" or player.DisplayName
        ui.logo.TextColor3=skin.accent;ui.ver.TextColor3=skin.accent
        ui.key.Text=keyNames[p.hotkey].."  Menú    ·    Z  Restablecer    ·    Supr  Cerrar"
        ui.heading.Text=tabs[selected].title
        ui.counter.Text=string.format("%02d / %02d",selected,#tabs)
        for i,a in ipairs(pages) do a.Visible=i==selected;a.ScrollBarImageColor3=skin.accent end
        ui.hud.BackgroundColor3=deep;ui.hud.BackgroundTransparency=1-p.hudAlpha/100
        ui.hud.TextColor3=skin.accent
        for _,fn in ipairs(redraw) do fn() end
        ui.miniEdge.Color=skin.accent;ui.mini.TextColor3=skin.accent
        ui.x.TextColor3=warning
        if ui.log then ui.log.Text=ui.fault~="" and ui.fault or ui.message end
        updateMetrics()
    end


    local function apply()
        applyFov();scene.sync(p,p)
        sound.Volume=p.volume/100;sound.Looped=p.loop
        eq.LowGain=p.bass;eq.MidGain=p.mid;eq.HighGain=p.treble
        if not sliding then layout() end
        refresh()
    end
    local function normalized(r,v)
        if r.kind=="toggle" then if type(v)=="boolean" then return v end
        elseif r.kind=="input" and type(v)=="string" then
            if r.format=="hex" then
                local hex=normalizedHex(v,nil);if hex then return "#"..hex end
            elseif #v<=18 and v:match("^%d*$") then return v end
        elseif type(v)=="number" and v==v and math.abs(v)<100000 then
            if r.kind=="slider" then
                return clamp(r.lo+math.floor((v-r.lo)/r.step+.5)*r.step,r.lo,r.hi)
            elseif r.kind=="choice" and r.items[v] then return v end
        end
        return nil
    end
    local function parse(str)
        if #str>12000 then return nil end
        local ok,t=pcall(function() return http:JSONDecode(str) end)
        if not ok or type(t)~="table" or t.version~="omega-local-1" or type(t.config)~="table" then return nil end
        local candidate=copyTable(defaults)
        for k,r in pairs(specs) do
            local val=normalized(r,t.config[k])
            if val==nil then return nil end
            candidate[k]=val
        end
        candidate.profile=p.profile
        return candidate
    end
    local function encode()
        return http:JSONEncode({version="omega-local-1",config=p})
    end
    local function test()
        local ok,parsed=pcall(function() return parse(encode()) end)
        ui.jsonStatus=ok and parsed and "Correcto" or "Sin acceso"
        return ok and parsed~=nil and #pages==11 and gui.Parent==host
    end
    change=function(r,v)
        local new=normalized(r,v)
        if new==nil then notice(r.format=="hex" and "Usa seis cifras hexadecimales." or "Escribe un ID numérico de hasta 18 cifras.");return end
        local key=r.id
        if key=="song" and p.song~=new then sound:Stop() end
        p[key]=new
        if key=="scale" then large=false end
        if key=="fov" then p.cam=true end
        if key=="camDist" then p.liveZoom=true end
        if key=="hour" or key=="brightness3d" then p.liveLight=true end
        if key=="contrast" or key=="saturation" then p.liveCC=true end
        local index=key:match("^radius(%d)$") or key:match("^hue(%d)$")
        if index then p["ring"..index]=true end
        if r.format=="hex" then p.oldTheme=7 end
        if key=="color" or key=="style" or key=="length" or key=="gap" or key=="weight" or key=="strength" then p.show=true end
        local summary=r.kind=="toggle" and (new and "Activado" or "Desactivado") or r.kind=="choice" and r.items[new] or tostring(new)..(r.suffix or "")
        notice(r.title.."   ·   "..summary)
        apply()
    end
    swap=function(n)
        finish()
        if selected==n then pages[n].CanvasPosition=Vector2.new(0,0) end
        selected=n
        if n==2 then notice("Desplázate para ver el quinto círculo. Minimiza el menú para probar los cambios.")
        elseif n==1 then notice("El signo menos muestra la mira sobre tu pantalla.")
        else notice(tabs[n].title.."   ·   Ajustes locales") end
        refresh()
    end
    act=function(k)
        if k=="hide" then collapse(true);return
        elseif k=="rings" then swap(2);return
        elseif k=="home" then swap(1);return
        elseif k=="resize" then large=not large;ui.left=nil;ui.top=nil
        elseif k=="center" then ui.left=nil;ui.top=nil
        elseif k=="reset" then
            finish();scene.stopScene();restoreFov();sound:Stop()
            p=copyTable(defaults)
            p.show=false;p.ring1=false;p.hud=false
            ui.left=nil;ui.top=nil;large=false;ui.json.Text=""
            notice("Efectos desactivados y ajustes restablecidos.")
        elseif k=="clearGuides" or k=="hideAll" or k=="showAll" then
            for i=1,5 do p["ring"..i]=k=="showAll" end
            if k=="clearGuides" then p.show=false end
            notice(k=="showAll" and "Cinco círculos activos. Minimiza para verlos." or "Guías desactivadas.")
        elseif k=="applyColor" then p.oldTheme=7;notice("Tema personalizado aplicado.")
        elseif k=="play" then
            if not tonumber(p.song) or tonumber(p.song)<=0 then notice("Escribe un ID de audio válido.");return end
            sound:Stop();sound.SoundId="rbxassetid://"..p.song;sound:Play()
            ui.playAt=ui.clock;notice("Audio solicitado. La reproducción depende de los permisos.")
        elseif k=="stop" then sound:Stop();ui.playAt=nil;notice("Audio detenido.")
        elseif k=="flat" then p.bass=0;p.mid=0;p.treble=0;notice("Ecualizador a cero.")
        elseif k=="pan" then
            if not workspace.CurrentCamera then notice("Cámara no disponible.");return end
            scene.pan();notice("Paneo   ·   "..(scene.sceneBusy and "En curso" or "Detenido"))
        elseif k=="resetCamera" then
            p.liveZoom=false;p.cam=false;scene.stopScene();notice("Cámara restaurada.")
        elseif k=="resetScene" then p.liveCC=false;p.liveLight=false;notice("Restaurando iluminación.")
        elseif k=="save" then slots[p.profile]=copyTable(p);notice("Perfil "..p.profile.." guardado durante esta sesión.")
        elseif k=="erase" then slots[p.profile]=nil;notice("Perfil eliminado.")
        elseif k=="load" or k=="import" then
            local incoming
            if k=="load" then incoming=slots[p.profile] else incoming=parse(ui.json.Text) end
            if not incoming then notice(k=="load" and "Este perfil está vacío." or "JSON incompatible o incompleto. Se mantienen los ajustes.");return end
            if incoming.song~=p.song then sound:Stop() end
            p=copyTable(incoming);large=false;notice("Ajustes recuperados.")
        elseif k=="export" then
            ui.json.Text=encode()
            ui.json:CaptureFocus()
            ui.json.CursorPosition=#ui.json.Text+1;ui.json.SelectionStart=1
            notice("JSON seleccionado. Copia el texto para guardarlo.")
        elseif k=="empty" then ui.json.Text="";notice("Campo vacío.")
        elseif k=="test" then notice(test() and "Panel, navegación y JSON disponibles." or "Revisa los indicadores de Estado.")
        elseif k=="dismiss" then ui.fault="";notice("Sin avisos pendientes.") end
        apply()
    end
    on(input.InputBegan,function(i,used)
        if used or input:GetFocusedTextBox() then return end
        if i.KeyCode==Enum.KeyCode[keys[p.hotkey]] then collapse(open)
        elseif i.KeyCode==Enum.KeyCode.Z then act("reset")
        elseif i.KeyCode==Enum.KeyCode.Delete then close() end
    end)
    on(gui:GetPropertyChangedSignal("AbsoluteSize"),function()
        finish()
        if not ui.sized or large then ui.left=nil;ui.top=nil end
        ui.sized=gui.AbsoluteSize.X>0 and gui.AbsoluteSize.Y>0
        layout()
    end)
    on(run.RenderStepped,function(dt)
        if gui.Parent~=host then cleanup();return end
        if scene.sceneBusy then scene.animate(dt) end
        ui.clock=ui.clock+dt;ui.frames=ui.frames+1;ui.elapsed=ui.elapsed+dt
        if ui.elapsed<.5 then return end
        ui.fps=math.floor(ui.frames/ui.elapsed+.5);ui.frames=0;ui.elapsed=0
        ui.ping=readPing():gsub("^Ping: ","")
        table.insert(ui.measures,ui.fps)
        if #ui.measures>30 then table.remove(ui.measures,1) end
        if ui.playAt and ui.clock-ui.playAt>12 then
            ui.playAt=nil
            if sound.Playing and not sound.IsLoaded then sound:Stop();notice("No se cargó el audio. Comprueba el ID y los permisos.") end
        end
        updateMetrics()
    end)
    test();collapse(false);apply()
end
local ok,message=pcall(launch)
if not ok then
    warn("[Omega 5.4.2] "..tostring(message))
    local player=game:GetService("Players").LocalPlayer
    local host=player and player:FindFirstChild("PlayerGui")
    if host then
        local failed=host:FindFirstChild("OmegaLocal542")
        if failed then failed:Destroy() end
        local gui=Instance.new("ScreenGui");gui.Name="OmegaLocal542";gui.Parent=host
        local t=Instance.new("TextLabel")
        t.Name="StartupError";t.Position=UDim2.fromScale(.08,.38);t.Size=UDim2.new(.84,0,0,94)
        t.BackgroundColor3=Color3.fromRGB(54,24,24);t.TextColor3=Color3.fromRGB(255,235,216)
        t.TextWrapped=true;t.TextSize=14;t.Text="Omega no pudo abrir el panel.\n"..tostring(message):sub(1,270)
        t.Parent=gui
    end
    error(tostring(message),0)
end

