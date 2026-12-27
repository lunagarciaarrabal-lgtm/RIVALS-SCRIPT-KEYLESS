-- OMEGA HUB  V5.3   |   Client   |   2026-12-15
-- Base V5.1 with local appearance and emotes. Single file, standard Lua syntax + Roblox APIs.
-- Starts in Safe Mode. Mock-tested only. No external code loading or server administration.
-- The personal trainer and the presentation controls are local to this session.
local initialGlobals = _G
local hubGlobals = initialGlobals
if type(getgenv) == "function" then
    local ok, environment = pcall(getgenv)
    if ok and type(environment) == "table" then hubGlobals = environment end
end
if type(hubGlobals) ~= "table" then hubGlobals = {} end
if type(initialGlobals) == "table" and initialGlobals ~= hubGlobals then
    for key, value in pairs(initialGlobals) do
        if type(key) == "string" and (key:match("^RivalsV") or key:match("^PrivateHubV")) and hubGlobals[key] == nil then
            hubGlobals[key] = value
        end
    end
end
local _G = hubGlobals
-- Equivalentes locales de funciones auxiliares de Luau; sin modificar las tablas globales.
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

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")

if not RunService:IsClient() then return end
-- Cerrar una instancia anterior antes de crear la interfaz nueva.
do
    local cleaned = {}
    for _, key in ipairs({"OmegaHubV53ClientCleanup", "PrivateHubV51ClientCleanup", "PrivateHubV5ClientCleanup", "PrivateHubV49ClientCleanup", "PrivateHubV48ClientCleanup", "PrivateHubV47CombinedCleanup", "PrivateHubV47VisualCleanup", "PrivateHubV46VisualCleanup", "RivalsV4Cleanup", "RivalsV3Cleanup"}) do
        local previous = _G[key]
        if type(previous) == "function" and not cleaned[previous] then
            cleaned[previous] = true
            local ok, err = pcall(previous)
            if not ok then warn("Error al limpiar la instancia anterior: " .. tostring(err)) end
        end
    end
end

local me = Players.LocalPlayer
if not me then return end
local camera = workspace.CurrentCamera

local active = true
local connections = {}
local highlights = {}
local selectedTarget = nil
local selectedRageTarget = nil
local rageTargetRevision = 0
local rageTargetMode = "NONE"
local testMode = false
local ui = {}
-- V4.4: state for UI-only features (not gameplay settings).
local v44 = {started = os.clock(), log = {}, catalog = {}, profiles = {}, logPage = 1,
    errorsOnly = false, sampleHistory = {}, sampleMin = nil, sampleMax = nil,
    totalFrames = 0, totalTime = 0, lastFps = nil, lastPing = "Ping: --", lastMemory = "Memory: --"}
local v45 = {safe = true, undo = {}, redo = {}, pingCount = 0, pingTotal = 0, alerts = {}}
local diagnostics = {entries = {}, errors = 0, last = "Iniciando Omega Hub V5.3"}
local function record(message, isError)
    local line = tostring(message):gsub("[%c]", " "):sub(1, 200)
    diagnostics.last = line
    if isError then diagnostics.errors = diagnostics.errors + 1 end
    if diagnostics.entries[#diagnostics.entries] ~= line then
        table.insert(diagnostics.entries, line)
        if #diagnostics.entries > 12 then table.remove(diagnostics.entries, 1) end
    end
    local ok, stamp = pcall(os.date, "%H:%M:%S")
    if not ok or type(stamp) ~= "string" then stamp = string.format("+%.0fs", os.clock() - v44.started) end
    local previous = v44.log[#v44.log]
    if previous and previous.message == line and previous.isError == (isError == true) then
        previous.count = previous.count + 1
        previous.time = stamp
    else
        table.insert(v44.log, {time = stamp, message = line, isError = isError == true, count = 1})
        if #v44.log > 100 then table.remove(v44.log, 1) end
    end
    if isError then warn("Omega Hub: " .. line) end
end
local function clearHighlights()
    for player, h in pairs(highlights) do
        h:Destroy()
        highlights[player] = nil
    end
end
local flyAttachment, flyVelocity
local cleanup
local stopFly
local resetRagebot
local requestRagebot
local rageStatusLabel
local v46 = {camera = nil, original = nil, last = nil}
local v47 = {}
local v48 = {cameraBusy = false}
-- Scoped factories keep the outer chunk below the Lua local-variable limit.
v48.v51 = {cleanups = {}, stopping = false, destroyed = false, replayOwner = false}
function v48.v51.stopReplay()
    if v48.v51.replay and v48.v51.replay.StopPlayback then v48.v51.replay.StopPlayback() end
    v48.v51.replayOwner = false
end
function v48.v51.stop(destroy)
    if v48.v51.stopping or (destroy and v48.v51.destroyed) then return end
    v48.v51.stopping = true
    for _, key in ipairs({"omega", "replay", "emotes", "appearance", "stabilization", "identity", "compatibility"}) do
        local module = v48.v51[key]
        local method = module and (destroy and module.Destroy or module.Stop)
        if method then
            local ok, err = pcall(method)
            if not ok then record("V5.1 " .. key .. " cleanup: " .. tostring(err), true) end
        end
    end
    if destroy then
        for i = #v48.v51.cleanups, 1, -1 do
            local ok, err = pcall(v48.v51.cleanups[i])
            if not ok then record("V5.1 partial cleanup: " .. tostring(err), true) end
        end
        clearTable(v48.v51.cleanups)
        v48.v51.destroyed = true
    end
    v48.v51.replayOwner, v48.v51.stopping = false, false
end
-- Keep the new coordinator in the existing runtime table: no extra outer local.
v48.v5 = {cleanups = {}, cameraOwner = nil, motionOwner = nil, stopping = false, destroyed = false}
function v48.v5.stop(destroy)
    v48.v51.stop(destroy)
    if v48.v5.stopping or (destroy and v48.v5.destroyed) then return end
    v48.v5.stopping = true
    for _, key in ipairs({"camera", "motion", "aim"}) do
        local module = v48.v5[key]
        local method = module and (destroy and module.Destroy or module.Stop)
        if method then
            local ok, err = pcall(method)
            if not ok then record("V5 " .. key .. " cleanup: " .. tostring(err), true) end
        end
    end
    if destroy then
        for i = #v48.v5.cleanups, 1, -1 do
            local ok, err = pcall(v48.v5.cleanups[i])
            if not ok then record("V5 partial cleanup: " .. tostring(err), true) end
        end
        clearTable(v48.v5.cleanups)
        v48.v5.destroyed = true
    end
    v48.v5.cameraOwner, v48.v5.motionOwner = nil, nil
    v48.v5.stopping = false
end
v48.v49 = {cleanups = {}, cameraOwner = nil, stopping = false, destroyed = false}
function v48.v49.stop(destroy)
    v48.v5.stop(destroy)
    if v48.v49.stopping or (destroy and v48.v49.destroyed) then return end
    v48.v49.stopping = true
    for _, key in ipairs({"camera", "motion", "aim"}) do
        local module = v48.v49[key]
        local method = module and (destroy and module.Destroy or module.Stop)
        if method then
            local ok, err = pcall(method)
            if not ok then record("V4.9 " .. key .. " cleanup: " .. tostring(err), true) end
        end
    end
    if destroy then
        for i = #v48.v49.cleanups, 1, -1 do
            local ok, err = pcall(v48.v49.cleanups[i])
            if not ok then record("V4.9 partial cleanup: " .. tostring(err), true) end
        end
        clearTable(v48.v49.cleanups)
        v48.v49.destroyed = true
    end
    v48.v49.cameraOwner = nil
    v48.v49.stopping = false
end
local gui

local settings = {
    Aimbot = false,
    Ragebot = false,
    ESP = false,
    TargetLock = false,
    Fly = false,
    NoClip = false,
    ["Aimbot V2"] = false,
    FlySpeed = 80,
    ZoomDistance = 12,
    CinemaSeconds = 12,
    CinemaAngle = 25,
    SceneBrightness = 2,
    SceneHour = 14,
    CCBr = 0,
    CCContrast = 0,
    CCSaturation = 0,
    InterfaceHz = 30,
    FontStyle = 1,
    FontScale = 100,
    HUDEditor = false,
    HUDShowFPS = true,
    HUDShowPing = true,
    HUDShowMemory = true,
    HUDShowSession = true,
    HUDFPSX = 12, HUDFPSY = 12,
    HUDPingX = 12, HUDPingY = 24,
    HUDMemoryX = 12, HUDMemoryY = 36,
    HUDSessionX = 12, HUDSessionY = 48,
    CrosshairPreset1 = "", CrosshairPreset2 = "", CrosshairPreset3 = "",
    RGBCrosshair = false,
    RGBSpeed = 100,
    InterfaceSound = false,
    SoundAsset = "", SoundVolume = 30,
    TabOrder = "Home,AIM,RAGE,ESP,MOVEMENT,WORLD,LEGIT,TELEPORTS,SPOOF,CONFIGS,PLAYER,Search,Favorites,Visuals,Main,Stats,Menu,Settings",
    LoadingScreen = true,
    UIAnimations = true,
    AnimationSpeed = 100,
    AutoDiagnostics = true,
    CustomCameraFOV = false,
    CameraFOV = 70,
    FOV = 500,
    Smoothness = 0.45,
    ShowFOV = true,
    FOVColor = 1,
    Crosshair = false,
    CrosshairSize = 10,
    CrosshairColor = 1,
    RGBMenu = false,
    MenuOpacity = 100,
    Theme = 1,
    MenuKey = "K",
    ManualKey = "F8",
    CloseKey = "End",
    PerformanceMode = false,
    Notifications = true,
    AutoSave = true,
    UIScale = 100,
    HUDEnabled = false,
    HUDCorner = 1,
    HUDScale = 100,
    CustomBackground = "12121B",
    CustomButton = "2B2B38",
    CustomAccent = "FF4160",
    Favorites = "",
    MenuWidth = 460,
    MenuHeight = 540,
    CompactMode = false,
    QuickAccess = true,
    CrosshairShape = 1,
    CrosshairThickness = 2,
    CrosshairGap = 3,
    CrosshairOpacity = 100,
    PerformanceAlerts = false,
    AlertFPS = 30,
    AlertPing = 150,
    Language = "EN"
}

-- Publish a rollback before UI construction so a partial initialization can be cleaned.
v48.rollback = function()
    if cleanup then return cleanup() end
    active = false
    v48.v49.stop(true)
    settings.CustomCameraFOV = false
    if v48.releaseInput then pcall(v48.releaseInput) end
    for _, module in pairs({v48.gameplay, v48.extras, v48.effects}) do
        if module and module.Destroy then pcall(module.Destroy) end
    end
    if v47.finish then pcall(v47.finish) end
    if v47.notificationSound then pcall(function() v47.notificationSound:Destroy() end); v47.notificationSound = nil end
    if v46.syncCamera then pcall(v46.syncCamera) end
    if v48.restoreCollisions then pcall(v48.restoreCollisions) end
    if stopFly then pcall(stopFly) end
    for _, conn in ipairs(connections) do pcall(function() conn:Disconnect() end) end
    clearTable(connections)
    clearHighlights()
    if gui then pcall(function() gui:Destroy() end) end
    if _G.OmegaHubV53ClientCleanup == v48.rollback then _G.OmegaHubV53ClientCleanup = nil end
    if _G.RivalsV4Cleanup == v48.rollback then _G.RivalsV4Cleanup = nil end
end
_G.OmegaHubV53ClientCleanup = v48.rollback
_G.RivalsV4Cleanup = v48.rollback

-- Client capability detection never sends test input or downloads remote code.
v48.windowFocused = true
v48.disabledInput = {}
v48.pendingReleases = {}
v48.exposed = {
    mouse1click = mouse1click, mouse1press = mouse1press, mouse1release = mouse1release,
    mouse2click = mouse2click, mouse2press = mouse2press, mouse2release = mouse2release,
    isrbxactive = isrbxactive, iswindowactive = iswindowactive,
    identifyexecutor = identifyexecutor, getexecutorname = getexecutorname
}
function v48.resolve(name)
    local value = v48.exposed[name]
    if type(value) == "function" then return value end
    value = _G[name]
    if type(value) == "function" then return value end
    return nil
end
function v48.cameraOwned()
    return v48.cameraBusy or v47.sceneBusy or v48.v49.cameraOwner ~= nil or v48.v5.cameraOwner ~= nil or v48.v51.replayOwner or false
end
function v48.automationBusy()
    return v48.cameraOwned() or os.clock() < (v48.rageBusyUntil or 0)
end
v48.syntheticMouseUntil = {}
function v48.syntheticMouseActive(name)
    return os.clock() < (v48.syntheticMouseUntil[name] or 0)
end
function v48.canInput()
    if not active or v45.safe or testMode then return false, "Modo seguro o pruebas activo" end
    if not v48.windowFocused then return false, "La ventana no tiene el foco" end
    if UIS:GetFocusedTextBox() then return false, "Entrada suspendida mientras escribes" end
    if v48.menuOpen and v48.menuOpen() then return false, "Oculta el menu con " .. settings.MenuKey end
    if v48.cameraOwned() then return false, "Otro modo esta controlando la camara" end
    local focused = v48.resolve("isrbxactive") or v48.resolve("iswindowactive")
    if focused then
        local ok, value = pcall(focused)
        if ok and value == false then return false, "Roblox no esta en primer plano" end
    end
    return true
end
function v48.releaseInput()
    local releases = v48.pendingReleases
    v48.pendingReleases = {}
    for token, fn in pairs(releases) do
        if not token.done then token.done = true; pcall(fn) end
    end
end
function v48.queueRelease(fn)
    local token = {done = false}
    v48.pendingReleases[token] = fn
    task.delay(0.04, function()
        if not token.done then
            token.done = true
            local ok, err = pcall(fn)
            if not ok and active then record("No se pudo liberar el boton: " .. tostring(err), true) end
        end
        v48.pendingReleases[token] = nil
    end)
end
function v48.click(buttonIndex)
    local allowed, reason = v48.canInput()
    if not allowed then return false, reason end
    local prefix = buttonIndex == 2 and "mouse2" or "mouse1"
    v48.syntheticMouseUntil[buttonIndex == 2 and "MouseButton2" or "MouseButton1"] = os.clock() + 0.12
    local click, press, release = v48.resolve(prefix .. "click"), v48.resolve(prefix .. "press"), v48.resolve(prefix .. "release")
    if click and not v48.disabledInput[prefix .. "click"] then
        local ok, result = pcall(click)
        if ok and result ~= false then return true, prefix .. "click: solicitud enviada" end
        v48.disabledInput[prefix .. "click"] = true
        return false, prefix .. "click fallo; se probara otra API en el siguiente intento"
    end
    if press and release and not v48.disabledInput[prefix .. "press"] then
        local ok, result = pcall(press)
        if ok and result ~= false then
            v48.queueRelease(release)
            return true, prefix .. "press/release: solicitud enviada"
        end
        pcall(release)
        v48.disabledInput[prefix .. "press"] = true
        return false, prefix .. "press fallo"
    end
    if not v48.disabledInput.VirtualInputManager then
        local ok, vim = pcall(function() return game:GetService("VirtualInputManager") end)
        if ok and vim then
            local position = UIS:GetMouseLocation()
            local index = buttonIndex == 2 and 1 or 0
            local sent, err = pcall(function()
                vim:SendMouseButtonEvent(position.X, position.Y, index, true, game, 0)
            end)
            if sent then
                v48.queueRelease(function() vim:SendMouseButtonEvent(position.X, position.Y, index, false, game, 0) end)
                return true, "VirtualInputManager: solicitud enviada"
            end
            pcall(function() vim:SendMouseButtonEvent(position.X, position.Y, index, false, game, 0) end)
            v48.disabledInput.VirtualInputManager = true
            v48.lastInputError = tostring(err)
        else v48.disabledInput.VirtualInputManager = true end
    end
    if buttonIndex ~= 2 then
        local tool = me.Character and me.Character:FindFirstChildOfClass("Tool")
        if tool and tool.Enabled then
            local ok, err = pcall(function() tool:Activate() end)
            if ok then
                v48.queueRelease(function() if tool.Parent then tool:Deactivate() end end)
                return true, "Tool:Activate; depende del sistema de armas"
            end
            return false, "Tool:Activate fallo: " .. tostring(err)
        end
    end
    return false, "No hay una API de entrada utilizable para este boton"
end
function v48.inputReport()
    local identify = v48.resolve("identifyexecutor") or v48.resolve("getexecutorname")
    local executor = "sin identificar"
    if identify then local ok, value = pcall(identify); if ok then executor = tostring(value):sub(1, 80) end end
    local function present(name) return v48.resolve(name) and not v48.disabledInput[name] and "expuesta, sin verificar" or "no disponible" end
    return "Entorno: " .. executor .. "\nClic izq.: " .. present("mouse1click") .. " | der.: " .. present("mouse2click")
        .. "\nJSON local: lectura " .. (type(readfile) == "function" and "expuesta" or "no")
        .. ", escritura " .. (type(writefile) == "function" and "expuesta" or "no")
        .. "\nDetectar una API no confirma que el juego acepte la accion."
end
table.insert(connections, UIS.WindowFocusReleased:Connect(function()
    v48.windowFocused = false
    v48.releaseInput()
end))
table.insert(connections, UIS.WindowFocused:Connect(function() v48.windowFocused = true end))

-- Solo se guardan preferencias visuales y atajos; nunca funciones de juego.
-- Preferencias visuales; persistencia JSON local opcional.
local preferenceKeys = {"CameraFOV", "FOV", "ShowFOV", "FOVColor", "Crosshair", "CrosshairSize", "CrosshairColor", "RGBMenu", "MenuOpacity", "Theme", "MenuKey", "ManualKey", "CloseKey", "PerformanceMode", "Notifications", "AutoSave", "UIScale", "HUDEnabled", "HUDCorner", "HUDScale", "CustomBackground", "CustomButton", "CustomAccent", "Favorites", "MenuWidth", "MenuHeight", "CompactMode", "QuickAccess", "CrosshairShape", "CrosshairThickness", "CrosshairGap", "CrosshairOpacity", "PerformanceAlerts", "AlertFPS", "AlertPing", "Language"}
-- Runtime scene activations are intentionally never serialized.
for _,key in ipairs({"ZoomDistance","CinemaSeconds","CinemaAngle","SceneBrightness","SceneHour","CCBr","CCContrast","CCSaturation","InterfaceHz","FontStyle","FontScale","HUDEditor","HUDShowFPS","HUDShowPing","HUDShowMemory","HUDShowSession","HUDFPSX","HUDFPSY","HUDPingX","HUDPingY","HUDMemoryX","HUDMemoryY","HUDSessionX","HUDSessionY","CrosshairPreset1","CrosshairPreset2","CrosshairPreset3","RGBCrosshair","RGBSpeed","InterfaceSound","SoundAsset","SoundVolume","TabOrder","LoadingScreen","UIAnimations","AnimationSpeed","AutoDiagnostics"}) do table.insert(preferenceKeys,key) end
local defaults = copyTable(settings)
function v47.normalizeOrder(value)
    local allowed, seen, list = {}, {}, {}
    for key in defaults.TabOrder:gmatch("[^,]+") do allowed[key] = true end
    if type(value) ~= "string" or #value > 150 then return defaults.TabOrder end
    for key in value:gmatch("[^,]+") do
        if not allowed[key] or seen[key] then return defaults.TabOrder end
        seen[key] = true; list[#list+1] = key
    end
    if #list == 8 then
        local add={}
        for key in defaults.TabOrder:gmatch("[^,]+") do if not seen[key] then add[#add+1]=key end end
        for i,key in ipairs(add) do table.insert(list,i+1,key) end
    end
    return #list == 18 and table.concat(list,",") or defaults.TabOrder
end
function v47.parsePreset(value)
    if type(value) ~= "string" or #value > 80 then return nil end
    local shape,size,thick,gap,opacity,color,rgb = value:match("^(%d+),(%d+),(%d+),(%d+),(%d+),(%d+),([01])$")
    if not shape then return nil end
    return {CrosshairShape=clamp(tonumber(shape),1,5),CrosshairSize=clamp(tonumber(size),4,24),CrosshairThickness=clamp(tonumber(thick),1,6),CrosshairGap=clamp(tonumber(gap),0,18),CrosshairOpacity=clamp(tonumber(opacity),10,100),CrosshairColor=clamp(tonumber(color),1,6),RGBCrosshair=rgb=="1"}
end
function v47.encodePreset(data)
    return string.format("%d,%d,%d,%d,%d,%d,%d",math.floor(data.CrosshairShape),math.floor(data.CrosshairSize),math.floor(data.CrosshairThickness),math.floor(data.CrosshairGap),math.floor(data.CrosshairOpacity),math.floor(data.CrosshairColor),data.RGBCrosshair and 1 or 0)
end
local prefsFile = "OmegaHubV53ClientPrefs.json"
local keyNames = {"MenuKey", "ManualKey", "CloseKey"}
local validKeys = {End = true, Home = true, Insert = true, Delete = true, PageUp = true, PageDown = true}
for i = 1, 12 do validKeys["F" .. i] = true end
for _, key in ipairs({"B", "G", "H", "J", "K", "L", "M", "N", "O", "P", "U", "V", "X", "Y", "Z"}) do validKeys[key] = true end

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

local function normalizedPreferences(source)
    local out = {}
    for _, key in ipairs(preferenceKeys) do
        local value
        if type(source) == "table" then value = source[key] end
        if type(value) ~= type(defaults[key]) or (type(value) == "number" and (value ~= value or math.abs(value) == math.huge)) then
            value = defaults[key]
        end
        out[key] = value
    end
    out.CameraFOV = clamp(math.floor(out.CameraFOV), 50, 130)
    out.FOV = clamp(out.FOV, 50, 700)
    out.FOVColor = clamp(math.floor(out.FOVColor), 1, 6)
    out.CrosshairColor = clamp(math.floor(out.CrosshairColor), 1, 6)
    out.CrosshairSize = clamp(out.CrosshairSize, 4, 24)
    out.MenuOpacity = clamp(out.MenuOpacity, 40, 100)
    out.Theme = clamp(math.floor(out.Theme), 1, #themes)
    out.UIScale = clamp(math.floor(out.UIScale), 70, 130)
    out.HUDScale = clamp(math.floor(out.HUDScale), 70, 150)
    out.HUDCorner = clamp(math.floor(out.HUDCorner), 1, 4)
    for _, key in ipairs({"CustomBackground", "CustomButton", "CustomAccent"}) do
        out[key] = normalizedHex(out[key], defaults[key])
    end
    out.Favorites = out.Favorites:sub(1, 4000)
    out.MenuWidth = clamp(math.floor(out.MenuWidth), 300, 760)
    out.MenuHeight = clamp(math.floor(out.MenuHeight), 320, 900)
    out.CrosshairShape = clamp(math.floor(out.CrosshairShape), 1, 5)
    out.CrosshairThickness = clamp(math.floor(out.CrosshairThickness), 1, 6)
    out.CrosshairGap = clamp(math.floor(out.CrosshairGap), 0, 18)
    out.CrosshairOpacity = clamp(math.floor(out.CrosshairOpacity), 10, 100)
    out.AlertFPS = clamp(math.floor(out.AlertFPS), 15, 120)
    out.AlertPing = clamp(math.floor(out.AlertPing), 50, 400)
    for key,range in pairs({ZoomDistance={1,50},CinemaSeconds={5,30},CinemaAngle={5,45},SceneBrightness={0,5},SceneHour={0,23},CCBr={-100,100},CCContrast={-100,100},CCSaturation={-100,100},InterfaceHz={5,60},FontStyle={1,4},FontScale={80,130},RGBSpeed={25,200},SoundVolume={0,100},AnimationSpeed={25,200}}) do
        out[key]=clamp(math.floor(out[key]),range[1],range[2])
    end
    for _,key in ipairs({"HUDFPSX","HUDFPSY","HUDPingX","HUDPingY","HUDMemoryX","HUDMemoryY","HUDSessionX","HUDSessionY"}) do out[key]=clamp(math.floor(out[key]),0,100) end
    for i=1,3 do
        local key="CrosshairPreset"..i
        local preset=v47.parsePreset(out[key]); out[key]=preset and v47.encodePreset(preset) or ""
    end
    if #out.SoundAsset>18 or not out.SoundAsset:match("^%d+$") then out.SoundAsset="" end
    out.TabOrder=v47.normalizeOrder(out.TabOrder)
    if out.Language ~= "ES" then out.Language = "EN" end
    local used = {}
    for _, key in ipairs(keyNames) do
        if not validKeys[out[key]] or used[out[key]] then
            -- Si el fichero tiene teclas invalidas/repetidas, restaura las tres.
            for _, k in ipairs(keyNames) do out[k] = defaults[k] end
            break
        end
        used[out[key]] = true
    end
    return out
end
-- Import session-only V5 snapshots once; a later V5.1 deletion stays deleted.
do
    if not _G.OmegaHubV53SnapshotsMigrated then
        for _, suffix in ipairs({"Backup", "Previous"}) do
            local target = "OmegaHubV53Client" .. suffix
            local original = _G["PrivateHubV51Client" .. suffix] or _G["PrivateHubV5Client" .. suffix]
            if type(_G[target]) ~= "table" and type(original) == "table" then
                _G[target] = normalizedPreferences(original)
            end
        end
        _G.OmegaHubV53SnapshotsMigrated = true
    end
end
local function applyPreferences(source)
    for key, value in pairs(normalizedPreferences(source)) do settings[key] = value end
end
local function loadPreferences()
    local source=_G.OmegaHubV53ClientPreferences
    if type(source)=="table" then applyPreferences(source); return end
    source=_G.PrivateHubV51ClientPreferences or _G.PrivateHubV5ClientPreferences or _G.PrivateHubV49ClientPreferences or _G.PrivateHubV48ClientPreferences or _G.PrivateHubV47CombinedPreferences or _G.PrivateHubV47VisualPreferences or _G.PrivateHubV46VisualPreferences or _G.RivalsV45Preferences or _G.RivalsV44Preferences or _G.RivalsV43Preferences or _G.RivalsV4Preferences
    if type(source)~="table" then source=_G.OmegaHubV53ClientBackup or _G.PrivateHubV51ClientBackup or _G.PrivateHubV5ClientBackup or _G.PrivateHubV49ClientBackup or _G.PrivateHubV48ClientBackup or _G.PrivateHubV47CombinedBackup or _G.PrivateHubV47VisualBackup end
    if type(readfile) == "function" then
        for _, filename in ipairs({prefsFile, "RivalsPrivateHubV51ClientPrefs.json", "RivalsPrivateHubV5ClientPrefs.json", "RivalsPrivateHubV49ClientPrefs.json", "RivalsPrivateHubV48ClientPrefs.json", "RivalsPrivateHubV47CombinedPrefs.json", "RivalsPrivateHubV45Prefs.json", "RivalsPrivateHubV44Prefs.json", "RivalsPrivateHubV43Prefs.json"}) do
            if filename == prefsFile or type(source) ~= "table" then
                local exists = true
                if type(isfile) == "function" then
                    local ok, result = pcall(isfile, filename)
                    exists = ok and result == true
                end
                if exists then
                    local ok, result = pcall(function() return HttpService:JSONDecode(readfile(filename)) end)
                    if ok and type(result) == "table" then
                        source = result
                        record("Preferencias JSON cargadas: " .. filename)
                        break
                    elseif type(isfile) == "function" then
                        record("JSON no valido: " .. filename, true)
                    end
                end
            end
        end
    end
    applyPreferences(source)
end
local function savePreferences()
    local saved = normalizedPreferences(settings)
    -- Keep the previous valid preference snapshot for session recovery.
    if type(_G.OmegaHubV53ClientPreferences)=="table" then
        _G.OmegaHubV53ClientPrevious=normalizedPreferences(_G.OmegaHubV53ClientPreferences)
    end
    _G.OmegaHubV53ClientPreferences = saved
    v44.lastSaved = copyTable(saved)
    if type(writefile) == "function" then
        local ok, err = pcall(function()
            assert(writefile(prefsFile, HttpService:JSONEncode(saved)) ~= false, "Escritura rechazada")
        end)
        if ok then
            record("Preferencias JSON guardadas")
            return "Preferencias guardadas en JSON y en esta sesion."
        end
        record("No se pudo guardar JSON: " .. tostring(err), true)
    end
    record("Preferencias guardadas en memoria")
    return "Preferencias guardadas en sesion; persistencia en disco no disponible."
end
loadPreferences()
v44.lastSaved = normalizedPreferences(settings)

-- NOCLIP: conservar y restaurar el estado original de las colisiones.

local savedCollisions = {}
local noclipCharacter = nil

local function restoreCollisions()
    for part, oldCanCollide in pairs(savedCollisions) do
        if part and part.Parent then
            pcall(function()
                part.CanCollide = oldCanCollide
            end)
        end
        savedCollisions[part] = nil
    end
    noclipCharacter = nil
end

v48.restoreCollisions = restoreCollisions

-- SISTEMA DE OBJETIVOS

local function validTarget(p)
    if not p or p == me or p.Parent ~= Players then return false end

    local c = p.Character
    if not c then return false end

    local h = c:FindFirstChildOfClass("Humanoid")
    local head = c:FindFirstChild("Head") or c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso") or c:FindFirstChild("HumanoidRootPart")

    return h ~= nil and h.Health > 0 and head ~= nil and head:IsA("BasePart")
end

local function nearestTarget()
    camera = workspace.CurrentCamera
    if not camera then return nil end

    local center = camera.ViewportSize / 2
    local best = nil
    local bestDistance = settings.FOV

    for _, p in ipairs(Players:GetPlayers()) do
        local head
        if validTarget(p) then
            if v48.extras then head = v48.extras.AimPart(p)
            else head = p.Character:FindFirstChild("Head") end
        end
        if head and (not v48.extras or v48.extras.AllowsTarget(p, head)) then
            local pos, visible = camera:WorldToViewportPoint(head.Position)

            if visible then
                local distance = (
                    Vector2.new(pos.X, pos.Y) - center
                ).Magnitude

                if distance < bestDistance then
                    best = p
                    bestDistance = distance
                end
            end
        end
    end

    return best
end

local function getTarget()
    if v48.v49.aim then return v48.v49.aim.GetTarget() end
    if settings.TargetLock then
        if not validTarget(selectedTarget) then return nil end
        local part
        if v48.extras then part = v48.extras.AimPart(selectedTarget)
        else part = selectedTarget.Character:FindFirstChild("Head") end
        if part and (not v48.extras or v48.extras.AllowsTarget(selectedTarget, part)) then return selectedTarget end
        return nil
    end

    return nearestTarget()
end

-- GUI

gui = Instance.new("ScreenGui")
gui.Name = "Omega Hub V5.3"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")
if settings.LoadingScreen then
    local overlay=Instance.new("TextLabel")
    overlay.Name="V47Loading"
    overlay.Size=UDim2.fromScale(1,1)
    overlay.BackgroundColor3=Color3.fromRGB(18,18,27)
    overlay.TextColor3=Color3.fromRGB(255,65,96)
    overlay.Text="OMEGA HUB  V5.3\nLoading interface..."
    overlay.Font=Enum.Font.GothamBold
    overlay.TextSize=22
    overlay.ZIndex=200
    overlay.Parent=gui
    v47.loading=overlay
end

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(460, 540)
frame.Position = UDim2.new(0.05, 0, 0.15, 0)
frame.BackgroundColor3 = theme().background
frame.Active = true
frame.ZIndex = 2
frame.Parent = gui

Instance.new("UICorner", frame).CornerRadius =
    UDim.new(0, 12)

local stroke = Instance.new("UIStroke")
stroke.Color = theme().accent
stroke.Thickness = 2
stroke.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -82, 0, 39)
title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1
title.Text = "OMEGA HUB  V5.3"
title.TextColor3 = theme().title
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextTruncate = Enum.TextTruncate.AtEnd
title.Active = true
title.ZIndex = 3
title.Parent = frame

-- Barra de pestanas y paginas desplazables.
local tabNames = {"Home", "AIM", "RAGE", "ESP", "MOVEMENT", "WORLD", "LEGIT", "TELEPORTS", "SPOOF", "CONFIGS", "PLAYER", "Search", "Favorites", "Visuals", "Main", "Stats", "Menu", "Settings"}
local pages,tabButtons = {},{}
local tabBar = Instance.new("ScrollingFrame")
tabBar.Name = "OmegaNavigation"
tabBar.Size = UDim2.new(0,98,1,-57)
tabBar.Position = UDim2.fromOffset(9,43)
tabBar.BackgroundTransparency = 1
tabBar.BorderSizePixel = 0
tabBar.ScrollBarThickness = 2
tabBar.ScrollBarImageColor3 = theme().accent
tabBar.ScrollingDirection = Enum.ScrollingDirection.Y
tabBar.CanvasSize = UDim2.fromOffset(0,0)
tabBar.AutomaticCanvasSize = Enum.AutomaticSize.Y
tabBar.ZIndex = 3
tabBar.Parent = frame
local tabLayout = Instance.new("UIListLayout")
tabLayout.Padding = UDim.new(0,3)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabBar
ui.railCaptions = {Home="Inicio", Main="Equipo", Visuals="Cosméticos", Stats="Rendimiento",
    Settings="Ajustes", Menu="Interfaz", Search="Buscar", Favorites="Favoritos"}

local selectedTab = "Home"
local function selectTab(name)
    if ui.closeDropdown then ui.closeDropdown() end
    if ui.cancelKeyCapture then ui.cancelKeyCapture() end
    selectedTab = name
    for _, key in ipairs(tabNames) do
        pages[key].Visible = key == name
        tabButtons[key].BackgroundColor3 = key == name
            and theme().on or theme().button
    end
    if v48.v51.omega and name~="LEGIT" then v48.v51.omega.EndTraining() end
    if v44.refreshLists and (name == "Search" or name == "Favorites") then v44.refreshLists() end
    if v45.refreshDashboard then v45.refreshDashboard() end
end

for index, name in ipairs(tabNames) do
    local page = Instance.new("ScrollingFrame")
    page.Name = name .. "Page"
    page.Size = UDim2.new(1, -123, 1, -59)
    page.Position = UDim2.fromOffset(115, 43)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 4
    page.ScrollBarImageColor3 = theme().accent
    page.ScrollingDirection = Enum.ScrollingDirection.Y
    page.CanvasSize = UDim2.fromOffset(0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.ZIndex = 3
    page.Visible = false
    page.Parent = frame
    pages[name] = page

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = page

    local tab = Instance.new("TextButton")
    tab.Name = name .. "Tab"
    tab.Size = UDim2.new(1, -5, 0, 23)
    tab.LayoutOrder = index
    tab.BackgroundColor3 = theme().button
    tab.TextColor3 = Color3.new(1, 1, 1)
    tab.Font = Enum.Font.GothamBold
    tab.TextSize = 10
    tab.Text = ui.railCaptions[name] or name
    tab.ZIndex = 4
    tab.Parent = tabBar
    Instance.new("UICorner", tab).CornerRadius = UDim.new(0, 7)
    tabButtons[name] = tab
    local thisTab = name
    table.insert(connections, tab.Activated:Connect(function()
        if active then selectTab(thisTab) end
    end))
end
selectTab("Home")
local container = pages.Main
local layoutOrder = 0
function v44.registerControl(label, control, page)
    local name = page.Name
    if name == "SearchPage" or name == "FavoritesPage" then return end
    local stable = label:gsub("^THEME:.*", "THEME")
    local id = name .. ":" .. stable
    table.insert(v44.catalog, {id = id, label = stable, page = name:sub(1,-5), control = control})
end

local buttons = {}
local normalButtons = {}
local themedParts = {}
local function themePart(part, property, role)
    part[property] = theme()[role]
    table.insert(themedParts, {part = part, property = property, role = role})
end
local function styleToggle(name)
    local b = buttons[name]
    if not b then return end
    b.Text = name .. (settings[name] and " : ON" or " : OFF")
    b.BackgroundColor3 = settings[name] and theme().on or theme().button
end

local function button(text, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -7, 0, 25)
    layoutOrder = layoutOrder + 1
    b.LayoutOrder = layoutOrder
    b.BackgroundColor3 = theme().button
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.TextTruncate = Enum.TextTruncate.None
    b.TextWrapped = true
    b.AutomaticSize = Enum.AutomaticSize.Y
    b.Text = text
    b.ZIndex = 4
    b.Parent = container

    Instance.new("UICorner", b).CornerRadius =
        UDim.new(0, 7)

    table.insert(connections,
        b.Activated:Connect(function()
            if active then
                local ok, err = pcall(callback, b)
                if not ok then record("UI: " .. tostring(err), true) end
            end
        end)
    )

    table.insert(normalButtons, b)
    v44.registerControl(text, b, container)
    return b
end

local function toggle(name)
    buttons[name] = button(name .. " : OFF", function(b)
        if testMode or v45.safe then
            if v44.notify then v44.notify(v45.safe and "Safe Mode: exit in Home first" or "Studio test mode active") end
            record("Modo seguro/pruebas: funciones de juego desactivadas")
            return
        end
        settings[name] = not settings[name]
        if name == "Fly" and settings.Fly then
            v48.v51.stopReplay()
            if v48.v5.camera then v48.v5.camera.StopCamera() end
            if v48.v5.motion then v48.v5.motion.CancelTransient("fly") end
            if v48.v49.camera then v48.v49.camera.StopCamera() end
            if v48.gameplay then v48.gameplay.StopCamera() end
            if v47.stopScene then v47.stopScene() end
            if v48.v49.motion then v48.v49.motion.CancelTransient("fly") end
        end
        if name == "ESP" and not settings.ESP then clearHighlights(); if v48.extras then v48.extras.ClearESP() end end

        if name == "NoClip" and not settings.NoClip then
            restoreCollisions()
        elseif name == "Fly" and not settings.Fly and stopFly then
            stopFly()
        elseif name == "Ragebot" and resetRagebot then
            resetRagebot()
        end

        styleToggle(name)
        record(name .. (settings[name] and " ON" or " OFF"))
        if v44.notify then v44.notify(name .. (settings[name] and " ON" or " OFF")) end
    end)
end

-- CIRCULO FOV (radio en pixeles)

local fovCircle = Instance.new("Frame")
fovCircle.Name = "FOVCircle"
fovCircle.Parent = gui
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.fromScale(0.5, 0.5)
fovCircle.Size = UDim2.fromOffset(settings.FOV * 2, settings.FOV * 2)
fovCircle.BackgroundTransparency = 1
fovCircle.BorderSizePixel = 0
fovCircle.Visible = settings.ShowFOV and not v45.safe
fovCircle.Active = false
fovCircle.ZIndex = 1

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = fovCircle

local fovStroke = Instance.new("UIStroke")
fovStroke.Color = Color3.fromRGB(255, 255, 255)
fovStroke.Thickness = 1.5
fovStroke.Transparency = 0.2
fovStroke.Parent = fovCircle

-- MINIMIZAR Y CERRAR MENU

-- Boton minimizar
local minimizar = Instance.new("TextButton")
minimizar.Name = "Minimizar"
minimizar.Parent = frame
minimizar.Size = UDim2.new(0, 30, 0, 25)
minimizar.Position = UDim2.new(1, -70, 0, 5)
minimizar.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
minimizar.TextColor3 = Color3.fromRGB(255, 255, 255)
minimizar.Text = "-"
minimizar.TextSize = 18
minimizar.ZIndex = 100

-- Boton cerrar
local cerrar = Instance.new("TextButton")
cerrar.Name = "Cerrar"
cerrar.Parent = frame
cerrar.Size = UDim2.new(0, 30, 0, 25)
cerrar.Position = UDim2.new(1, -35, 0, 5)
cerrar.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
cerrar.TextColor3 = Color3.fromRGB(255, 255, 255)
cerrar.Text = "X"
cerrar.TextSize = 18
cerrar.ZIndex = 100

-- Ocultar solo la ventana, no el ScreenGui ni el circulo.
Instance.new("UICorner", cerrar).CornerRadius = UDim.new(0,6)
Instance.new("UICorner", minimizar).CornerRadius = UDim.new(0,6)
cerrar.Font = Enum.Font.GothamBold
cerrar.TextSize = 14
minimizar.Position = UDim2.new(1,-73,0,7)
cerrar.Position = UDim2.new(1,-39,0,7)
themePart(minimizar,"BackgroundColor3","button")
table.insert(connections, minimizar.Activated:Connect(function()
    if active then
        if ui.closeDropdown then ui.closeDropdown() end
        if ui.cancelKeyCapture then ui.cancelKeyCapture() end
        frame.Visible = false
    end
end))

-- Atajos configurables: no se activan al escribir ni durante la captura.
table.insert(connections, UIS.InputBegan:Connect(function(input, processed)
    if not active or UIS:GetFocusedTextBox() then return end
    if ui.captureKey and input.UserInputType == Enum.UserInputType.Keyboard then
        ui.captureKey(input.KeyCode.Name)
        return
    end
    if processed then return end
    local key = input.KeyCode.Name
    if key == settings.MenuKey then
        if ui.closeDropdown then ui.closeDropdown() end
        if ui.cancelKeyCapture then ui.cancelKeyCapture() end
        frame.Visible = not frame.Visible
        if frame.Visible then
            v48.releaseInput()
            if v48.v49.motion then v48.v49.motion.CancelTransient("menu") end
            if v48.v5.motion then v48.v5.motion.CancelTransient("menu") end
        end
    elseif key == settings.ManualKey and requestRagebot and not testMode and not v45.safe then
        requestRagebot("manual")
    elseif key == settings.CloseKey and cleanup then
        cleanup()
    end
end))

-- Usar la misma limpieza para cerrar la interfaz y sus eventos.
table.insert(connections, cerrar.Activated:Connect(function()
    if cleanup then
        cleanup()
    end
end))

container = pages.AIM
toggle("Aimbot")
container = pages.ESP
toggle("ESP")
container = pages.AIM
toggle("TargetLock")
container = pages.MOVEMENT
toggle("Fly")
container = pages.AIM
toggle("Aimbot V2")
container = pages.MOVEMENT
toggle("NoClip")
container = pages.RAGE
toggle("Ragebot")

-- SELECTORES DESPLEGABLES INDEPENDIENTES
-- El selector original conserva la semantica de TARGET y TargetLock.
-- AUTO y NONE son estados distintos en Ragebot; CLEAR nunca activa AUTO.
local targetButton, rageTargetButton
local openedDropdown
local dropdowns = {}
local function closeDropdown()
    if not openedDropdown then return end
    local dd = openedDropdown
    openedDropdown = nil
    for _, conn in ipairs(dd.optionConnections) do conn:Disconnect() end
    clearTable(dd.optionConnections)
    for _, child in ipairs(dd.list:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    dd.list.Visible = false
end
ui.closeDropdown = closeDropdown

local function createDropdown(label, options, onSelect)
    local dd = {optionConnections = {}, options = options, onSelect = onSelect}
    local function open()
        if openedDropdown == dd then closeDropdown(); return end
        closeDropdown()
        local items = dd.options()
        openedDropdown = dd
        dd.list.Size = UDim2.new(1, -7, 0, math.min(190, #items * 31 + 4))
        dd.list.Visible = true
        dd.list.CanvasPosition = Vector2.zero
        for i, option in ipairs(items) do
            local choice = option
            local item = Instance.new("TextButton")
            item.Size = UDim2.new(1, -5, 0, 27)
            item.LayoutOrder = i
            item.BackgroundColor3 = theme().button
            item.TextColor3 = Color3.new(1, 1, 1)
            item.Font = Enum.Font.Gotham
            item.TextSize = 12
            item.TextTruncate = Enum.TextTruncate.AtEnd
            item.Text = choice.label
            item.ZIndex = 5
            item.Parent = dd.list
            Instance.new("UICorner", item).CornerRadius = UDim.new(0, 5)
            table.insert(dd.optionConnections, item.Activated:Connect(function()
                if not active or openedDropdown ~= dd then return end
                closeDropdown()
                local ok, err = pcall(dd.onSelect, choice)
                if not ok then record("Selector: " .. tostring(err), true) end
            end))
        end
    end
    dd.control = button(label, open)
    dd.control.TextTruncate = Enum.TextTruncate.AtEnd
    local list = Instance.new("ScrollingFrame")
    list.Name = "PlayerDropdown"
    layoutOrder = layoutOrder + 1
    list.LayoutOrder = layoutOrder
    list.Size = UDim2.new(1, -7, 0, 100)
    list.CanvasSize = UDim2.fromOffset(0, 0)
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.ScrollingDirection = Enum.ScrollingDirection.Y
    list.BackgroundColor3 = theme().holder
    list.ScrollBarImageColor3 = theme().accent
    list.ScrollBarThickness = 5
    list.BorderSizePixel = 0
    list.ZIndex = 5
    list.Visible = false
    list.Parent = container
    Instance.new("UICorner", list).CornerRadius = UDim.new(0, 7)
    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 4)
    layout.Parent = list
    dd.list = list
    table.insert(dropdowns, dd)
    return dd.control
end

local function playerOptions(includeNone)
    local options = {{label = "AUTO", mode = "AUTO"}}
    if includeNone then table.insert(options, 1, {label = "NONE", mode = "NONE"}) end
    local list = Players:GetPlayers()
    table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
    for _, p in ipairs(list) do
        if p ~= me then
            table.insert(options, {label = p.DisplayName .. " (@" .. p.Name .. ")", player = p, mode = "PLAYER"})
        end
    end
    return options
end

local function setOriginalTarget(player)
    if player and (player.Parent ~= Players or player == me) then
        record("TARGET: jugador no disponible")
        return
    end
    selectedTarget = player
    settings.TargetLock = player ~= nil and not testMode and not v45.safe
    targetButton.Text = player and ("TARGET: " .. player.DisplayName) or "TARGET: AUTO"
    styleToggle("TargetLock")
end

container = pages.AIM
targetButton = createDropdown("TARGET: AUTO", function() return playerOptions(false) end, function(choice)
    setOriginalTarget(choice.player)
end)
button("CLEAR TARGET", function()
    closeDropdown()
    setOriginalTarget(nil)
end)

local function setRageTarget(player, mode)
    mode = mode or (player and "PLAYER" or "NONE")
    if player and (player.Parent ~= Players or player == me) then
        record("RAGEBOT TARGET: jugador no disponible")
        return
    end
    if mode ~= "PLAYER" then player = nil end
    local changed = selectedRageTarget ~= player or rageTargetMode ~= mode
    selectedRageTarget = player
    rageTargetMode = mode
    if changed then rageTargetRevision = rageTargetRevision + 1 end
    rageTargetButton.Text = player and ("RAGEBOT TARGET: " .. player.Name) or ("RAGEBOT TARGET: " .. mode)
    if changed and resetRagebot then resetRagebot() end
end

container = pages.RAGE
rageTargetButton = createDropdown("RAGEBOT TARGET: NONE", function() return playerOptions(true) end, function(choice)
    setRageTarget(choice.player, choice.mode)
end)
button("CLEAR RAGEBOT TARGET", function()
    closeDropdown()
    setRageTarget(nil, "NONE")
end)

table.insert(connections, Players.PlayerRemoving:Connect(function(player)
    closeDropdown()
    if player == selectedRageTarget then
        setRageTarget(nil, "NONE")
        record("Ragebot: objetivo salio; seleccion borrada")
    end
    if player == selectedTarget then setOriginalTarget(nil); record("TARGET: jugador salio; selector restablecido a AUTO") end
    if highlights[player] then
        highlights[player]:Destroy()
        highlights[player] = nil
    end
end))
table.insert(connections, Players.PlayerAdded:Connect(closeDropdown))

local speedButton
container = pages.MOVEMENT

speedButton = button("FLY SPEED: 80", function()
    settings.FlySpeed = settings.FlySpeed + 20

    if settings.FlySpeed > 300 then
        settings.FlySpeed = 20
    end

    speedButton.Text =
        "FLY SPEED: " .. settings.FlySpeed
end)

-- VISUALS, STATS, MENU Y SETTINGS

local palette = {
    {"White", Color3.fromRGB(255, 255, 255)},
    {"Red", Color3.fromRGB(255, 65, 95)},
    {"Green", Color3.fromRGB(85, 235, 135)},
    {"Blue", Color3.fromRGB(85, 165, 255)},
    {"Purple", Color3.fromRGB(185, 110, 255)},
    {"Yellow", Color3.fromRGB(255, 220, 90)}
}
local crosshair = Instance.new("Frame")
crosshair.Name = "Crosshair"
crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
crosshair.Position = UDim2.fromScale(0.5, 0.5)
crosshair.Size = UDim2.fromOffset(0, 0)
crosshair.BackgroundTransparency = 1
crosshair.ZIndex = 1
crosshair.Parent = gui

local crossLines = {}
for i = 1, 4 do
    local line = Instance.new("Frame")
    line.BorderSizePixel = 0
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.ZIndex = 1
    line.Parent = crosshair
    crossLines[i] = line
end

-- A camera setting only: no continuous overrides of the experience's camera.
function v46.syncCamera()
    local current = workspace.CurrentCamera
    local enabled = settings.CustomCameraFOV and active and not v45.safe and not testMode
    if v46.camera and (not enabled or current ~= v46.camera) then
        local old, original, last = v46.camera, v46.original, v46.last
        pcall(function() if last and old.FieldOfView == last then old.FieldOfView = original end end)
        v46.camera, v46.original, v46.last = nil, nil, nil
    end
    if not enabled or not current then return end
    if v46.camera ~= current then
        v46.camera, v46.original = current, current.FieldOfView
    end
    local value = settings.CameraFOV
    if v46.last ~= value then
        local ok, err = pcall(function() current.FieldOfView = value end)
        if ok then v46.last = value else record("Camera FOV: " .. tostring(err), true) end
    end
end
local function applyVisuals()
    v46.syncCamera()
    fovCircle.Visible = settings.ShowFOV and not v45.safe
    fovCircle.Size = UDim2.fromOffset(settings.FOV * 2, settings.FOV * 2)
    fovStroke.Color = palette[settings.FOVColor][2]
    crosshair.Visible = settings.Crosshair and not v45.safe
    local length = settings.CrosshairSize
    local offset = length / 2 + settings.CrosshairGap
    for i, line in ipairs(crossLines) do
        line.BackgroundColor3 = palette[settings.CrosshairColor][2]
        line.BackgroundTransparency = 1 - settings.CrosshairOpacity / 100
        line.Visible = settings.CrosshairShape == 1 or (settings.CrosshairShape == 4 and i ~= 3)
        if i <= 2 then
            line.Size = UDim2.fromOffset(length, settings.CrosshairThickness)
            line.Position = UDim2.fromOffset(i == 1 and -offset or offset, 0)
        else
            line.Size = UDim2.fromOffset(settings.CrosshairThickness, length)
            line.Position = UDim2.fromOffset(0, i == 3 and -offset or offset)
        end
    end
    if v45.applyCrosshair then v45.applyCrosshair() end
    if v47.applyScene then v47.applyScene() end
    frame.BackgroundTransparency = 1 - settings.MenuOpacity / 100
    if not settings.RGBMenu or settings.PerformanceMode then stroke.Color = theme().accent end
end

local refreshers = {}
local function refreshControls()
    applyVisuals()
    for _, refresh in ipairs(refreshers) do refresh() end
    if v45.observe then v45.observe(false) end
end
local function applyTheme()
    local colors = theme()
    frame.BackgroundColor3 = colors.background
    title.TextColor3 = colors.title
    if not settings.RGBMenu or settings.PerformanceMode then stroke.Color = colors.accent end
    for _, b in ipairs(normalButtons) do b.BackgroundColor3 = colors.button end
    tabBar.ScrollBarImageColor3 = colors.accent
    for _, name in ipairs(tabNames) do
        tabButtons[name].BackgroundColor3 = name == selectedTab and colors.on or colors.button
        pages[name].ScrollBarImageColor3 = colors.accent
    end
    for _, binding in ipairs(themedParts) do binding.part[binding.property] = colors[binding.role] end
    for _, dd in ipairs(dropdowns) do
        dd.list.BackgroundColor3 = colors.holder
        dd.list.ScrollBarImageColor3 = colors.accent
    end
    for name in pairs(buttons) do styleToggle(name) end
    refreshControls()
end

local function info(text, height)
    local label = Instance.new("TextLabel")
    layoutOrder = layoutOrder + 1
    label.LayoutOrder = layoutOrder
    label.Size = UDim2.new(1, -7, 0, height or 34)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(205, 205, 220)
    label.Font = Enum.Font.Gotham
    label.TextSize = 13
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Text = text
    label.ZIndex = 4
    label.TextSize = 12
    label.AutomaticSize = Enum.AutomaticSize.Y
    if height and height <= 34 and #text>0 and text==text:upper() then
        label.Font=Enum.Font.GothamBold
        label.TextSize=11
        themePart(label,"TextColor3","title")
    end
    label.Parent = container
    return label
end

container = pages.RAGE
rageStatusLabel = info("Ragebot: OFF. Equipa Knife manualmente.", 55)
local rageHelp = info("", 88)
table.insert(refreshers, function()
    rageHelp.Text = "Ragebot: elige jugador o AUTO. NONE no ataca. Oculta el menu con " .. settings.MenuKey .. ". " .. settings.ManualKey .. ": manual. Equipa Knife. Ronda automatica: heuristica."
end)

local function visualToggle(key, label)
    local control
    local function refresh()
        control.Text = label .. (settings[key] and " : ON" or " : OFF")
        control.BackgroundColor3 = settings[key]
            and theme().on or theme().button
    end
    control = button(label, function()
        settings[key] = not settings[key]
        refreshControls()
        if v44.notify then v44.notify(label .. (settings[key] and " ON" or " OFF")) end
        -- Persist the explicit decision to turn autosave off once; later changes stay manual.
        if key == "AutoSave" and not settings.AutoSave then savePreferences() end
    end)
    table.insert(refreshers, refresh)
    return control
end

local function colorButton(key, label)
    local control
    control = button(label, function()
        settings[key] = settings[key] % #palette + 1
        refreshControls()
    end)
    table.insert(refreshers, function()
        control.Text = label .. ": " .. palette[settings[key]][1]
        control.TextColor3 = palette[settings[key]][2]
    end)
end

-- Controles deslizantes: raton o toque, con un solo arrastre activo.
local activeSlider = nil
local sliderTouch = nil
local function slider(key, label, minValue, maxValue, step, suffix)
    local holder = Instance.new("Frame")
    layoutOrder = layoutOrder + 1
    holder.LayoutOrder = layoutOrder
    holder.Size = UDim2.new(1, -7, 0, 46)
    themePart(holder, "BackgroundColor3", "holder")
    holder.ZIndex = 4
    holder.Parent = container
    v44.registerControl(label, holder, container)
    Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 7)

    local valueLabel = Instance.new("TextLabel")
    valueLabel.Size = UDim2.new(1, -20, 0, 25)
    valueLabel.Position = UDim2.fromOffset(10, 3)
    valueLabel.BackgroundTransparency = 1
    valueLabel.TextColor3 = Color3.new(1, 1, 1)
    valueLabel.Font = Enum.Font.GothamBold
    valueLabel.TextSize = 11
    valueLabel.TextTruncate=Enum.TextTruncate.AtEnd
    valueLabel.TextXAlignment = Enum.TextXAlignment.Left
    valueLabel.ZIndex = 5
    valueLabel.Parent = holder

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, -24, 0, 20)
    hit.Position = UDim2.fromOffset(12, 24)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.AutoButtonColor = false
    hit.ZIndex = 5
    hit.Parent = holder

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, 0, 0, 6)
    track.Position = UDim2.new(0, 0, 0.5, -3)
    themePart(track, "BackgroundColor3", "track")
    track.BorderSizePixel = 0
    track.ZIndex = 6
    track.Parent = hit
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    themePart(fill, "BackgroundColor3", "accent")
    fill.BorderSizePixel = 0
    fill.ZIndex = 7
    fill.Parent = track
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(14, 14)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    knob.ZIndex = 8
    knob.Parent = track
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function refresh()
        local alpha = clamp((settings[key] - minValue) / (maxValue - minValue), 0, 1)
        fill.Size = UDim2.fromScale(alpha, 1)
        knob.Position = UDim2.fromScale(alpha, 0.5)
        local displayLabel = v45.sliderLabel and v45.sliderLabel(label) or label
        valueLabel.Text = displayLabel .. ": " .. tostring(settings[key]) .. (suffix or "")
    end
    table.insert(refreshers, refresh)

    local function setFromX(x)
        local width = track.AbsoluteSize.X
        if width <= 0 then return end
        local alpha = clamp((x - track.AbsolutePosition.X) / width, 0, 1)
        local value = minValue + math.floor(alpha * (maxValue - minValue) / step + 0.5) * step
        settings[key] = clamp(value, minValue, maxValue)
        refreshControls()
    end

    table.insert(connections, hit.InputBegan:Connect(function(input)
        if not active then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            activeSlider = setFromX
            sliderTouch = input.UserInputType == Enum.UserInputType.Touch and input or nil
            setFromX(input.Position.X)
        end
    end))
end

table.insert(connections, UIS.InputChanged:Connect(function(input)
    if not active or not activeSlider then return end
    if (sliderTouch and input == sliderTouch) or (not sliderTouch and input.UserInputType == Enum.UserInputType.MouseMovement) then
        activeSlider(input.Position.X)
    end
end))
table.insert(connections, UIS.InputEnded:Connect(function(input)
    if (sliderTouch and input == sliderTouch) or (not sliderTouch and input.UserInputType == Enum.UserInputType.MouseButton1) then
        activeSlider = nil
        sliderTouch = nil
    end
end))

container = pages.Main
container = pages.LEGIT
info("CAMERA SETTINGS", 24)
info("Native camera settings for your own Roblox experience. Camera scripts may override the value.", 65)
buttons.CustomCameraFOV = button("Custom Camera FOV : OFF", function()
    if not active or v45.safe or testMode then
        record("Camera: exit Safe Mode and Test Mode first")
        if v44.notify then v44.notify("Camera: exit Safe Mode first") end
        return
    end
    settings.CustomCameraFOV = not settings.CustomCameraFOV
    styleToggle("CustomCameraFOV")
    v46.syncCamera()
end)
local function refreshCameraButton()
    local control = buttons.CustomCameraFOV
    control.Text = "Custom Camera FOV : " .. (settings.CustomCameraFOV and "ON" or "OFF")
end
table.insert(refreshers, refreshCameraButton)
slider("CameraFOV", "Camera FOV value", 50, 130, 1, " deg")
button("RESET CAMERA FOV", function()
    settings.CustomCameraFOV = false
    settings.CameraFOV = defaults.CameraFOV
    styleToggle("CustomCameraFOV")
    refreshControls()
end)
table.insert(connections, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if active then v46.syncCamera() end
end))
container = pages.Visuals
container = pages.AIM
visualToggle("ShowFOV", "Show FOV")
slider("FOV", "FOV radius", 50, 700, 25, " px")
colorButton("FOVColor", "FOV Color")
container = pages.LEGIT
visualToggle("Crosshair", "Crosshair")
slider("CrosshairSize", "Crosshair size", 4, 24, 2, " px")
colorButton("CrosshairColor", "Crosshair Color")

container = pages.Stats
info("PERFORMANCE", 24)
local fpsLabel = info("FPS: --", 38)
local pingLabel = info("Ping: --", 38)
info("FPS: promedio local de renderizado. Ping: estadistica de red si Roblox la facilita.", 64)
info("DIAGNOSTICS", 24)
local diagLabel = info("Estado: iniciando", 88)
local logLabel = info("Sin eventos", 170)
local function refreshDiagnostics()
    local enabled = 0
    for name in pairs(buttons) do if settings[name] then enabled = enabled + 1 end end
    local disk = type(readfile) == "function" and type(writefile) == "function"
    diagLabel.Text = string.format("Funciones activas: %d | Errores: %d\nConexiones: %d | JSON: %s\nModo de pruebas: %s | Ragebot: %s", enabled, diagnostics.errors, #connections, disk and "API disponible" or "no disponible", testMode and "ON" or "OFF", rageTargetMode)
    local entries = {}
    for i = #v44.log, 1, -1 do
        local item = v44.log[i]
        if not v44.errorsOnly or item.isError then
            table.insert(entries, string.format("%s [%s] %s%s", item.time, item.isError and "ERR" or "INFO", item.message, item.count > 1 and (" x" .. item.count) or ""))
        end
    end
    local pageCount = math.max(1, math.ceil(#entries / 8))
    v44.logPage = clamp(v44.logPage, 1, pageCount)
    local lines = {string.format("LOG %d/%d | %d eventos | %s", v44.logPage, pageCount, #entries, v44.errorsOnly and "ERR" or "ALL")}
    for i = (v44.logPage-1)*8+1, math.min(v44.logPage*8, #entries) do table.insert(lines, entries[i]) end
    logLabel.Text = table.concat(lines, "\n")
    logLabel.Size = UDim2.new(1, -7, 0, math.max(48, #lines * 64))
end
button("REFRESH DIAGNOSTICS", refreshDiagnostics)
button("CLEAR LOG", function()
    clearTable(diagnostics.entries)
    clearTable(v44.log)
    v44.logPage = 1
    diagnostics.errors = 0
    diagnostics.last = "Log borrado"
    refreshDiagnostics()
end)

button("LOG: OLDER", function() v44.logPage = v44.logPage + 1; refreshDiagnostics() end)
button("LOG: NEWER", function() v44.logPage = math.max(1, v44.logPage - 1); refreshDiagnostics() end)
button("LOG: ALL / ERRORS", function() v44.errorsOnly = not v44.errorsOnly; v44.logPage = 1; refreshDiagnostics() end)
local fpsFrames, fpsElapsed, statElapsed, rgbElapsed, rgbUpdate = 0, 0, 0, 0, 0
local function readPing()
    local ok, value = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    if ok and type(value) == "number" and value >= 0 then
        return string.format("Ping: %.0f ms", value)
    end
    return "Ping: no disponible"
end

table.insert(connections, RunService.RenderStepped:Connect(function(dt)
    if not active then return end
    fpsFrames = fpsFrames + 1
    fpsElapsed = fpsElapsed + dt
    statElapsed = statElapsed + dt
    if fpsElapsed >= 0.5 then
        local fps = fpsFrames / fpsElapsed
        v44.lastFps = fps
        v44.totalFrames = v44.totalFrames + fpsFrames
        v44.totalTime = v44.totalTime + fpsElapsed
        v44.sampleMin = math.min(v44.sampleMin or fps, fps)
        v44.sampleMax = math.max(v44.sampleMax or fps, fps)
        table.insert(v44.sampleHistory, fps)
        if #v44.sampleHistory > 48 then table.remove(v44.sampleHistory, 1) end
        fpsElapsed, fpsFrames = 0, 0
        if frame.Visible and selectedTab == "Stats" and not settings.PerformanceMode then
            fpsLabel.Text = string.format("FPS: %.0f", fps)
            if v44.drawGraph then v44.drawGraph() end
        end
    end
    if statElapsed >= (settings.PerformanceMode and 2 or 1) then
        statElapsed = 0
        -- Una muestra de red por intervalo para el informe y las alertas.
        if active then
            v44.lastPing = readPing()
            local ok, memory = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
            v44.lastMemory = ok and type(memory) == "number" and string.format("Memory: %.0f MB", memory) or "Memory: no disponible"
        end
        if frame.Visible and selectedTab == "Stats" then
            if v44.lastFps then fpsLabel.Text = string.format("FPS: %.0f", v44.lastFps) end
            pingLabel.Text = v44.lastPing
            refreshDiagnostics()
            if v44.drawGraph then v44.drawGraph() end
        end
        if v44.refreshHUD then v44.refreshHUD() end
        if v44.autoSave then v44.autoSave() end
        if v45.tick then v45.tick() end
        if v47.sample then v47.sample() end
    end
    if settings.RGBMenu and not settings.PerformanceMode and frame.Visible then
        rgbElapsed = (rgbElapsed + dt * 0.2) % 1
        rgbUpdate = rgbUpdate + dt
        if rgbUpdate >= 1/settings.InterfaceHz then
            rgbUpdate = 0
            stroke.Color = Color3.fromHSV(rgbElapsed, 0.85, 1)
        end
    end
    if v47.animate then v47.animate(dt) end
end))

container = pages.Menu
visualToggle("RGBMenu", "RGB Border")
slider("MenuOpacity", "Menu opacity", 40, 100, 5, "%")
local themeButton = button("THEME: " .. theme().name, function()
    settings.Theme = settings.Theme % #themes + 1
    applyTheme()
end)
table.insert(refreshers, function() themeButton.Text = "THEME: " .. theme().name end)
local menuHelp = info("", 60)
table.insert(refreshers, function()
    menuHelp.Text = settings.MenuKey .. ": mostrar/ocultar menu. " .. settings.CloseKey .. ": cerrar completamente. " .. settings.ManualKey .. ": Ragebot manual (si esta activado)."
end)
button("MINIMIZE", function()
    closeDropdown()
    if ui.cancelKeyCapture then ui.cancelKeyCapture() end
    frame.Visible = false
end)

container = pages.Settings
local statusLabel
button("SAVE VISUAL SETTINGS", function()
    statusLabel.Text = savePreferences()
end)
local function disableGameFunctions()
    for name in pairs(buttons) do
        settings[name] = false
        styleToggle(name)
    end
    if v46.syncCamera then v46.syncCamera() end
    if v47.stopScene then v47.stopScene() end
    v48.v49.stop(false)
    for _, module in pairs({v48.gameplay, v48.extras, v48.effects}) do
        if module and module.Stop then local ok, err = pcall(module.Stop); if not ok then record("Stop: " .. tostring(err), true) end end
    end
    v48.releaseInput()
    closeDropdown()
    setOriginalTarget(nil)
    setRageTarget(nil, "NONE")
    if resetRagebot then resetRagebot() end
    restoreCollisions()
    if stopFly then stopFly() end
    clearHighlights()
end
button("RESET SETTINGS", function()
    if ui.cancelKeyCapture then ui.cancelKeyCapture() end
    disableGameFunctions()
    testMode = false
    if ui.resetTestStatus then ui.resetTestStatus() end
    for key, value in pairs(defaults) do settings[key] = value end
    speedButton.Text = "FLY SPEED: " .. settings.FlySpeed
    -- Sobrescribir JSON con valores iniciales impide recuperar datos antiguos.
    statusLabel.Text = "Configuracion inicial restaurada. " .. savePreferences()
    applyTheme()
end)
button("CLOSE EVERYTHING", function() if cleanup then cleanup() end end)
statusLabel = info("Guarda preferencias visuales y atajos; nunca activa funciones de juego al cargar. JSON depende de la API local disponible.", 90)

info("KEYBINDS", 26)
local keyControls = {}
local capturedKey = nil
local keyStatus = nil
local keyLabels = {MenuKey = "TOGGLE MENU", ManualKey = "RAGEBOT MANUAL", CloseKey = "CLOSE EVERYTHING"}
local function refreshKeyControls()
    for _, key in ipairs(keyNames) do
        local control = keyControls[key]
        if control then
            control.Text = keyLabels[key] .. ": " .. (capturedKey == key and "PRESS KEY..." or settings[key])
            control.BackgroundColor3 = capturedKey == key and theme().on or theme().button
        end
    end
end
ui.cancelKeyCapture = function()
    capturedKey = nil
    ui.captureKey = nil
    refreshKeyControls()
end
for _, key in ipairs(keyNames) do
    local thisKey = key
    keyControls[thisKey] = button(keyLabels[thisKey], function()
        capturedKey = thisKey
        keyStatus.Text = "Pulsa una tecla permitida. Escape cancela."
        ui.captureKey = function(name)
            if name == "Escape" then
                ui.cancelKeyCapture()
                keyStatus.Text = "Cambio cancelado."
                return
            end
            if not validKeys[name] then
                keyStatus.Text = "Tecla no permitida. Usa F1-F12, teclas de navegacion o letras libres."
                return
            end
            for _, other in ipairs(keyNames) do
                if other ~= thisKey and settings[other] == name then
                    keyStatus.Text = "Tecla ya asignada a " .. keyLabels[other] .. "."
                    return
                end
            end
            settings[thisKey] = name
            ui.cancelKeyCapture()
            keyStatus.Text = "Atajo cambiado. Auto Save o Save Visual Settings conserva los cambios."
            refreshControls()
            record("Atajo actualizado: " .. thisKey .. " = " .. name)
        end
        refreshKeyControls()
    end)
end
button("RESET KEYBINDS", function()
    ui.cancelKeyCapture()
    for _, key in ipairs(keyNames) do settings[key] = defaults[key] end
    keyStatus.Text = "Atajos originales restaurados."
    refreshControls()
end)
keyStatus = info("Selecciona un atajo para cambiarlo. Guardar conserva los cambios.", 65)
table.insert(refreshers, refreshKeyControls)

-- Modo de prueba sin teletransporte, clics ni acciones de combate.
-- Solo se permite activar en Roblox Studio; nunca se persiste.
info("TEST MODE (STUDIO ONLY)", 26)
local testStatus
local testButton
local function refreshTest()
    testButton.Text = "TEST MODE: " .. (testMode and "ON" or "OFF")
    testButton.BackgroundColor3 = testMode and theme().on or theme().button
end
testButton = button("TEST MODE: OFF", function()
    if not RunService:IsStudio() then
        testStatus.Text = "Solo disponible en Roblox Studio. No ejecuta pruebas en partidas publicas o privadas de RIVALS."
        record("Test Mode no disponible fuera de Studio")
        return
    end
    testMode = not testMode
    -- Tanto al entrar como al salir, deja todas las funciones apagadas.
    disableGameFunctions()
    refreshControls()
    refreshTest()
    testStatus.Text = testMode and "Modo seguro: funciones de juego apagadas. Puedes probar la interfaz." or "Modo de pruebas desactivado."
end)
table.insert(refreshers, refreshTest)
button("RUN UI SELF-TEST", function()
    if not testMode or not RunService:IsStudio() then
        testStatus.Text = "Activa TEST MODE en Studio primero."
        return
    end
    local passed, total, failures = 0, 0, {}
    local function check(name, fn)
        total = total + 1
        local ok, result = pcall(fn)
        if ok and result then passed = passed + 1 else table.insert(failures, name) end
    end
    check("Pestanas", function()
        for _, name in ipairs(tabNames) do if not pages[name] or not tabButtons[name] then return false end end
        return true
    end)
    check("Selectores separados", function()
        return targetButton ~= rageTargetButton and targetButton.Parent ~= nil and rageTargetButton.Parent ~= nil
    end)
    check("Sin acciones de juego", function()
        -- Los selectores pueden probarse, pero no se activa ninguna funcion.
        for name in pairs(buttons) do if settings[name] then return false end end
        return testMode and RunService:IsStudio()
    end)
    check("Preferencias false", function()
        return normalizedPreferences({ShowFOV = false}).ShowFOV == false
    end)
    check("Limites y campos", function()
        local normalized = normalizedPreferences({FOV = 9999, Theme = 99, Aimbot = true})
        return normalized.FOV == 700 and normalized.Theme == #themes and normalized.Aimbot == nil
    end)
    check("Atajos unicos", function()
        local seen = {}
        for _, key in ipairs(keyNames) do
            if not validKeys[settings[key]] or seen[settings[key]] then return false end
            seen[settings[key]] = true
        end
        return true
    end)
    check("JSON round trip", function()
        local expected = normalizedPreferences(settings)
        local actual = HttpService:JSONDecode(HttpService:JSONEncode(expected))
        for k, v in pairs(expected) do if actual[k] ~= v then return false end end
        return true
    end)
    testStatus.Text = string.format("UI self-test: %d/%d OK. %s", passed, total, #failures == 0 and "No prueba combate ni Xeno." or table.concat(failures, ", "))
    record(testStatus.Text, passed ~= total)
end)
testStatus = info("Prueba de interfaz y configuracion en Studio. No prueba la API de RIVALS ni del executor.", 88)
ui.resetTestStatus = function()
    testStatus.Text = "Prueba de interfaz y configuracion en Studio. No prueba la API de RIVALS ni del executor."
end
-- V4.4: UI extensions. Use a scoped block to stay within Lua's local-variable limit.
do
    local function connect(signal, callback)
        table.insert(connections, signal:Connect(function(...)
            if not active then return end
            local ok, err = pcall(callback, ...)
            if not ok then record("UI: " .. tostring(err), true) end
        end))
    end
    local function newTextBox(label, value)
        local input = Instance.new("TextBox")
        layoutOrder = layoutOrder + 1
        input.LayoutOrder = layoutOrder
        input.Size = UDim2.new(1, -7, 0, 34)
        input.Text = value or ""
        input.PlaceholderText = label
        input.ClearTextOnFocus = false
        input.Font = Enum.Font.Gotham
        input.TextSize = 13
        input.TextColor3 = Color3.new(1,1,1)
        input.PlaceholderColor3 = Color3.fromRGB(180,180,190)
        input.ZIndex = 4
        themePart(input, "BackgroundColor3", "holder")
        input.Parent = container
        Instance.new("UICorner", input).CornerRadius = UDim.new(0,7)
        return input
    end

    -- Window scale respects available viewport; the desired scale stays saved.
    local menuScale = Instance.new("UIScale", frame)
    v45.menuScale = menuScale
    local function applyScale()
        local cam = workspace.CurrentCamera
        local requested = settings.UIScale / 100
        local width = settings.CompactMode and math.min(320, settings.MenuWidth) or settings.MenuWidth
        local height = settings.CompactMode and math.min(350, settings.MenuHeight) or settings.MenuHeight
        frame.Size = UDim2.fromOffset(width, height)
        local effective = requested
        if cam then
            local size = cam.ViewportSize
            if size.X > 0 and size.Y > 0 then
                effective = math.min(requested, math.max(0.1, (size.X - 20)/width), math.max(0.1, (size.Y - 20)/height))
                local pos = frame.AbsolutePosition
                local x = clamp(pos.X, 0, math.max(0, size.X - width*effective))
                local y = clamp(pos.Y, 0, math.max(0, size.Y - height*effective))
                if math.abs(x-pos.X)>1 or math.abs(y-pos.Y)>1 then frame.Position = UDim2.fromOffset(x,y) end
            end
        end
        if math.abs(menuScale.Scale-effective)>0.001 then menuScale.Scale = effective end
    end

    v45.applyScale = applyScale

    -- Optional local notifications, no animation, auto-hide.
    local toast = Instance.new("TextLabel")
    toast.Name = "V44Notification"
    toast.AnchorPoint = Vector2.new(0.5,0)
    toast.Position = UDim2.new(0.5,0,0,12)
    toast.Size = UDim2.new(0.9,0,0,36)
    local toastLimit = Instance.new("UISizeConstraint",toast)
    toastLimit.MaxSize = Vector2.new(380,36)
    toast.TextWrapped = true
    toast.TextColor3 = Color3.new(1,1,1)
    toast.Font = Enum.Font.GothamBold
    toast.TextSize = 13
    toast.ZIndex = 20
    toast.Visible = false
    themePart(toast,"BackgroundColor3","on")
    toast.Parent = gui
    Instance.new("UICorner",toast).CornerRadius = UDim.new(0,8)
    function v44.notify(text)
        if not active or not settings.Notifications then return end
        toast.Text = tostring(text):sub(1,130)
        toast.Visible = true
        v44.toastUntil = os.clock() + 3
    end

    -- Performance dashboard with real local samples only.
    container = pages.Stats
    info("ADVANCED STATS", 24)
    local summary = info("FPS MIN / AVG / MAX: --", 50)
    local memoryLabel = info("Memory: --", 28)
    local timerLabel = info("Session: 00:00:00", 28)
    local chartCaption = info("FPS HISTORY | 48 samples", 24)
    local graph = Instance.new("Frame")
    ui.fpsChart=graph
    layoutOrder = layoutOrder + 1
    graph.LayoutOrder = layoutOrder
    graph.Size = UDim2.new(1,-7,0,112)
    graph.ClipsDescendants = true
    graph.BorderSizePixel = 0
    themePart(graph,"BackgroundColor3","holder")
    graph.ZIndex = 4
    graph.Parent = container
    Instance.new("UICorner",graph).CornerRadius = UDim.new(0,7)
    local bars = {}
    for i=1,48 do
        local bar = Instance.new("Frame")
        bar.AnchorPoint = Vector2.new(0,1)
        bar.Position = UDim2.new((i-1)/48,1,1,-2)
        bar.Size = UDim2.new(1/48,-2,0,0)
        bar.BorderSizePixel = 0
        bar.Visible = false
        themePart(bar,"BackgroundColor3","accent")
        bar.ZIndex = 5
        bar.Parent = graph
        bars[i] = bar
    end
    local function sessionTime()
        local seconds = math.max(0,math.floor(os.clock()-v44.started))
        return string.format("%02d:%02d:%02d", math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60)
    end
    local function fpsSummary()
        if not v44.sampleMin or v44.totalTime <= 0 then return "FPS MIN / AVG / MAX: --" end
        return string.format("FPS MIN %.0f | AVG %.0f | MAX %.0f",v44.sampleMin,v44.totalFrames/v44.totalTime,v44.sampleMax)
    end
    function v44.drawGraph()
        if not frame.Visible or selectedTab ~= "Stats" then return end
        summary.Text = fpsSummary()
        memoryLabel.Text = v44.lastMemory
        timerLabel.Text = "Session: " .. sessionTime()
        local limit = 60
        for _, fps in ipairs(v44.sampleHistory) do limit = math.max(limit,fps) end
        limit = math.ceil(limit/30)*30
        chartCaption.Text = string.format("FPS HISTORY | %d/48 samples | 0-%.0f FPS",#v44.sampleHistory,limit)
        local offset = 48-#v44.sampleHistory
        for i,bar in ipairs(bars) do
            local fps = v44.sampleHistory[i-offset]
            bar.Visible = fps ~= nil
            if fps then bar.Size = UDim2.new(1/48,-2,0,math.max(1,math.floor(107*clamp(fps/limit,0,1)))) end
        end
    end
    button("RESET PERFORMANCE STATS",function()
        clearTable(v44.sampleHistory)
        v44.sampleMin,v44.sampleMax,v44.lastFps = nil,nil,nil
        v44.totalFrames,v44.totalTime = 0,0
        v45.pingCount,v45.pingTotal,v45.pingMin,v45.pingMax = 0,0,nil,nil
        v45.statsReset = os.clock()
        if v47.resetPing then v47.resetPing() end
        fpsFrames,fpsElapsed = 0,0
        fpsLabel.Text = "FPS: --"
        v44.drawGraph()
        v44.notify("Performance stats reset")
    end)
    -- Move advanced metrics ahead of the long diagnostic log.
    local statsOrder = -20
    for _,obj in ipairs({summary,memoryLabel,timerLabel,chartCaption,graph}) do
        obj.LayoutOrder = statsOrder
        statsOrder = statsOrder+1
    end

    -- HUD with independent scale and four positions.
    local hud = Instance.new("TextLabel")
    hud.Name = "V44PerformanceHUD"
    hud.Size = UDim2.fromOffset(210,80)
    hud.TextSize = 13
    hud.Font = Enum.Font.GothamBold
    hud.TextColor3 = Color3.new(1,1,1)
    hud.TextWrapped = true
    hud.Text = "FPS: --"
    hud.ZIndex = 2
    hud.BackgroundTransparency = 0.18
    themePart(hud,"BackgroundColor3","holder")
    hud.Parent = gui
    Instance.new("UICorner",hud).CornerRadius = UDim.new(0,7)
    local hudScale = Instance.new("UIScale",hud)
    local corners = {"TOP LEFT", "TOP RIGHT", "BOTTOM LEFT", "BOTTOM RIGHT"}
    function v44.refreshHUD()
        applyScale()
        if toast.Visible and (not settings.Notifications or os.clock() >= (v44.toastUntil or 0)) then toast.Visible = false end
        hud.Visible = settings.HUDEnabled
        if not hud.Visible then return end
        local right = settings.HUDCorner == 2 or settings.HUDCorner == 4
        local bottom = settings.HUDCorner >= 3
        hud.AnchorPoint = Vector2.new(right and 1 or 0,bottom and 1 or 0)
        hud.Position = UDim2.new(right and 1 or 0,right and -12 or 12,bottom and 1 or 0,bottom and -12 or 12)
        hudScale.Scale = settings.HUDScale/100
        hud.Text = (v44.lastFps and string.format("FPS: %.0f",v44.lastFps) or "FPS: --") .. " | " .. v44.lastPing .. "\n" .. v44.lastMemory .. "\nSession: " .. sessionTime()
    end
    table.insert(refreshers,function() v44.refreshHUD() end)

    container = pages.Menu
    info("CUSTOM THEME / UI",24)
    slider("UIScale","UI scale",70,130,5,"%")
    local colorInputs = {}
    for _,pair in ipairs({{"CustomBackground","Background HEX"},{"CustomButton","Button HEX"},{"CustomAccent","Accent HEX"}}) do
        info(pair[2] .. " (#RRGGBB)",24)
        colorInputs[pair[1]] = newTextBox(pair[2],"#" .. settings[pair[1]])
    end
    button("APPLY CUSTOM THEME",function()
        local values = {}
        for key,input in pairs(colorInputs) do
            local value = normalizedHex(input.Text,nil)
            if not value then v44.notify("Invalid HEX: use RRGGBB"); record("Invalid custom theme color: " .. key,true); return end
            values[key] = value
        end
        for key,value in pairs(values) do settings[key] = value end
        settings.Theme = 7
        applyTheme()
        record("Custom theme applied")
        v44.notify("Custom theme applied")
    end)
    table.insert(refreshers,function()
        -- Keep uncommitted input while editing; sync only after explicit theme/profile/reset changes.
        for key,input in pairs(colorInputs) do
            if v44.lastColorValues == nil or v44.lastColorValues[key] ~= settings[key] then
                input.Text = "#" .. settings[key]
            end
        end
        v44.lastColorValues = {CustomBackground=settings.CustomBackground,CustomButton=settings.CustomButton,CustomAccent=settings.CustomAccent}
    end)
    info("CUSTOM HUD",24)
    visualToggle("HUDEnabled","Performance HUD")
    local cornerButton = button("HUD POSITION",function() settings.HUDCorner = settings.HUDCorner%4+1; refreshControls() end)
    table.insert(refreshers,function() cornerButton.Text = "HUD POSITION: " .. corners[settings.HUDCorner] end)
    slider("HUDScale","HUD scale",70,150,5,"%")

    container = pages.Settings
    info("V4.5 PREFERENCES",24)
    visualToggle("PerformanceMode","Performance Mode")
    info("Pauses RGB border and refreshes graph, diagnostics and HUD less often. Does not change game graphics or combat settings.",67)
    visualToggle("Notifications","Notifications")
    visualToggle("AutoSave","Auto Save")
    info("Auto Save writes changed visual preferences only, after they have settled. No combat toggles or target selections are saved.",70)
    function v44.autoSave(force)
        if not settings.AutoSave then v44.dirtySince=nil; v44.lastObserved=nil; return end
        local current = normalizedPreferences(settings)
        local changed, observedChange = false, false
        for _,key in ipairs(preferenceKeys) do
            if not v44.lastSaved or current[key] ~= v44.lastSaved[key] then changed=true end
            if not v44.lastObserved or current[key] ~= v44.lastObserved[key] then observedChange=true end
        end
        v44.lastObserved=current
        if not changed then v44.dirtySince=nil; return end
        if observedChange or not v44.dirtySince then v44.dirtySince=os.clock() end
        if force or (not activeSlider and not v45.resizing and os.clock()-v44.dirtySince>=2) then
            savePreferences()
            v44.dirtySince=nil
        end
    end

    -- Named, bounded profiles; normalized visual data only. Stored separately.
    local profilesFile = "OmegaHubV53ClientProfiles.json"
    local function profileLabel(text)
        text = text:gsub("[%c]", " ")
        if not utf8.len(text) then return "Perfil" end
        local cut = utf8.offset(text, 25)
        return cut and text:sub(1, cut - 1) or text
    end

    local function sanitizeProfiles(source)
        local out={}
        if type(source)~="table" then return out end
        for i=1,3 do
            local value=source[tostring(i)] or source[i]
            if type(value)=="table" and type(value.data)=="table" then
                local name = type(value.name) == "string" and profileLabel(value.name) or ("Profile "..i)
                out[tostring(i)]={name=name,data=normalizedPreferences(value.data)}
            end
        end
        return out
    end
    local profileSource=_G.OmegaHubV53ClientProfiles or _G.PrivateHubV51ClientProfiles or _G.PrivateHubV5ClientProfiles or _G.PrivateHubV49ClientProfiles or _G.PrivateHubV48ClientProfiles or _G.PrivateHubV47CombinedProfiles or _G.PrivateHubV47VisualProfiles or _G.PrivateHubV46VisualProfiles or _G.RivalsV45Profiles
    if type(profileSource)~="table" and type(readfile)=="function" then
        for _, filename in ipairs({profilesFile, "RivalsPrivateHubV51ClientProfiles.json", "RivalsPrivateHubV5ClientProfiles.json", "RivalsPrivateHubV49ClientProfiles.json", "RivalsPrivateHubV48ClientProfiles.json", "RivalsPrivateHubV47CombinedProfiles.json", "RivalsPrivateHubV47VisualProfiles.json", "RivalsPrivateHubV46VisualProfiles.json", "RivalsPrivateHubV45Profiles.json", "RivalsPrivateHubV44Profiles.json"}) do
            local ok,result=pcall(function() return HttpService:JSONDecode(readfile(filename)) end)
            if ok and type(result)=="table" then profileSource=result; break end
        end
    end
    if type(profileSource)~="table" then profileSource=_G.RivalsV44Profiles end
    v44.profiles=sanitizeProfiles(profileSource)
    local function saveProfiles()
        _G.OmegaHubV53ClientProfiles=sanitizeProfiles(v44.profiles)
        if type(writefile)=="function" then
            local ok, err = pcall(function()
                assert(writefile(profilesFile, HttpService:JSONEncode(v44.profiles)) ~= false,
                    "Escritura rechazada")
            end)
            if ok then return "Profiles saved to JSON and session" end
            record("Profile JSON: "..tostring(err),true)
        end
        return "Profiles saved in session only"
    end
    info("VISUAL PROFILES (3 SLOTS)",24)
    local profileSlot=1
    local slotButton
    local profileName=newTextBox("Profile name","")
    local profileStatus=info("",62)
    local function refreshProfile()
        local profile=v44.profiles[tostring(profileSlot)]
        slotButton.Text="PROFILE "..profileSlot..": "..(profile and profile.name or "EMPTY")
        profileName.Text=profile and profile.name or ("Profile "..profileSlot)
    end
    slotButton=button("PROFILE SLOT",function() profileSlot=profileSlot%3+1; refreshProfile() end)
    button("SAVE PROFILE",function()
        local name = profileLabel(profileName.Text)
        if not name:match("%S") then name="Profile "..profileSlot end
        v44.profiles[tostring(profileSlot)]={name=name,data=normalizedPreferences(settings)}
        profileStatus.Text=saveProfiles()
        refreshProfile()
        v44.notify("Profile saved: "..name)
    end)
    button("LOAD PROFILE",function()
        local profile=v44.profiles[tostring(profileSlot)]
        if not profile then profileStatus.Text="Slot empty"; return end
        -- Do not overwrite autosave choice or favorites when switching visual profiles.
        local auto,favorites=settings.AutoSave,settings.Favorites
        applyPreferences(profile.data)
        settings.AutoSave,settings.Favorites=auto,favorites
        closeDropdown()
        applyTheme()
        profileStatus.Text="Loaded: "..profile.name.." (visual preferences only)"
        v44.notify(profileStatus.Text)
    end)
    button("DELETE PROFILE",function()
        v44.profiles[tostring(profileSlot)]=nil
        profileStatus.Text=saveProfiles()
        refreshProfile()
        v44.notify("Profile deleted")
    end)
    refreshProfile()

    -- Search and favorites navigate to existing controls; never trigger a gameplay action.
    local function favoritesSet()
        local set={}
        for id in settings.Favorites:gmatch("[^\n]+") do set[id]=true end
        for _,item in ipairs(v44.catalog) do
            for _,old in ipairs({"MainPage:", "VisualsPage:"}) do
                local previous=old..item.label
                if set[previous] and previous~=item.id then set[previous]=nil;set[item.id]=true end
            end
        end
        return set
    end
    local function toggleFavorite(entry)
        local set=favoritesSet()
        if set[entry.id] then
            set[entry.id]=nil
        else
            local count=0
            for _,item in ipairs(v44.catalog) do if set[item.id] then count=count+1 end end
            if count>=20 then v44.notify("Favorites limit: 20"); return end
            set[entry.id]=true
        end
        local ordered={}
        for _,item in ipairs(v44.catalog) do
            if set[item.id] and #ordered<20 then table.insert(ordered,item.id) end
        end
        settings.Favorites=table.concat(ordered,"\n")
    end
    local function navigate(entry)
        if not entry or not pages[entry.page] or not entry.control.Parent then return end
        selectTab(entry.page)
        task.defer(function()
            if not active or selectedTab~=entry.page or not entry.control.Parent then return end
            local page=pages[entry.page]
            local scale=math.max(menuScale.Scale,0.01)
            local y=page.CanvasPosition.Y+(entry.control.AbsolutePosition.Y-page.AbsolutePosition.Y)/scale
            local maximum=math.max(0,(page.AbsoluteCanvasSize or Vector2.zero).Y-(page.AbsoluteWindowSize or Vector2.zero).Y)
            page.CanvasPosition=Vector2.new(0,clamp(y-5,0,maximum))
        end)
    end
    ui.jumpTo = navigate
    local views={}
    local function makeView(pageName,onlyFavorites)
        container=pages[pageName]
        local view={rows={},page=1,onlyFavorites=onlyFavorites}
        views[pageName]=view
        info(onlyFavorites and "FAVORITES | up to 20 shortcuts" or "SEARCH ALL CONTROLS",26)
        if not onlyFavorites then view.input=newTextBox("Search functions...","") end
        view.status=info("",45)
        if not onlyFavorites then
            view.note=info("",35)
            view.note.Name="OmegaSearchHelp"
            view.note.Visible=false
        end
        for i=1,8 do
            local row=Instance.new("Frame")
            layoutOrder=layoutOrder+1
            row.LayoutOrder=layoutOrder
            row.Size=UDim2.new(1,-7,0,34)
            row.BackgroundTransparency=1
            row.Visible=false
            row.ZIndex=4
            row.Parent=container
            local go=Instance.new("TextButton")
            go.Size=UDim2.new(1,-44,1,0)
            go.TextTruncate=Enum.TextTruncate.AtEnd
            go.Font=Enum.Font.GothamBold
            go.TextSize=12
            go.TextColor3=Color3.new(1,1,1)
            go.ZIndex=5
            themePart(go,"BackgroundColor3","button")
            go.Parent=row
            Instance.new("UICorner",go).CornerRadius=UDim.new(0,6)
            local star=Instance.new("TextButton")
            star.Position=UDim2.new(1,-40,0,0)
            star.Size=UDim2.fromOffset(40,34)
            star.Font=Enum.Font.GothamBold
            star.TextSize=12
            star.TextColor3=Color3.new(1,1,1)
            star.ZIndex=5
            themePart(star,"BackgroundColor3","button")
            star.Parent=row
            Instance.new("UICorner",star).CornerRadius=UDim.new(0,6)
            local data={row=row,go=go,star=star}
            view.rows[i]=data
            connect(go.Activated,function() navigate(data.entry) end)
            connect(star.Activated,function()
                if data.entry then toggleFavorite(data.entry); if v44.refreshLists then v44.refreshLists() end end
            end)
        end
        button("PREVIOUS PAGE",function() view.page=math.max(1,view.page-1); v44.refreshLists() end)
        button("NEXT PAGE",function() view.page=view.page+1; v44.refreshLists() end)
        if onlyFavorites then
            button("CLEAR FAVORITES",function() settings.Favorites=""; v44.refreshLists() end)
        else
            connect(view.input:GetPropertyChangedSignal("Text"),function() view.page=1; v44.refreshLists() end)
        end
    end
    ui.omegaHelp={
        ["aimbot"]="AIM  ·  Control\nAimbot y Aimbot V2 comparten filtros. Cada uno tiene su propio control de respuesta.",
        ["silent aim"]="AIM  ·  Sin implementar\nNo se redirigen impactos ni mensajes de red.",
        ["smoothlock"]="AIM  ·  Parcial\nPerfil con respuesta suave y retención automática. Activa Aimbot aparte.",
        ["target lock"]="AIM  ·  Control\nTARGET elige un jugador. CLEAR TARGET devuelve la selección a AUTO.",
        ["auto aim"]="AIM  ·  Parcial\nPerfil de selección automática. Activa el controlador de cámara aparte.",
        ["flickbot"]="AIM  ·  Sin implementar\nNo hay un gesto de giro y disparo automático.",
        ["sticky aim"]="AIM  ·  Control\nSTABLE AUTO TARGET mantiene al candidato mientras cumpla los filtros.",
        ["sticky target lock"]="AIM  ·  Parcial\nPerfil de retención con tolerancia de 400 ms y búsqueda al 150 % del radio.",
        ["aim snap"]="AIM  ·  Parcial\nPerfil de respuesta al 100 % para los dos controladores.",
        ["no miss"]="AIM  ·  Sin implementar\nNo hay garantía de impacto.",
        ["aim shake"]="AIM  ·  Control\nVibración ajustable del punto de cámara.",
        ["head only mode"]="AIM  ·  Parcial\nSelecciona Head en HIT PART. Depende de la geometría del personaje.",
        ["projectile lead prediction"]="AIM  ·  Parcial\nEstimación de viaje con distancia y velocidad indicadas. Solo cambia el punto de cámara.",
        ["lead scale"]="AIM  ·  Control\nEscala del 0 al 200 % sobre el adelanto.",
        ["prediction"]="AIM  ·  Control\nMOTION PREDICTION con tiempo, límite y componente vertical.",
        ["move crosshair"]="AIM  ·  Control\nAcceso a LEGIT. Ajusta X e Y y usa CENTER CROSSHAIR para restablecer la mira.",
        ["projectile tp"]="AIM  ·  Sin implementar\nSin traslado de proyectiles del juego.",
        ["silent aim ignore deflecting"]="AIM  ·  Sin implementar\nDepende de Silent Aim y de estados de la partida.",
        ["silent aim ignore shielded"]="AIM  ·  Sin implementar\nDepende de Silent Aim y de estados de la partida.",
        ["aimbot smoothness"]="AIM  ·  Control\nAimbot response. Una respuesta menor suaviza el giro.",
        ["fov visible"]="AIM  ·  Control\nShow FOV controla el círculo.",
        ["fov radius"]="AIM  ·  Control\nRadio en píxeles, independiente del campo de visión de la cámara.",
        ["ragebot"]="RAGE  ·  Parcial\nControl heredado con selector independiente, CLEAR RAGEBOT TARGET y detección aproximada del inicio de ronda.",
        ["autokill"]="RAGE  ·  Sin implementar\nSin eliminación automática general.",
        ["kniferage"]="RAGE  ·  Parcial\nUsa el modo anterior de herramienta equipada. Depende de la experiencia y de la entrada disponible.",
        ["melee aura"]="RAGE  ·  Sin implementar\nSin ataque automático de área.",
        ["auto katana parry"]="RAGE  ·  Sin implementar\nFaltan estados y acciones de parada del juego.",
        ["insta grenade"]="RAGE  ·  Sin implementar\nDepende del sistema de objetos de la partida.",
        ["always grenade"]="RAGE  ·  Sin implementar\nSin cambios de inventario.",
        ["always flashbang"]="RAGE  ·  Sin implementar\nSin cambios de inventario.",
        ["always backstab"]="RAGE  ·  Sin implementar\nNo se garantiza la posición ni el resultado de un impacto.",
        ["no recoil"]="RAGE  ·  Sin implementar\nEl filtro de cámara de LEGIT no cambia el retroceso real.",
        ["no spread"]="RAGE  ·  Sin implementar\nDepende del sistema de disparo.",
        ["no cooldowns"]="RAGE  ·  Sin implementar\nNo se cambian temporizadores de la partida.",
        ["no shoot cooldown"]="RAGE  ·  Sin implementar\nNo se cambia el intervalo validado.",
        ["no attack cooldown"]="RAGE  ·  Sin implementar\nNo se cambia el intervalo validado.",
        ["no dash cooldown"]="RAGE  ·  Sin implementar\nSe mantienen las pausas de movimiento.",
        ["no spin cooldown"]="RAGE  ·  Sin implementar\nNo se cambia el intervalo validado.",
        ["rapid fire"]="RAGE  ·  Parcial\nREPEAT TOOL ACTIVATION repite la solicitud local. La cadencia depende del juego.",
        ["instant scope"]="RAGE  ·  Sin implementar\nDepende de la mecánica de apuntado del juego.",
        ["instant equip weapons"]="RAGE  ·  Sin implementar\nNo cambia los tiempos de equipamiento.",
        ["auto reload"]="RAGE  ·  Sin implementar\nSin conector de munición y recarga.",
        ["smart orbit target"]="RAGE  ·  Parcial\nORBIT CAMERA sigue al objetivo seleccionado con la cámara.",
        ["target strafe"]="RAGE  ·  Sin implementar\nNo se hace caminar al personaje alrededor del objetivo.",
        ["orbit radius"]="RAGE  ·  Control\nRadio de la órbita de cámara.",
        ["orbit speed"]="RAGE  ·  Control\nVelocidad angular de la cámara.",
        ["hitbox expander"]="RAGE  ·  Sin implementar\nSe mantienen volumen y colisiones originales.",
        ["show hitboxes"]="RAGE  ·  Depende del juego\nContorno de hasta 64 piezas con etiqueta Hitbox.",
        ["reset all hitboxes"]="RAGE  ·  Parcial\nQuita los contornos creados por Omega.",
        ["autofarm"]="RAGE  ·  Sin implementar\nSin automatización de progreso.",
        ["autowin"]="RAGE  ·  Sin implementar\nLa partida determina el resultado.",
        ["skeleton esp"]="ESP  ·  Control\nESP SKELETON conecta segmentos R6 y R15.",
        ["box esp"]="ESP  ·  Control\nESP BOX dibuja el contorno.",
        ["highlights"]="ESP  ·  Control\nESP HIGHLIGHT resalta el modelo.",
        ["filled esp"]="ESP  ·  Control\nRelleno semitransparente del recuadro.",
        ["name esp"]="ESP  ·  Control\nESP NAMES muestra nombres. STREAMER MODE los oculta en ESP y radar.",
        ["health bar"]="ESP  ·  Control\nESP HEALTH BAR usa salud publicada.",
        ["health text"]="ESP  ·  Control\nESP HEALTH TEXT muestra valor actual y máximo.",
        ["head dot"]="ESP  ·  Control\nPunto sobre la cabeza visible.",
        ["distance"]="ESP  ·  Control\nESP DISTANCE muestra la distancia local.",
        ["arrows esp"]="ESP  ·  Control\nIndicadores para posiciones fuera de pantalla.",
        ["tracer esp"]="ESP  ·  Control\nLínea desde la parte inferior de la pantalla.",
        ["bullet esp"]="ESP  ·  Depende del juego\nSolo piezas cargadas con etiqueta Projectile.",
        ["bullet tracers"]="ESP  ·  Depende del juego\nEstelas breves de hasta 64 piezas Projectile.",
        ["minimap with player positions"]="ESP  ·  Control\nRadar en planta. El norte es fijo. Ajusta Minimap range.",
        ["show names in minimap"]="ESP  ·  Control\nActiva el radar para ver los nombres.",
        ["mod detector"]="ESP  ·  Sin implementar\nSin fuente fiable de roles.",
        ["hacker detector"]="ESP  ·  Sin implementar\nSin datos fiables suficientes para atribuir trampas.",
        ["npc detection"]="ESP  ·  Depende del juego\nModelos etiquetados NPC con pieza raíz.",
        ["targets npc only"]="ESP  ·  Parcial\nFiltra el ESP y excluye jugadores del asistente de cámara. No elige NPC para atacar.",
        ["reveal hidden mines"]="ESP  ·  Depende del juego\nSolo piezas Mine ya replicadas. No descubre objetos privados.",
        ["spectator alert"]="ESP  ·  Depende del juego\nRequiere que el juego publique SpectatingUserId en cada espectador.",
        ["team check"]="ESP  ·  Control\nEnlace al filtro de equipos de AIM. La visibilidad de compañeros se configura por separado en ESP.",
        ["wall check"]="ESP  ·  Control\nEnlace al filtro de visibilidad de AIM.",
        ["wallbang"]="ESP  ·  Sin implementar\nSin cambios en la validación de impactos.",
        ["fly"]="MOVEMENT  ·  Control\nVuelo local y variante suave de la V4.9.",
        ["noclip"]="MOVEMENT  ·  Control\nNoClip heredado con restauración de colisiones.",
        ["auto strafe"]="MOVEMENT  ·  Control\nMovimiento lateral en el aire.",
        ["infinite jump"]="MOVEMENT  ·  Parcial\nComparte el mecanismo de saltos aéreos.",
        ["infinite double jumps"]="MOVEMENT  ·  Control\nSaltos aéreos repetidos. Puede entrar en conflicto con Bunnyhop.",
        ["bunnyhop"]="MOVEMENT  ·  Control\nSalto al aterrizar mientras mantienes espacio.",
        ["slide hop"]="MOVEMENT  ·  Control\nAñade impulso vertical al deslizamiento del hub.",
        ["spinbot"]="MOVEMENT  ·  Control\nRotación local con velocidad regulable. Se pausa con el menú abierto.",
        ["slide boost"]="MOVEMENT  ·  Control\nAumenta el impulso del Slide local.",
        ["auto strafe speed"]="MOVEMENT  ·  Control\nAjusta el valor de Auto Strafe.",
        ["fly speed"]="MOVEMENT  ·  Control\nVelocidad del vuelo original.",
        ["walk speed"]="MOVEMENT  ·  Control\nValor local. Cede prioridad a Sprint, Crouch y Fly.",
        ["jump boost"]="MOVEMENT  ·  Control\nEscala JumpPower o JumpHeight según el personaje.",
        ["long neck"]="MOVEMENT  ·  Parcial\nEnlace al ajuste local de PLAYER. Requiere un Motor6D Neck.",
        ["invisibility"]="MOVEMENT  ·  Parcial\nEnlace a la transparencia local del personaje en PLAYER.",
        ["anti void"]="MOVEMENT  ·  Parcial\nIntenta volver al último suelo antes del límite inferior si hay espacio.",
        ["anti fling"]="MOVEMENT  ·  Parcial\nLimita velocidades extremas de tu personaje. Sin garantía de protección.",
        ["no fall damage"]="MOVEMENT  ·  Sin implementar\nEl juego controla el daño.",
        ["gravity changer"]="MOVEMENT  ·  Control\nGravedad local ajustable. Evita combinarla con Low Gravity.",
        ["god mode"]="MOVEMENT  ·  Sin implementar\nSin invulnerabilidad de servidor.",
        ["x-ray"]="WORLD  ·  Depende del juego\nTransparencia parcial en piezas XRaySurface.",
        ["remove decorations"]="WORLD  ·  Depende del juego\nOculta piezas con etiqueta Decoration.",
        ["custom sky"]="WORLD  ·  Control\nUna imagen permitida para las seis caras del cielo, con restauración.",
        ["custom textures"]="WORLD  ·  Depende del juego\nSustituye imágenes de Texture y Decal en piezas CustomTexture.",
        ["color fixer"]="WORLD  ·  Control\nColor Correction permite ajustar brillo, contraste y saturación.",
        ["lighting changer"]="WORLD  ·  Control\nCustom Lighting controla luz y hora.",
        ["fullbright"]="WORLD  ·  Control\nIluminación local.",
        ["no fog"]="WORLD  ·  Control\nAjusta niebla y atmósferas existentes.",
        ["remove shadows"]="WORLD  ·  Control\nDesactiva GlobalShadows localmente.",
        ["hour changer"]="WORLD  ·  Control\nLighting hour en Custom Lighting.",
        ["auto vote maps"]="WORLD  ·  Sin implementar\nNecesita el sistema de votación del juego.",
        ["auto ban weapons"]="WORLD  ·  Sin implementar\nNecesita el sistema de selección del juego.",
        ["auto claim rewards"]="WORLD  ·  Sin implementar\nNecesita el sistema de recompensas del juego.",
        ["play song (with id)"]="WORLD  ·  Control\nIntroduce un ID de audio autorizado. PLAY solicita la reproducción. STOP destruye el sonido.",
        ["legitbot"]="LEGIT  ·  Parcial\nPerfil Hold con filtros de equipo y visibilidad, respuesta suave y FOV de 100 píxeles. Control principal en AIM.",
        ["triggerbot"]="LEGIT  ·  Parcial\nControl de activación heredado. Depende de la herramienta y del objetivo bajo la mira.",
        ["auto fire"]="LEGIT  ·  Parcial\nEnlace a REPEAT TOOL ACTIVATION. Sin modificación de cadencia.",
        ["aim trainer"]="LEGIT  ·  Control\nPráctica local de 30 segundos, con aciertos, intentos y récord de sesión. Salir de la pestaña cancela la ronda.",
        ["custom camera zoom"]="LEGIT  ·  Control\nZoom local y distancia configurables.",
        ["custom camera fov"]="LEGIT  ·  Control\nCampo de visión de la cámara entre 50 y 130 grados.",
        ["third person"]="LEGIT  ·  Control\nModo de cámara en tercera persona.",
        ["freecam"]="LEGIT  ·  Control\nModos Freecam y Freecam V2.",
        ["spectator"]="LEGIT  ·  Control\nSelector y modo local de seguimiento de cámara.",
        ["custom crosshair"]="LEGIT  ·  Control\nForma, tamaño, grosor, separación, opacidad, color y perfiles.",
        ["no scope overlay"]="LEGIT  ·  Depende del juego\nFiltro por nombre del objeto en OVERLAY / EFFECT REMOVALS.",
        ["no scope reticle"]="LEGIT  ·  Depende del juego\nFiltro de retícula por nombre reconocido.",
        ["no gun tracers"]="LEGIT  ·  Depende del juego\nOculta efectos reconocidos. Independiente de las estelas propias del hub.",
        ["no muzzle flash"]="LEGIT  ·  Depende del juego\nSolo destellos con nombres compatibles.",
        ["no hitmarker"]="LEGIT  ·  Depende del juego\nOculta indicadores reconocidos del juego.",
        ["no burn effect"]="LEGIT  ·  Depende del juego\nSolo superposición visual de quemadura reconocida.",
        ["no ads vignette"]="LEGIT  ·  Depende del juego\nOculta viñetas reconocidas.",
        ["no sprint animation"]="LEGIT  ·  Depende del juego\nPausa pistas sprint o running de un Animator bajo la cámara.",
        ["no shoot animation"]="LEGIT  ·  Depende del juego\nPausa pistas shoot o fire de la cámara.",
        ["no equip animation"]="LEGIT  ·  Depende del juego\nPausa pistas equip o draw de la cámara.",
        ["no reload animation"]="LEGIT  ·  Depende del juego\nPausa pistas reload de la cámara.",
        ["no viewmodel motion"]="LEGIT  ·  Parcial\nVIEWMODEL PIVOT STABILIZER fija el pivote del modelo seleccionado. No inmoviliza cada articulación.",
        ["teleport"]="TELEPORTS  ·  Parcial\nTraslado del personaje a destinos concretos mediante posiciones guardadas.",
        ["click teleport"]="TELEPORTS  ·  Control\nPOINT TELEPORT usa la tecla T sobre el punto señalado con el ratón.",
        ["tp all players loop"]="TELEPORTS  ·  Sin implementar\nSin movimiento forzado de otras personas.",
        ["teleport behind target"]="TELEPORTS  ·  Control\nUsa la selección manual de TARGET en AIM y comprueba el espacio de destino.",
        ["waypoints system"]="TELEPORTS  ·  Control\nCinco ranuras de sesión, con nombre, guardado, borrado y retorno.",
        ["render waypoints"]="TELEPORTS  ·  Control\nMuestra los puntos guardados en pantalla.",
        ["tp to last death position"]="TELEPORTS  ·  Control\nÚltima muerte registrada con el modo seguro desactivado.",
        ["render last death position"]="TELEPORTS  ·  Control\nMarca la última muerte de la sesión.",
        ["tp to freecam position"]="TELEPORTS  ·  Control\nUsa la posición de Freecam o Freecam V2. Requiere un destino válido.",
        ["underground mode"]="TELEPORTS  ·  Sin implementar\nSin modo subterráneo.",
        ["void spam peek"]="TELEPORTS  ·  Sin implementar\nPEEK RETURN es un retorno manual a una posición guardada.",
        ["fling"]="TELEPORTS  ·  Sin implementar\nSin lanzamiento de personajes.",
        ["fling target"]="TELEPORTS  ·  Sin implementar\nSin lanzamiento de terceros.",
        ["fling all players"]="TELEPORTS  ·  Sin implementar\nSin lanzamiento de terceros.",
        ["name spoof"]="SPOOF  ·  Parcial\nNombre en etiqueta de texto elegida.",
        ["level spoof"]="SPOOF  ·  Parcial\nValor local de nivel.",
        ["streak spoof"]="SPOOF  ·  Parcial\nWIN STREAK para la racha local.",
        ["device spoof"]="SPOOF  ·  Parcial\nMobile, Console, Desktop para PC y VR. Solo texto.",
        ["rank spoof"]="SPOOF  ·  Parcial\nRango escrito en una etiqueta elegida.",
        ["elo spoof"]="SPOOF  ·  Parcial\nPuntuación local.",
        ["glory spoof"]="SPOOF  ·  Parcial\nGloria mostrada en la etiqueta elegida.",
        ["key spoof"]="SPOOF  ·  Parcial\nContador de llaves mostrado.",
        ["skin ticket spoof"]="SPOOF  ·  Parcial\nContador de tickets mostrado.",
        ["premium badge spoof"]="SPOOF  ·  Parcial\nEtiqueta textual local. No concede Premium.",
        ["verified badge spoof"]="SPOOF  ·  Parcial\nTexto local sin verificación de cuenta.",
        ["influencer badge spoof"]="SPOOF  ·  Parcial\nTexto local sin cambios de rol.",
        ["admin badge spoof"]="SPOOF  ·  Parcial\nTexto local sin permisos administrativos.",
        ["force refresh badges"]="SPOOF  ·  Control\nReaplica las etiquetas de insignias que estén activas.",
        ["custom theme"]="CONFIGS  ·  Control\nAcceso a los colores personalizados de Interfaz.",
        ["silent load"]="CONFIGS  ·  Control\nInvierte Loading Screen. Guarda preferencias para saltar la pantalla de carga en el próximo inicio.",
        ["menu key"]="CONFIGS  ·  Control\nCambia la tecla del menú. De fábrica es K.",
        ["streamer mode"]="CONFIGS  ·  Parcial\nOculta nombres solo en ESP y radar. No anonimiza el chat, el juego ni otros menús.",
        ["fps boost"]="CONFIGS  ·  Parcial\nPerformance Mode reduce el trabajo del propio menú. Sin garantía de mejora de FPS.",
        ["fps graph"]="CONFIGS  ·  Control\nEnlace al gráfico de FPS de Rendimiento.",
        ["ping graph"]="CONFIGS  ·  Control\nEnlace al gráfico de latencia de Rendimiento.",
        ["runtime"]="CONFIGS  ·  Control\nTiempo de sesión.",
        ["auto rejoin"]="CONFIGS  ·  Sin implementar\nSin reconexión automática tras una desconexión.",
        ["rejoin server"]="CONFIGS  ·  Depende del juego\nDos pulsaciones en cuatro segundos solicitan volver a la misma instancia. Depende del acceso y la capacidad del servidor.",
        ["copy game/id"]="CONFIGS  ·  Control\nCopia PlaceId o el enlace. Si falta portapapeles, queda en el campo para copiarlo manualmente.",
        ["auto queue"]="CONFIGS  ·  Sin implementar\nSin integración con las colas.",
        ["auto hop servers"]="CONFIGS  ·  Sin implementar\nSin selección automática de servidores.",
        ["auto rematch"]="CONFIGS  ·  Sin implementar\nSin integración con las revanchas.",
        ["auto play again"]="CONFIGS  ·  Sin implementar\nSin integración con el flujo de fin de partida.",
        ["anti-afk"]="CONFIGS  ·  Sin implementar\nSin simulación de actividad.",
        ["anti-katana"]="PLAYER  ·  Sin implementar\nSin integración de defensa de la partida.",
        ["anti smoke"]="PLAYER  ·  Depende del juego\nDesactiva efectos Smoke y ParticleEmitter con etiqueta SmokeEffect al activarlo.",
        ["no flashbang"]="PLAYER  ·  Depende del juego\nAcceso a NO FLASHBANG OVERLAY en LEGIT. Solo superposiciones conocidas.",
        ["anti-kill"]="PLAYER  ·  Sin implementar\nSin protección contra eliminaciones.",
        ["infinite shield"]="PLAYER  ·  Sin implementar\nSin escudo de servidor.",
        ["invisible arms"]="PLAYER  ·  Control\nOculta localmente piezas de brazos y manos del personaje.",
        ["auto respawn"]="PLAYER  ·  Parcial\nConserva el retorno tras reaparecer de la V4.8. El servidor decide cuándo reapareces.",
        ["aimbot smoothnes"]="AIM  ·  Control\nAimbot response. Una respuesta menor suaviza el giro.",
        ["aimbot v2"]="AIM  ·  Control\nSegunda variante de respuesta de cámara.",
        ["device spoof (mobile, console, pc, vr)"]="SPOOF  ·  Parcial\nMobile, Console, Desktop para PC y VR. Solo texto.",
        ["unlock skins"]="Cosméticos  ·  Vista local\nSelecciona un modelo de cámara y una fuente compatible.",
        ["unlock wraps"]="Cosméticos  ·  Vista local\nEl visor no modifica el inventario.",
        ["unlock charms"]="Cosméticos  ·  Vista local\nEl visor no modifica el inventario.",
        ["unlock emotes"]="Cosméticos  ·  Vista local\nEl visor no modifica el inventario.",
    }
    makeView("Search",false)
    makeView("Favorites",true)
    function v44.refreshLists()
        if selectedTab ~= "Search" and selectedTab ~= "Favorites" then return end
        local fav=favoritesSet()
        for name,view in pairs(views) do
            if name == selectedTab then
            local query=view.input and view.input.Text:lower():sub(1,80) or ""
            if view.note then
                local hint=ui.omegaHelp[query:match("^%s*(.-)%s*$")]
                view.note.Visible=hint~=nil
                view.note.Text=hint or ""
            end
            local matches={}
            for _,entry in ipairs(v44.catalog) do
                if (not view.onlyFavorites or fav[entry.id]) and (query=="" or (entry.label.." "..entry.page):lower():find(query,1,true)) then
                    table.insert(matches,entry)
                end
            end
            local count=math.max(1,math.ceil(#matches/8))
            view.page=clamp(view.page,1,count)
            view.status.Text=string.format("%d controls | Page %d/%d\nSelect to open; + / - to favorite",#matches,view.page,count)
            for i,data in ipairs(view.rows) do
                local entry=matches[(view.page-1)*8+i]
                data.entry=entry
                data.row.Visible=entry~=nil
                if entry then
                    data.go.Text=entry.page.." / "..entry.label
                    data.star.Text=fav[entry.id] and "-" or "+"
                    data.star.BackgroundColor3=fav[entry.id] and theme().on or theme().button
                end
            end
            end
        end
    end
    table.insert(refreshers,v44.refreshLists)
    v44.refreshLists()
    v44.refreshHUD()
end

-- V4.5: UI and preference extensions. No aim trainer or new gameplay mechanics.
do
    local function connect(signal, callback)
        table.insert(connections, signal:Connect(function(...)
            if not active then return end
            local ok, err = pcall(callback, ...)
            if not ok then record("V4.5 UI: " .. tostring(err), true) end
        end))
    end
    local function textBox(placeholder, multiline, height)
        local input = Instance.new("TextBox")
        layoutOrder = layoutOrder + 1
        input.LayoutOrder = layoutOrder
        input.Size = UDim2.new(1, -7, 0, height or 34)
        input.Text = ""
        input.PlaceholderText = placeholder
        input.ClearTextOnFocus = false
        input.MultiLine = multiline == true
        input.TextWrapped = multiline == true
        input.TextXAlignment = Enum.TextXAlignment.Left
        input.TextYAlignment = multiline and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center
        input.Font = Enum.Font.Code
        input.TextSize = 12
        input.TextColor3 = Color3.new(1,1,1)
        input.PlaceholderColor3 = Color3.fromRGB(180,180,190)
        input.ZIndex = 4
        themePart(input, "BackgroundColor3", "holder")
        input.Parent = container
        Instance.new("UICorner", input).CornerRadius = UDim.new(0,7)
        local pad = Instance.new("UIPadding",input)
        pad.PaddingLeft, pad.PaddingRight = UDim.new(0,6), UDim.new(0,6)
        pad.PaddingTop, pad.PaddingBottom = UDim.new(0,4), UDim.new(0,4)
        return input
    end
    local function duration(seconds)
        seconds = math.max(0, math.floor(seconds))
        return string.format("%02d:%02d:%02d", math.floor(seconds/3600), math.floor(seconds/60)%60, seconds%60)
    end
    local function sessionDuration() return duration(os.clock() - v44.started) end
    local function samePreferences(a,b)
        if not a or not b then return false end
        for _,k in ipairs(preferenceKeys) do if a[k] ~= b[k] then return false end end
        return true
    end
    local function snapshot()
        local data = normalizedPreferences(settings)
        -- The autosave decision is explicit; undo/redo never changes it.
        data.AutoSave = nil
        return data
    end
    local function boundedPush(stack, value)
        table.insert(stack, value)
        if #stack > 30 then table.remove(stack, 1) end
    end
    -- Observe changes as a group. Continuous slider / resize changes become one edit.
    v45.committed = snapshot()
    v45.observed = snapshot()
    function v45.observe(force)
        if v45.restoring then return end
        local now = snapshot()
        if not samePreferences(now,v45.observed) then
            v45.observed, v45.changedAt = now, os.clock()
        end
        if samePreferences(now,v45.committed) then v45.changedAt = nil; return end
        if force or (not activeSlider and not v45.resizing and v45.changedAt and os.clock()-v45.changedAt >= 0.6) then
            boundedPush(v45.undo, v45.committed)
            clearTable(v45.redo)
            v45.committed, v45.changedAt = now, nil
        end
    end
    local function restoreSnapshot(data)
        local autosave = settings.AutoSave
        v45.restoring = true
        applyPreferences(data)
        settings.AutoSave = autosave
        v45.committed, v45.observed = snapshot(), snapshot()
        v45.changedAt = nil
        closeDropdown()
        if ui.cancelKeyCapture then ui.cancelKeyCapture() end
        local ok,err = pcall(applyTheme)
        v45.restoring = false
        if not ok then record("Preferences refresh: "..tostring(err), true) end
    end
    local function undoPreference()
        v45.observe(true)
        local previous = table.remove(v45.undo)
        if not previous then return false end
        boundedPush(v45.redo, snapshot())
        restoreSnapshot(previous)
        return true
    end
    local function redoPreference()
        v45.observe(true)
        local nextValue = table.remove(v45.redo)
        if not nextValue then return false end
        boundedPush(v45.undo, snapshot())
        restoreSnapshot(nextValue)
        return true
    end
    -- Dashboard and Safe Mode. Never restore active gameplay settings on unlock.
    container = pages.Home
    info("DASHBOARD", 26)
    local dashboard = info("Loading...", 104)
    local safeButton
    safeButton = button("SAFE MODE: ON", function()
        disableGameFunctions()
        v45.safe = not v45.safe
        applyVisuals()
        v45.refreshDashboard()
        record(v45.safe and "Safe Mode enabled" or "Safe Mode exited; gameplay toggles remain off")
        if v44.notify then v44.notify(v45.safe and "Safe Mode enabled" or "Safe Mode exited") end
    end)
    local safeHelp = info("Safe Mode starts ON. Exit explicitly to unlock the original controls; all gameplay toggles stay off.", 65)
    local function openPage(name)
        frame.Visible = true
        selectTab(name)
    end
    button("OPEN FAVORITES", function() openPage("Favorites") end)
    button("OPEN PERFORMANCE", function() openPage("Stats") end)
    button("OPEN VISUAL SETTINGS", function() openPage("Menu") end)
    button("OPEN SETTINGS", function() openPage("Settings") end)
    button("OPEN SEARCH", function() openPage("Search") end)
    -- Safe Mode is also available on the dashboard when other UI is minimized.
    function v45.refreshDashboard()
        safeButton.Text = "SAFE MODE: " .. (v45.safe and "ON" or "OFF")
        safeButton.BackgroundColor3 = v45.safe and theme().on or theme().button
        safeHelp.Text = settings.Language == "ES"
            and "El modo seguro inicia activado. Al salir, las funciones de juego permanecen apagadas."
            or "Safe Mode starts ON. Exit explicitly to unlock the original controls; all gameplay toggles stay off."
        if not frame.Visible or selectedTab ~= "Home" then return end
        local count = 0
        for name in pairs(buttons) do if settings[name] then count = count + 1 end end
        local fps = v44.lastFps and string.format("%.0f",v44.lastFps) or "--"
        if settings.Language == "ES" then
            dashboard.Text = string.format("FPS: %s | %s\nSesion: %s | Errores: %d\nFunciones activas: %d | Modo seguro: %s\n%s", fps,v44.lastPing,sessionDuration(),diagnostics.errors,count,v45.safe and "SI" or "NO",v44.lastMemory)
        else
            dashboard.Text = string.format("FPS: %s | %s\nSession: %s | Errors: %d\nActive functions: %d | Safe Mode: %s\n%s", fps,v44.lastPing,sessionDuration(),diagnostics.errors,count,v45.safe and "ON" or "OFF",v44.lastMemory)
        end
    end
    table.insert(refreshers,v45.refreshDashboard)

    -- Navigation-only floating shortcuts, available on touch devices as well.
    local quickBar = Instance.new("Frame")
    quickBar.Name = "V45QuickAccess"
    quickBar.AnchorPoint = Vector2.new(0.5,1)
    quickBar.Position = UDim2.new(0.5,0,1,-12)
    quickBar.Size = UDim2.new(0.94,0,0,40)
    quickBar.ZIndex = 90
    themePart(quickBar,"BackgroundColor3","holder")
    quickBar.Parent = gui
    Instance.new("UICorner",quickBar).CornerRadius = UDim.new(0,9)
    local quickLimit = Instance.new("UISizeConstraint",quickBar)
    quickLimit.MaxSize = Vector2.new(450,40)
    local quickLayout = Instance.new("UIListLayout",quickBar)
    quickLayout.FillDirection = Enum.FillDirection.Horizontal
    quickLayout.SortOrder = Enum.SortOrder.LayoutOrder
    quickLayout.Padding = UDim.new(0,3)
    quickLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    quickLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    local quickButtons = {}
    for i,name in ipairs({"Home","Favorites","Stats","Settings"}) do
        local targetPage = name
        local b = Instance.new("TextButton")
        b.Text = name
        b.Size = UDim2.new(0.25,-5,1,-6)
        b.LayoutOrder = i
        b.ZIndex = 91
        b.Font = Enum.Font.GothamBold
        b.TextSize = 11
        b.TextScaled = false
        b.TextTruncate = Enum.TextTruncate.AtEnd
        b.TextColor3 = Color3.new(1,1,1)
        themePart(b,"BackgroundColor3","button")
        b.Parent = quickBar
        Instance.new("UICorner",b).CornerRadius = UDim.new(0,6)
        quickButtons[name] = b
        connect(b.Activated,function() openPage(targetPage) end)
    end
    local reopen = Instance.new("TextButton")
    reopen.Name = "V45ReopenMenu"
    reopen.Text = "OPEN HUB"
    reopen.AnchorPoint = Vector2.new(0.5,1)
    reopen.Position = UDim2.new(0.5,0,1,-12)
    reopen.Size = UDim2.fromOffset(134,40)
    reopen.ZIndex = 92
    reopen.Font = Enum.Font.GothamBold
    reopen.TextSize = 13
    reopen.TextColor3 = Color3.new(1,1,1)
    themePart(reopen,"BackgroundColor3","on")
    reopen.Parent = gui
    Instance.new("UICorner",reopen).CornerRadius = UDim.new(0,7)
    connect(reopen.Activated,function() openPage(selectedTab) end)
    local function refreshQuickAccess()
        quickBar.Visible = settings.QuickAccess
        reopen.Visible = not settings.QuickAccess and not frame.Visible
    end
    connect(frame:GetPropertyChangedSignal("Visible"),refreshQuickAccess)
    table.insert(refreshers,refreshQuickAccess)

    -- Resizable menu with independent saved dimensions. Compact mode is reversible.
    container = pages.Menu
    info("WINDOW & ACCESSIBILITY",26)
    visualToggle("QuickAccess","Quick Access")
    visualToggle("CompactMode","Compact Mode")
    slider("MenuWidth","Menu width",300,760,10," px")
    slider("MenuHeight","Menu height",320,900,10," px")
    button("RESET WINDOW SIZE",function()
        settings.MenuWidth,settings.MenuHeight,settings.CompactMode = 460,540,false
        refreshControls()
    end)
    info("Drag the title to move; drag the lower-right handle to resize. Touch and mouse supported.",65)
    local grip = Instance.new("TextButton")
    grip.Name = "V45ResizeHandle"
    grip.AnchorPoint = Vector2.new(1,1)
    grip.Position = UDim2.new(1,-2,1,-2)
    grip.Size = UDim2.fromOffset(24,16)
    grip.Text = "///"
    grip.TextSize = 12
    grip.Font = Enum.Font.GothamBold
    grip.TextColor3 = Color3.new(1,1,1)
    grip.ZIndex = 99
    themePart(grip,"BackgroundColor3","on")
    grip.Parent = frame
    Instance.new("UICorner",grip).CornerRadius = UDim.new(0,4)
    local resizeInput, startX, startY, startW, startH, startScale
    connect(grip.InputBegan,function(input)
        if resizeInput then return end
        local kind = input.UserInputType
        if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then return end
        v45.observe(true)
        resizeInput, v45.resizing = input, true
        startX,startY = input.Position.X,input.Position.Y
        startScale = math.max(0.1,v45.menuScale.Scale)
        startW,startH = frame.Size.X.Offset,frame.Size.Y.Offset
    end)
    connect(UIS.InputChanged,function(input)
        if not resizeInput then return end
        if (resizeInput.UserInputType == Enum.UserInputType.Touch and input == resizeInput)
            or (resizeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
            settings.CompactMode = false
            settings.MenuWidth = clamp(math.floor(startW + (input.Position.X-startX)/startScale + 0.5),300,760)
            settings.MenuHeight = clamp(math.floor(startH + (input.Position.Y-startY)/startScale + 0.5),320,900)
            -- Update size only during drag; refresh all controls once released.
            v45.applyScale()
        end
    end)
    connect(UIS.InputEnded,function(input)
        if resizeInput and (input == resizeInput or (resizeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1)) then
            resizeInput,v45.resizing = nil,false
            refreshControls()
            v45.observe(true)
        end
    end)
    connect(UIS.WindowFocusReleased,function()
        if resizeInput then resizeInput,v45.resizing = nil,false; refreshControls() end
    end)

    -- Crosshair V2: a visual overlay only; preserves original default cross shape.
    local dot = Instance.new("Frame")
    dot.Name = "CenterDot"
    dot.AnchorPoint = Vector2.new(0.5,0.5)
    dot.Position = UDim2.fromOffset(0,0)
    dot.BorderSizePixel = 0
    dot.ZIndex = 1
    dot.Parent = crosshair
    Instance.new("UICorner",dot).CornerRadius = UDim.new(1,0)
    local ring = Instance.new("Frame")
    ring.Name = "Outline"
    ring.AnchorPoint = Vector2.new(0.5,0.5)
    ring.Position = UDim2.fromOffset(0,0)
    ring.BackgroundTransparency = 1
    ring.BorderSizePixel = 0
    ring.ZIndex = 1
    ring.Parent = crosshair
    local ringCorner = Instance.new("UICorner",ring)
    local ringStroke = Instance.new("UIStroke",ring)
    ringStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    function v45.applyCrosshair()
        local shape = settings.CrosshairShape
        local color = palette[settings.CrosshairColor][2]
        local alpha = 1-settings.CrosshairOpacity/100
        local radius = settings.CrosshairSize
        dot.Visible = shape == 2
        dot.BackgroundColor3,dot.BackgroundTransparency = color,alpha
        local dotSize = math.max(settings.CrosshairThickness,math.floor(radius/2))
        dot.Size = UDim2.fromOffset(dotSize,dotSize)
        ring.Visible = shape == 3 or shape == 5
        local side = radius*2
        if shape == 5 then side = math.max(4,math.floor(side/math.sqrt(2)+0.5)) end
        ring.Size = UDim2.fromOffset(side,side)
        ring.Rotation = shape == 5 and 45 or 0
        ringCorner.CornerRadius = shape == 5 and UDim.new(0,0) or UDim.new(1,0)
        ringStroke.Color,ringStroke.Thickness,ringStroke.Transparency = color,settings.CrosshairThickness,alpha
    end
    container = pages.Visuals
container = pages.LEGIT
    info("CUSTOM CROSSHAIR V2",26)
    local shapeNames = {"Cross","Dot","Circle","T Shape","Diamond"}
    local shapeButton = button("CROSSHAIR SHAPE",function()
        settings.CrosshairShape = settings.CrosshairShape%#shapeNames+1
        refreshControls()
    end)
    table.insert(refreshers,function()
        local names = settings.Language == "ES" and {"Cruz","Punto","Circulo","Forma T","Rombo"} or shapeNames
        shapeButton.Text = "CROSSHAIR SHAPE: "..names[settings.CrosshairShape]
    end)
    slider("CrosshairThickness","Crosshair thickness",1,6,1," px")
    slider("CrosshairGap","Crosshair gap",0,18,1," px")
    slider("CrosshairOpacity","Crosshair opacity",10,100,5,"%")
    button("RESET CROSSHAIR V2",function()
        for _,key in ipairs({"CrosshairShape","CrosshairThickness","CrosshairGap","CrosshairOpacity","CrosshairSize","CrosshairColor"}) do settings[key]=defaults[key] end
        refreshControls()
    end)
    info("Circle and diamond use size and thickness; gap applies to cross and T. Visual overlays are hidden in Safe Mode.",70)

    -- Configuration import/export. Data only, no execution, no gameplay state.
    container = pages.Settings
    info("CONFIG EXPORT / IMPORT",26)
    local configText = textBox("Paste visual configuration JSON here", true, 146)
    local configStatus = info("Only visual preferences and UI shortcuts are exported. No scripts or active gameplay state.",65)
    local function encodeConfig()
        return HttpService:JSONEncode({format="PrivateHubVisualConfig",version=1,preferences=normalizedPreferences(settings)})
    end
    local function decodeConfig(raw)
        if type(raw)~="string" or #raw==0 or #raw>32768 then return nil,"Invalid size (1-32768 bytes)" end
        local ok,data=pcall(function() return HttpService:JSONDecode(raw) end)
        if not ok or type(data)~="table" then return nil,"Invalid JSON" end
        if data.format~="PrivateHubVisualConfig" or data.version~=1 or type(data.preferences)~="table" then return nil,"Unsupported config format" end
        local known = 0
        for _,k in ipairs(preferenceKeys) do if data.preferences[k]~=nil then known=known+1 end end
        if known==0 then return nil,"No recognized preferences" end
        -- Require known typed values; normalization clamps ranges and drops unknown keys.
        for _,k in ipairs(preferenceKeys) do
            local value=data.preferences[k]
            if value~=nil and type(value)~=type(defaults[k]) then return nil,"Invalid type: "..k end
        end
        return normalizedPreferences(data.preferences)
    end
    button("EXPORT VISUAL CONFIG",function()
        local ok,result=pcall(encodeConfig)
        if not ok then configStatus.Text="Export failed";record(result,true);return end
        configText.Text=result
        configStatus.Text="JSON ready. Select and copy the text manually."
    end)
    button("IMPORT VISUAL CONFIG",function()
        local data,err=decodeConfig(configText.Text)
        if not data then configStatus.Text=err;record("Config import: "..err,true);return end
        v45.observe(true)
        local before=snapshot()
        local auto=settings.AutoSave
        applyPreferences(data)
        settings.AutoSave=auto
        applyTheme()
        v45.observe(true)
        configStatus.Text=samePreferences(before,snapshot()) and "Configuration unchanged" or "Visual configuration imported. Undo available."
        record("Visual configuration imported")
    end)
    button("CLEAR CONFIG TEXT",function() configText.Text="" end)
    info("PREFERENCE HISTORY",26)
    local historyLabel=info("Undo: 0 | Redo: 0",30)
    local function historyStatus()
        historyLabel.Text=string.format("Undo: %d | Redo: %d",#v45.undo,#v45.redo)
    end
    button("UNDO PREFERENCES",function()
        if not undoPreference() then configStatus.Text="Nothing to undo" else configStatus.Text="Preferences restored" end
        historyStatus()
    end)
    button("REDO PREFERENCES",function()
        if not redoPreference() then configStatus.Text="Nothing to redo" else configStatus.Text="Preferences restored" end
        historyStatus()
    end)
    button("CLEAR PREFERENCE HISTORY",function()
        clearTable(v45.undo);clearTable(v45.redo)
        v45.committed,v45.observed=snapshot(),snapshot()
        v45.changedAt=nil;historyStatus()
    end)
    info("30 edits per direction, grouped during slider movement. History is session-only. Auto Save is not changed by Undo or Import.",75)

    -- Performance alerts: sustained threshold violations, 30-second cooldown.
    container=pages.Stats
    info("PERFORMANCE ALERTS",26)
    visualToggle("PerformanceAlerts","Performance Alerts")
    slider("AlertFPS","Low FPS threshold",15,120,5," FPS")
    slider("AlertPing","High ping threshold",50,400,10," ms")
    local alertLabel=info("Alerts: OFF",58)
    local function checkAlert(key,condition,message)
        local state=v45.alerts[key] or {count=0,last=-math.huge}
        v45.alerts[key]=state
        state.count=condition and (state.count+1) or 0
        if state.count>=3 and os.clock()-state.last>=30 then
            state.last=os.clock()
            record(message)
            if v44.notify then v44.notify(message) end
        end
    end
    local function parsePing()
        local n=tonumber(v44.lastPing:match("(%d+)%s*ms"))
        if n and n>=0 then return n end
        return nil
    end
    info("SESSION REPORT",26)
    local reportText=textBox("Session report will appear here",true,165)
    local function generateReport()
        local fps="FPS: unavailable"
        if v44.sampleMin and v44.totalTime>0 then
            fps=string.format("FPS min/avg/max: %.0f / %.0f / %.0f",v44.sampleMin,v44.totalFrames/v44.totalTime,v44.sampleMax)
        end
        local ping="Ping: unavailable"
        if v45.pingCount>0 then
            ping=string.format("Ping min/avg/max: %.0f / %.0f / %.0f ms (%d samples)",v45.pingMin,v45.pingTotal/v45.pingCount,v45.pingMax,v45.pingCount)
        end
        local text=table.concat({"OMEGA HUB  V5.3 | SESSION REPORT","Session: "..sessionDuration(),"Stats window: "..duration(os.clock()-(v45.statsReset or v44.started)),fps,ping,v44.lastMemory,"Errors: "..diagnostics.errors,"Safe Mode: "..(v45.safe and "ON" or "OFF")},"\n")
        if settings.Language=="ES" then
            local translations={{"SESSION REPORT","INFORME DE SESION"},{"Session:","Sesion:"},{"Stats window:","Periodo de medicion:"},{"unavailable","no disponible"},{"samples","muestras"},{"Memory:","Memoria:"},{"Errors:","Errores:"},{"Safe Mode:","Modo seguro:"},{"min/avg/max","min/media/max"}}
            for _,pair in ipairs(translations) do text=text:gsub(pair[1],pair[2]) end
        end
        return text
    end
    button("GENERATE SESSION REPORT",function() reportText.Text=generateReport() end)
    button("CLEAR SESSION REPORT",function() reportText.Text="" end)
    info("Report uses local measurements since launch or the last statistics reset. No game outcomes are recorded.",65)

    -- Dependency check, without executing gameplay or writing files.
    container=pages.Settings
    info("SYSTEM CHECK",26)
    local systemLabel=info("Run checks for interface and preferences. No gameplay or executor validation.",100)
    local function systemCheck()
        local passed,total=0,0
        local result={}
        local function check(name,fn)
            total=total+1
            local ok,value=pcall(fn)
            if ok and value==true then passed=passed+1;table.insert(result,"OK: "..name)
            else table.insert(result,"FAIL: "..name) end
        end
        check("GUI",function() return gui.Parent~=nil and frame.Parent==gui end)
        check("Pages",function() for _,name in ipairs(tabNames) do if not pages[name] or not tabButtons[name] then return false end end return true end)
        check("Touch / resize controls",function() return grip.Parent==frame and quickBar.Parent==gui and reopen.Parent==gui end)
        check("Visual configuration JSON",function() local decoded=decodeConfig(encodeConfig());return decoded~=nil and samePreferences(decoded,normalizedPreferences(settings)) end)
        check("Preference whitelist",function() local sample=normalizedPreferences({Aimbot=true,Ragebot=true,Fly=true,MenuWidth=9999});return sample.Aimbot==nil and sample.Ragebot==nil and sample.Fly==nil and sample.MenuWidth==760 end)
        check("Safe Mode state",function() if not v45.safe then return true end for name in pairs(buttons) do if settings[name] then return false end end return true end)
        check("Crosshair objects",function() return dot.Parent==crosshair and ring.Parent==crosshair end)
        check("Services",function() return Players~=nil and UIS~=nil and RunService~=nil and HttpService~=nil end)
        local disk=type(readfile)=="function" and type(writefile)=="function"
        local header=string.format("SYSTEM CHECK: %d/%d\nDisk API (optional): %s\n",passed,total,disk and "detected" or "unavailable")
        systemLabel.Text=header..table.concat(result,"\n")
        systemLabel.Size=UDim2.new(1,-7,0,260)
        record(string.format("UI system check %d/%d (not a gameplay test)",passed,total),passed~=total)
    end
    v45.systemCheck=systemCheck
    button("RUN SYSTEM CHECK",systemCheck)

    -- Language switch. Stable preference and catalog identifiers are never translated.
    -- UI labels and new help text are localized; free-form logs and player names remain intact.
    info("LANGUAGE",26)
    local languageButton=button("LANGUAGE: EN",function()
        settings.Language=settings.Language=="EN" and "ES" or "EN"
        refreshControls()
    end)
    info("CHANGELOG",26)
    local changelog=info("V4.7 | HUD, camera, lighting, presets, ping graph, session history, fonts, tabs, backup, sounds, animations.\nV4.5 | Dashboard, Safe Mode, quick access, resize, compact mode, touch, JSON exchange, Undo/Redo, Crosshair V2, alerts, reports, System Check, EN/ES.\nV4.4 | Profiles, favorites, search, performance graph, themes.\nV4.3 | Diagnostics, independent selectors, themes and Lua syntax.\nV4.2 | Independent selectors.\nV4.1 | Ragebot.\nV4.0 | Original hub.",225)
    table.insert(refreshers,function()
        languageButton.Text="LANGUAGE: "..settings.Language
        changelog.Text=settings.Language=="ES" and "V4.7 | HUD, camara, iluminacion, graficos, fuentes, pestanas, copias, sonidos y animaciones.\nV4.5 | Inicio, modo seguro, acceso rapido, tamano, modo compacto, tactil, JSON, deshacer/rehacer, mira V2, alertas, informes, revision del sistema y EN/ES.\nV4.4 | Perfiles, favoritos, busqueda, grafico y temas.\nV4.3 | Diagnostico, selectores, temas y sintaxis Lua.\nV4.2 | Selectores independientes.\nV4.1 | Ragebot.\nV4.0 | Hub original." or "V4.7 | HUD, camera, lighting, graphs, fonts, tabs, backup, sounds and animations.\nV4.5 | Dashboard, Safe Mode, quick access, resize, compact mode, touch, JSON exchange, Undo/Redo, Crosshair V2, alerts, reports, System Check, EN/ES.\nV4.4 | Profiles, favorites, search, performance graph, themes.\nV4.3 | Diagnostics, independent selectors, themes and Lua syntax.\nV4.2 | Independent selectors.\nV4.1 | Ragebot.\nV4.0 | Original hub."
    end)
    local es={
        ["HUD EDITOR"]="EDITOR HUD",["PING HISTORY"]="HISTORIAL PING",["SESSION HISTORY"]="HISTORIAL SESIONES",["CONFIG BACKUP / RECOVERY"]="COPIA / RECUPERACION",["CUSTOM FONTS"]="TIPOGRAFIAS",["CUSTOM TABS"]="PESTANAS",["UI Animations"]="Animaciones UI",["Loading Screen"]="Pantalla de carga",["Auto Diagnostics"]="Diagnostico automatico",["RGB Crosshair"]="Mira RGB",["Home"]="Inicio",["Main"]="Principal",["Visuals"]="Visual",["Stats"]="Datos",["Menu"]="Menu",["Settings"]="Ajustes",["Search"]="Buscar",["Favorites"]="Favoritos",
        ["CAMERA SETTINGS"]="AJUSTES DE CAMARA",["Custom Camera FOV"]="FOV de camara",["Camera FOV value"]="Angulo FOV",["RESET CAMERA FOV"]="RESTAURAR FOV",["DASHBOARD"]="INICIO",["SAFE MODE"]="MODO SEGURO",["OPEN FAVORITES"]="ABRIR FAVORITOS",["OPEN PERFORMANCE"]="ABRIR RENDIMIENTO",["OPEN VISUAL SETTINGS"]="AJUSTES VISUALES",["OPEN SETTINGS"]="ABRIR AJUSTES",["OPEN SEARCH"]="ABRIR BUSQUEDA",["OPEN HUB"]="ABRIR HUB",
        ["WINDOW & ACCESSIBILITY"]="VENTANA Y ACCESIBILIDAD",["Quick Access"]="Acceso rapido",["Compact Mode"]="Modo compacto",["Menu width"]="Ancho del menu",["Menu height"]="Alto del menu",["RESET WINDOW SIZE"]="RESTAURAR TAMANO",
        ["CUSTOM CROSSHAIR V2"]="MIRA PERSONALIZADA V2",["CROSSHAIR SHAPE"]="FORMA DE MIRA",["Crosshair thickness"]="Grosor de mira",["Crosshair gap"]="Separacion de mira",["Crosshair opacity"]="Opacidad de mira",["RESET CROSSHAIR V2"]="RESTAURAR MIRA V2",
        ["CONFIG EXPORT / IMPORT"]="EXPORTAR / IMPORTAR CONFIG",["EXPORT VISUAL CONFIG"]="EXPORTAR CONFIG VISUAL",["IMPORT VISUAL CONFIG"]="IMPORTAR CONFIG VISUAL",["CLEAR CONFIG TEXT"]="BORRAR TEXTO CONFIG",["PREFERENCE HISTORY"]="HISTORIAL DE AJUSTES",["UNDO PREFERENCES"]="DESHACER AJUSTES",["REDO PREFERENCES"]="REHACER AJUSTES",["CLEAR PREFERENCE HISTORY"]="BORRAR HISTORIAL",["Undo"]="Deshacer",["Redo"]="Rehacer",
        ["PERFORMANCE ALERTS"]="ALERTAS DE RENDIMIENTO",["Performance Alerts"]="Alertas de rendimiento",["Low FPS threshold"]="Umbral FPS bajos",["High ping threshold"]="Umbral ping alto",["Alerts"]="Alertas",["SESSION REPORT"]="INFORME DE SESION",["GENERATE SESSION REPORT"]="GENERAR INFORME",["CLEAR SESSION REPORT"]="BORRAR INFORME",
        ["SYSTEM CHECK"]="REVISION DEL SISTEMA",["RUN SYSTEM CHECK"]="REVISAR SISTEMA",["LANGUAGE"]="IDIOMA",["CHANGELOG"]="HISTORIAL DE VERSIONES",
        ["CLEAR TARGET"]="BORRAR OBJETIVO",["CLEAR RAGEBOT TARGET"]="BORRAR OBJETIVO RAGEBOT",["TARGET"]="OBJETIVO",["RAGEBOT TARGET"]="OBJETIVO RAGEBOT",["FLY SPEED"]="VELOCIDAD VUELO",
        ["Show FOV"]="Mostrar FOV",["FOV radius"]="Radio FOV",["FOV Color"]="Color FOV",["Crosshair"]="Mira",["Crosshair size"]="Tamano mira",["Crosshair Color"]="Color mira",["RGB Border"]="Borde RGB",["Menu opacity"]="Opacidad menu",["THEME"]="TEMA",["MINIMIZE"]="MINIMIZAR",["SAVE VISUAL SETTINGS"]="GUARDAR AJUSTES VISUALES",["RESET SETTINGS"]="RESTAURAR AJUSTES",["CLOSE EVERYTHING"]="CERRAR TODO",
        ["KEYBINDS"]="ATAJOS",["SHOW MENU"]="MOSTRAR MENU",["RAGEBOT MANUAL"]="RAGEBOT MANUAL",["RESET KEYBINDS"]="RESTAURAR ATAJOS",["TEST MODE"]="MODO PRUEBAS",["TEST MODE (STUDIO ONLY)"]="MODO PRUEBAS (STUDIO)",["RUN UI SELF-TEST"]="PROBAR INTERFAZ",
        ["PERFORMANCE"]="RENDIMIENTO",["DIAGNOSTICS"]="DIAGNOSTICO",["REFRESH DIAGNOSTICS"]="ACTUALIZAR DIAGNOSTICO",["CLEAR LOG"]="BORRAR REGISTRO",["LOG: OLDER"]="REGISTRO: ANTERIOR",["LOG: NEWER"]="REGISTRO: SIGUIENTE",["LOG: ALL / ERRORS"]="REGISTRO: TODO / ERRORES",["ADVANCED STATS"]="ESTADISTICAS AVANZADAS",["RESET PERFORMANCE STATS"]="REINICIAR ESTADISTICAS",["Session"]="Sesion",["Memory"]="Memoria",
        ["CUSTOM THEME / UI"]="TEMA PERSONALIZADO / UI",["UI scale"]="Escala UI",["Background HEX (#RRGGBB)"]="Fondo HEX (#RRGGBB)",["Button HEX (#RRGGBB)"]="Boton HEX (#RRGGBB)",["Accent HEX (#RRGGBB)"]="Acento HEX (#RRGGBB)",["APPLY CUSTOM THEME"]="APLICAR TEMA",["CUSTOM HUD"]="HUD PERSONALIZADO",["Performance HUD"]="HUD de rendimiento",["HUD POSITION"]="POSICION HUD",["HUD scale"]="Escala HUD",["V4.5 PREFERENCES"]="PREFERENCIAS V4.5",["Performance Mode"]="Modo rendimiento",["Notifications"]="Notificaciones",["Auto Save"]="Autoguardado",
        ["VISUAL PROFILES (3 SLOTS)"]="PERFILES VISUALES (3)",["SAVE PROFILE"]="GUARDAR PERFIL",["LOAD PROFILE"]="CARGAR PERFIL",["DELETE PROFILE"]="BORRAR PERFIL",["PREVIOUS PAGE"]="PAGINA ANTERIOR",["NEXT PAGE"]="PAGINA SIGUIENTE",["CLEAR FAVORITES"]="BORRAR FAVORITOS",["FAVORITES | up to 20 shortcuts"]="FAVORITOS | hasta 20 accesos",["SEARCH ALL CONTROLS"]="BUSCAR CONTROLES",
        ["Search functions..."]="Buscar funciones...",["Profile name"]="Nombre del perfil",["Paste visual configuration JSON here"]="Pega aqui el JSON de ajustes",["Session report will appear here"]="El informe aparecera aqui",
        ["Drag the title to move; drag the lower-right handle to resize. Touch and mouse supported."]="Arrastra el titulo para mover o la esquina inferior derecha para redimensionar. Raton y pantalla tactil.",
        ["Circle and diamond use size and thickness; gap applies to cross and T. Visual overlays are hidden in Safe Mode."]="Circulo y rombo usan tamano y grosor; la separacion afecta a cruz y T. El modo seguro oculta las miras.",
        ["Only visual preferences and UI shortcuts are exported. No scripts or active gameplay state."]="Solo se exportan ajustes visuales y atajos. No se exportan scripts ni funciones activas.",
        ["30 edits per direction, grouped during slider movement. History is session-only. Auto Save is not changed by Undo or Import."]="30 cambios por direccion, agrupados al arrastrar. Historial de esta sesion. Deshacer e importar respetan el autoguardado.",
        ["Report uses local measurements since launch or the last statistics reset. No game outcomes are recorded."]="El informe usa mediciones locales desde el inicio o ultimo reinicio de estadisticas. No registra resultados de juego.",
        ["Run checks for interface and preferences. No gameplay or executor validation."]="Comprueba la interfaz y preferencias. No valida el juego ni el ejecutor.",
        ["JSON ready. Select and copy the text manually."]="JSON preparado. Selecciona y copia el texto manualmente.",
        ["Visual configuration imported. Undo available."]="Configuracion visual importada. Puedes deshacer.",["Configuration unchanged"]="Configuracion sin cambios",["Nothing to undo"]="Nada que deshacer",["Nothing to redo"]="Nada que rehacer",["Preferences restored"]="Ajustes restaurados",
        ["Pauses RGB border and refreshes graph, diagnostics and HUD less often. Does not change game graphics or combat settings."]="Pausa el borde RGB y reduce la frecuencia del grafico, diagnostico y HUD. No cambia los graficos del juego.",
        ["Auto Save writes changed visual preferences only, after they have settled. No combat toggles or target selections are saved."]="Autoguardado conserva solo los ajustes visuales cuando se estabilizan. No guarda funciones activas ni objetivos."
    }
    local en={
        ["FPS: promedio local de renderizado. Ping: estadistica de red si Roblox la facilita."]="FPS: local render average. Ping: network statistic when available from Roblox.",
        ["Selecciona un atajo para cambiarlo. Guardar conserva los cambios."]="Select a shortcut to edit it. Save to preserve changes.",
        ["Prueba de interfaz y configuracion en Studio. No prueba la API de RIVALS ni del executor."]="Studio interface and configuration test. Does not test RIVALS or executor APIs.",
        ["Guarda preferencias visuales y atajos; nunca activa funciones de juego al cargar. JSON depende de la API local disponible."]="Saves visual preferences and shortcuts; never enables gameplay on load. JSON requires a local file API."
    }
    local function translate(value)
        local map=settings.Language=="ES" and es or en
        local exact=map[value]
        if exact then return exact end
        -- Translate only leading known labels, not arbitrary content or player names.
        local prefix,suffix=value:match("^(.-)(%s*:%s*.*)$")
        if prefix and map[prefix] then return map[prefix]..suffix end
        return value
    end
    local localized=setmetatable({},{__mode="k"})
    local function localizeObject(obj,property)
        local properties=localized[obj]
        if not properties then properties={};localized[obj]=properties end
        local state=properties[property]
        if not state then state={};properties[property]=state end
        local current=obj[property]
        if current~=state.rendered then state.raw=current end
        if state.raw==nil then state.raw=current end
        local rendered=translate(state.raw)
        state.rendered=rendered
        if current~=rendered then obj[property]=rendered end
    end
    local function watchObject(obj)
        local property
        if obj:IsA("TextBox") then property="PlaceholderText"
        elseif obj:IsA("TextButton") or obj:IsA("TextLabel") then property="Text" end
        if not property then return end
        -- Player dropdown choices and arbitrary event logs must retain their literal text.
        if obj==logLabel or obj==diagLabel or obj.Parent and obj.Parent.Name=="PlayerDropdown" then return end
        if localized[obj] then return end
        localizeObject(obj,property)
        connect(obj:GetPropertyChangedSignal(property),function() localizeObject(obj,property) end)
    end
    v47.watchObject=watchObject
    for _,obj in ipairs(gui:GetDescendants()) do watchObject(obj) end
    -- Controls are built once. Runtime dropdown player names deliberately stay untouched.
    local previousLanguage=settings.Language
    table.insert(refreshers,function()
        if previousLanguage~=settings.Language then
            previousLanguage=settings.Language
            for obj,properties in pairs(localized) do
                if obj.Parent then for property in pairs(properties) do localizeObject(obj,property) end end
            end
        end
    end)

    function v45.tick()
        v45.observe(false)
        if frame.Visible and selectedTab=="Settings" then historyStatus() end
        local ping=parsePing()
        if ping then
            v45.pingCount=v45.pingCount+1
            v45.pingTotal=v45.pingTotal+ping
            v45.pingMin=math.min(v45.pingMin or ping,ping)
            v45.pingMax=math.max(v45.pingMax or ping,ping)
        end
        if settings.PerformanceAlerts then
            local low=v44.lastFps~=nil and v44.lastFps<settings.AlertFPS
            local high=ping~=nil and ping>settings.AlertPing
            checkAlert("fps",low,string.format("Low FPS: %.0f",v44.lastFps or 0))
            checkAlert("ping",high,string.format("High ping: %.0f ms",ping or 0))
            if frame.Visible and selectedTab=="Stats" then
                alertLabel.Text=string.format("Alerts: ON | FPS %s | Ping %s",low and "LOW" or "OK",ping==nil and "N/A" or (high and "HIGH" or "OK"))
            end
        else
            if next(v45.alerts) then clearTable(v45.alerts) end
            if frame.Visible and selectedTab=="Stats" then alertLabel.Text="Alerts: OFF" end
        end
        v45.refreshDashboard()
    end
    refreshQuickAccess()
    v45.refreshDashboard()
end


-- V4.7: native visual tools and UI extensions.
-- Scene controls are opt-in, Studio-only and never stored as active preferences.
do
    local Lighting = game:GetService("Lighting")
    local TweenService = game:GetService("TweenService")
    local SoundService = game:GetService("SoundService")
    local scene = {zoom=false, lighting=false, fullbright=false, correction=false, cinema=false}
    local savedLighting, appliedLighting = {}, {}
    local zoomSaved, zoomApplied, correction, shot
    local sceneRefresh = {}
    local function connect(signal, callback)
        table.insert(connections, signal:Connect(function(...)
            if not active then return end
            local ok, err=pcall(callback,...)
            if not ok then record("V4.7 UI: "..tostring(err),true) end
        end))
    end
    local function allowScene()
        return not v45.safe and not testMode and active
    end
    local function sceneToggle(key,label)
        local control=button(label,function()
            if not scene[key] and not allowScene() then
                record("Scene controls: turn Safe Mode and Test Mode off")
                if v44.notify then v44.notify("Exit Safe / Test Mode first") end
                return
            end
            if not scene[key] and (key == "cinema" or key == "zoom") then
                v48.v51.stopReplay()
                if v48.v5.camera then v48.v5.camera.StopCamera() end
                if v48.v5.motion then v48.v5.motion.BeginCamera() end
                if v48.v49.camera then v48.v49.camera.StopCamera() end
                if v48.v49.motion then v48.v49.motion.BeginCamera() end
                if v48.gameplay and v48.gameplay.StopCamera then v48.gameplay.StopCamera() end
            end
            scene[key]=not scene[key]
            refreshControls()
        end)
        sceneRefresh[#sceneRefresh+1]=function()
            control.Text=label..(scene[key] and " : ON" or " : OFF")
            control.BackgroundColor3=scene[key] and theme().on or theme().button
        end
        return control
    end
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
                if not correction then correction=Instance.new("ColorCorrectionEffect");correction.Name="PrivateHubV47Preview";correction.Parent=Lighting end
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
    container=pages.Main
container = pages.LEGIT
    info("V4.7 CAMERA / CLIENT",26)
    info("Scene changes are local and restored on exit. Safe Mode and Test Mode must be off.",74)
    sceneToggle("zoom","Custom Camera Zoom")
    slider("ZoomDistance","Camera zoom distance",1,50,1," studs")
    sceneToggle("cinema","Cinematic Mode")
    slider("CinemaSeconds","Pan duration",5,30,1," s")
    slider("CinemaAngle","Pan angle",5,45,5," deg")
    info("Cinematic Mode is a smooth camera pan from the current view, ending automatically at its original view.",62)
    button("RESTORE CAMERA AND SCENE",function() settings.CustomCameraFOV=false;styleToggle("CustomCameraFOV");v47.stopScene();refreshControls() end)
    connect(workspace:GetPropertyChangedSignal("CurrentCamera"),function() v47.applyScene() end)
    container=pages.Visuals
container = pages.WORLD
    info("V4.7 SCENE / CLIENT",26)
    sceneToggle("lighting","Custom Lighting")
    slider("SceneBrightness","Lighting brightness",0,5,1,"")
    slider("SceneHour","Lighting hour",0,23,1," h")
    sceneToggle("fullbright","Fullbright (local)")
    sceneToggle("correction","Color Correction")
    slider("CCBr","Color brightness",-100,100,5,"%")
    slider("CCContrast","Color contrast",-100,100,5,"%")
    slider("CCSaturation","Color saturation",-100,100,5,"%")
    button("RESTORE SCENE",function() v47.stopScene();refreshControls() end)
    -- Crosshair presets contain only visual parameters; no gameplay or camera state.
container = pages.LEGIT
    info("CROSSHAIR PRESETS / RGB",26)
    visualToggle("RGBCrosshair","RGB Crosshair")
    slider("RGBSpeed","RGB crosshair speed",25,200,25,"%")
    local presetSlot=1
    local presetButton
    local function presetRefresh()
        presetButton.Text="CROSSHAIR PRESET "..presetSlot..(settings["CrosshairPreset"..presetSlot]=="" and ": EMPTY" or ": SAVED")
    end
    presetButton=button("CROSSHAIR PRESET",function() presetSlot=presetSlot%3+1;presetRefresh() end)
    table.insert(refreshers,presetRefresh)
    button("SAVE CROSSHAIR PRESET",function() settings["CrosshairPreset"..presetSlot]=v47.encodePreset(normalizedPreferences(settings));refreshControls() end)
    button("LOAD CROSSHAIR PRESET",function()
        local p=v47.parsePreset(settings["CrosshairPreset"..presetSlot])
        if not p then v44.notify("Crosshair preset is empty");return end
        for k,v in pairs(p) do settings[k]=v end
        refreshControls()
    end)
    button("DELETE CROSSHAIR PRESET",function() settings["CrosshairPreset"..presetSlot]="";refreshControls() end)
    local function colorCrosshair(color)
        for _,line in ipairs(crossLines) do line.BackgroundColor3=color end
        local dot=crosshair:FindFirstChild("CenterDot")
        if dot then dot.BackgroundColor3=color end
        local outline=crosshair:FindFirstChild("Outline")
        local st=outline and outline:FindFirstChildOfClass("UIStroke")
        if st then st.Color=color end
    end
    local function restoreCrossColor() colorCrosshair(palette[settings.CrosshairColor][2]) end
    -- Ping history: real samples, gaps when Roblox does not expose ping.
    container=pages.Stats
    info("PING HISTORY",26)
    local pingCaption=info("Ping history: waiting for samples",42)
    local pingGraph=Instance.new("Frame")
    ui.pingChart=pingGraph
    layoutOrder=layoutOrder+1;pingGraph.LayoutOrder=layoutOrder
    pingGraph.Size=UDim2.new(1,-7,0,110);pingGraph.ClipsDescendants=true;pingGraph.BorderSizePixel=0
    themePart(pingGraph,"BackgroundColor3","holder");pingGraph.ZIndex=4;pingGraph.Parent=container
    Instance.new("UICorner",pingGraph).CornerRadius=UDim.new(0,7)
    local pingHistory,bars={},{}
    for i=1,48 do
        local bar=Instance.new("Frame");bar.AnchorPoint=Vector2.new(0,1)
        bar.Position=UDim2.new((i-1)/48,1,1,-2);bar.Size=UDim2.new(1/48,-2,0,0)
        bar.BorderSizePixel=0;bar.Visible=false;bar.ZIndex=5
        themePart(bar,"BackgroundColor3","accent");bar.Parent=pingGraph;bars[i]=bar
    end
    local function drawPing()
        if not frame.Visible or selectedTab~="Stats" then return end
        local max,count=50,0
        for _,sample in ipairs(pingHistory) do if sample then max=math.max(max,sample);count=count+1 end end
        max=math.ceil(max/50)*50
        pingCaption.Text=string.format("PING HISTORY: %d/48 valid | 0-%d ms | %s",count,max,v44.lastPing)
        local offset=48-#pingHistory
        for i,b in ipairs(bars) do
            local sample=pingHistory[i-offset];b.Visible=type(sample)=="number"
            if b.Visible then b.Size=UDim2.new(1/48,-2,0,math.max(1,math.floor(106*clamp(sample/max,0,1)))) end
        end
    end
    function v47.resetPing() clearTable(pingHistory);drawPing() end
    -- Four independent HUD widgets. X/Y are normalized screen coordinates.
    container=pages.Menu
    info("HUD EDITOR",26)
    visualToggle("HUDEditor","Independent HUD widgets")
    info("Turn on Performance HUD and Independent HUD widgets. Drag each indicator or adjust its X/Y position here.",66)
    local widgets={}
    local function duration(seconds)
        seconds=math.max(0,math.floor(seconds))
        return string.format("%02d:%02d:%02d",math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60)
    end
    local hudDrag
    for _,name in ipairs({"FPS","Ping","Memory","Session"}) do
        local k=name
        visualToggle("HUDShow"..k,"HUD "..k)
        slider("HUD"..k.."X",k.." horizontal position",0,100,1,"%")
        slider("HUD"..k.."Y",k.." vertical position",0,100,1,"%")
        local widget=Instance.new("TextLabel")
        widget.Name="V47HUD"..k;widget.Size=UDim2.fromOffset(148,32);widget.AnchorPoint=Vector2.new(0.5,0.5)
        widget.TextSize=12;widget.Font=Enum.Font.GothamBold;widget.TextColor3=Color3.new(1,1,1)
        widget.Active=true;widget.TextTruncate=Enum.TextTruncate.AtEnd;widget.ZIndex=8;widget.Visible=false
        widget.BackgroundTransparency=0.15;themePart(widget,"BackgroundColor3","holder");widget.Parent=gui
        Instance.new("UICorner",widget).CornerRadius=UDim.new(0,6);widgets[k]=widget
        connect(widget.InputBegan,function(input)
            if not frame.Visible or hudDrag then return end
            if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
                hudDrag={input=input,key=k,start=input.Position,originX=settings["HUD"..k.."X"],originY=settings["HUD"..k.."Y"]}
            end
        end)
    end
    local function refreshWidgets()
        local cam=workspace.CurrentCamera
        local screen=cam and cam.ViewportSize or gui.AbsoluteSize
        if screen.X<=0 or screen.Y<=0 then return end
        local base=gui:FindFirstChild("V44PerformanceHUD")
        if base and settings.HUDEditor then base.Visible=false end
        local scale=settings.HUDScale/100
        local w,h=math.min(screen.X,148*scale),math.min(screen.Y,32*scale)
        local values={FPS=v44.lastFps and string.format("FPS: %.0f",v44.lastFps) or "FPS: --",Ping=v44.lastPing,Memory=v44.lastMemory,Session="Session: "..duration(os.clock()-v44.started)}
        for key,obj in pairs(widgets) do
            obj.Visible=settings.HUDEnabled and settings.HUDEditor and settings["HUDShow"..key]
            if obj.Visible then
                obj.Size=UDim2.fromOffset(w,h)
                local x=clamp(screen.X*settings["HUD"..key.."X"]/100,w/2,screen.X-w/2)
                local y=clamp(screen.Y*settings["HUD"..key.."Y"]/100,h/2,screen.Y-h/2)
                obj.Position=UDim2.fromOffset(x,y);obj.Text=values[key]
            end
        end
    end
    connect(UIS.InputChanged,function(input)
        if not hudDrag then return end
        local d=hudDrag
        if not ((d.input.UserInputType==Enum.UserInputType.Touch and d.input==input) or (d.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement)) then return end
        local cam=workspace.CurrentCamera;if not cam then return end
        local screen=cam.ViewportSize;if screen.X<=0 or screen.Y<=0 then return end
        local delta=input.Position-d.start
        settings["HUD"..d.key.."X"]=clamp(math.floor(d.originX+100*delta.X/screen.X+0.5),0,100)
        settings["HUD"..d.key.."Y"]=clamp(math.floor(d.originY+100*delta.Y/screen.Y+0.5),0,100)
        refreshWidgets()
    end)
    connect(UIS.InputEnded,function(input)
        if hudDrag and (input==hudDrag.input or (hudDrag.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1)) then hudDrag=nil;refreshControls() end
    end)
    connect(UIS.WindowFocusReleased,function() if hudDrag then hudDrag=nil;refreshControls() end end)
    button("RESET HUD WIDGETS",function()
        for _,k in ipairs({"FPS","Ping","Memory","Session"}) do
            for _,suffix in ipairs({"X","Y"}) do local key="HUD"..k..suffix;settings[key]=defaults[key] end
            settings["HUDShow"..k]=true
        end
        refreshControls()
    end)
    local previousHUD=v44.refreshHUD
    function v44.refreshHUD() previousHUD();refreshWidgets() end
    -- Font styles preserve each original font and baseline size.
    info("CUSTOM FONTS",26)
    local fonts={"Original","Gotham","Arial","SourceSans"}
    local fontButton
    fontButton=button("CUSTOM FONT",function() settings.FontStyle=settings.FontStyle%#fonts+1;refreshControls() end)
    slider("FontScale","Font size",80,130,5,"%")
    local fontBase=setmetatable({},{__mode="k"})
    local previousFont,previousSize
    local function refreshFont()
        fontButton.Text="CUSTOM FONT: "..fonts[settings.FontStyle]
        if previousFont==settings.FontStyle and previousSize==settings.FontScale then return end
        previousFont,previousSize=settings.FontStyle,settings.FontScale
        for _,obj in ipairs(gui:GetDescendants()) do
            if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                if not fontBase[obj] then fontBase[obj]={font=obj.Font,size=obj.TextSize} end
                local base=fontBase[obj]
                local bold=base.font==Enum.Font.GothamBold or base.font==Enum.Font.SourceSansBold or base.font==Enum.Font.ArialBold
                local font=base.font
                if settings.FontStyle==2 then font=bold and Enum.Font.GothamBold or Enum.Font.Gotham
                elseif settings.FontStyle==3 then font=bold and Enum.Font.ArialBold or Enum.Font.Arial
                elseif settings.FontStyle==4 then font=bold and Enum.Font.SourceSansBold or Enum.Font.SourceSans end
                obj.Font=font;obj.TextSize=math.max(8,math.floor(base.size*settings.FontScale/100+0.5))
            end
        end
    end
    table.insert(refreshers,refreshFont)
    info("CUSTOM TABS",26)
    local tabPick=1
    local tabOrderButton,tabOrderLabel
    local function orderedTabs()
        local list={};for key in v47.normalizeOrder(settings.TabOrder):gmatch("[^,]+") do list[#list+1]=key end;return list
    end
    local function refreshTabs()
        local list=orderedTabs()
        for i,name in ipairs(list) do tabButtons[name].LayoutOrder=i end
        tabOrderButton.Text="SELECT TAB: "..list[tabPick]
        tabOrderLabel.Text=table.concat(list," > ")
    end
    tabOrderButton=button("SELECT TAB",function() tabPick=tabPick%#tabNames+1;refreshTabs() end)
    local function moveTab(delta)
        local list=orderedTabs();local nextIndex=clamp(tabPick+delta,1,#list)
        list[tabPick],list[nextIndex]=list[nextIndex],list[tabPick];tabPick=nextIndex
        settings.TabOrder=table.concat(list,",");refreshControls()
    end
    button("MOVE TAB UP",function() moveTab(-1) end)
    button("MOVE TAB DOWN",function() moveTab(1) end)
    button("RESET TAB ORDER",function() settings.TabOrder=defaults.TabOrder;tabPick=1;refreshControls() end)
    tabOrderLabel=info("",92);table.insert(refreshers,refreshTabs)
    -- Interface frequency limits RGB decoration only, never actual game FPS.
    info("UI PERFORMANCE / ANIMATION",26)
    slider("InterfaceHz","UI decoration FPS limit",5,60,5," Hz")
    visualToggle("UIAnimations","UI Animations")
    slider("AnimationSpeed","Animation speed",25,200,25,"%")
    visualToggle("LoadingScreen","Loading Screen")
    info("Loading Screen applies on next launch. UI FPS limit throttles RGB effects, not Roblox's rendering.",65)
    -- Notification history and optional user-provided Roblox audio asset.
    container=pages.Settings
    info("NOTIFICATION CENTER",26)
    local noticeLog={}
    local noticeLabel=info("No notifications yet",180)
    local function refreshNotices()
        local out={}
        for i=#noticeLog,math.max(1,#noticeLog-7),-1 do out[#out+1]=noticeLog[i] end
        noticeLabel.Text=#out>0 and table.concat(out,"\n") or "No notifications yet"
    end
    button("CLEAR NOTIFICATIONS",function() clearTable(noticeLog);refreshNotices() end)
    info("CUSTOM SOUNDS",26)
    visualToggle("InterfaceSound","Interface sounds")
    slider("SoundVolume","Interface sound volume",0,100,5,"%")
    local soundInput=Instance.new("TextBox");layoutOrder=layoutOrder+1;soundInput.LayoutOrder=layoutOrder
    soundInput.Size=UDim2.new(1,-7,0,36);soundInput.PlaceholderText="Approved Roblox audio asset ID (digits)"
    soundInput.Text=settings.SoundAsset;soundInput.ClearTextOnFocus=false;soundInput.TextSize=12;soundInput.Font=Enum.Font.Gotham
    soundInput.TextColor3=Color3.new(1,1,1);soundInput.ZIndex=4;themePart(soundInput,"BackgroundColor3","holder");soundInput.Parent=container
    Instance.new("UICorner",soundInput).CornerRadius=UDim.new(0,7)
    local sound=Instance.new("Sound");v47.notificationSound=sound;sound.Name="PrivateHubV51Notification";sound.Parent=SoundService
    local function playSound(force)
        if not (force or settings.InterfaceSound) or settings.SoundAsset=="" then return end
        sound.SoundId="rbxassetid://"..settings.SoundAsset;sound.Volume=settings.SoundVolume/100
        sound:Stop();sound:Play()
    end
    button("APPLY SOUND ID",function()
        local text=soundInput.Text:match("^%s*(%d*)%s*$")
        if not text or #text>18 then v44.notify("Invalid audio asset ID");return end
        settings.SoundAsset=text;refreshControls();v44.notify("Audio asset updated")
    end)
    button("PREVIEW SOUND",function() playSound(true) end)
    info("Use an audio asset that your own experience is permitted to play. Roblox controls asset availability.",60)
    table.insert(refreshers,function() if not soundInput:IsFocused() then soundInput.Text=settings.SoundAsset end end)
    local oldNotify=v44.notify
    local toastTween
    function v44.notify(text)
        if not active or not settings.Notifications then return end
        oldNotify(text)
        local stamp=os.date("%H:%M:%S")
        noticeLog[#noticeLog+1]=stamp.." | "..tostring(text):gsub("[%c]"," "):sub(1,120)
        if #noticeLog>50 then table.remove(noticeLog,1) end
        refreshNotices()
        local toast=gui:FindFirstChild("V44Notification")
        if toastTween then toastTween:Cancel();toastTween=nil end
        if toast then
            toast.BackgroundTransparency=0;toast.TextTransparency=0
            if settings.UIAnimations and not settings.PerformanceMode then
                toast.BackgroundTransparency=1;toast.TextTransparency=1
                toastTween=TweenService:Create(toast,TweenInfo.new(0.18*100/settings.AnimationSpeed),{BackgroundTransparency=0,TextTransparency=0})
                toastTween:Play()
            end
        end
        local ok,err=pcall(playSound,false);if not ok then record("Audio: "..tostring(err),true) end
    end
    -- Bounded session history for the same running Roblox environment.
    container=pages.Stats
    info("SESSION HISTORY",26)
    local sessions={}
    if type(_G.OmegaHubV53ClientSessions or _G.PrivateHubV51ClientSessions or _G.PrivateHubV5ClientSessions or _G.PrivateHubV49ClientSessions or _G.PrivateHubV48ClientSessions or _G.PrivateHubV47CombinedSessions or _G.PrivateHubV47VisualSessions)=="table" then
        local source=_G.OmegaHubV53ClientSessions or _G.PrivateHubV51ClientSessions or _G.PrivateHubV5ClientSessions or _G.PrivateHubV49ClientSessions or _G.PrivateHubV48ClientSessions or _G.PrivateHubV47CombinedSessions or _G.PrivateHubV47VisualSessions
        for i=math.max(1,#source-19),#source do
            if type(source[i])=="string" then sessions[#sessions+1]=source[i]:sub(1,240) end
        end
    end
    local sessionPage=1
    local historyLabel=info("",180)
    local function sessionHistory()
        local out={}
        local first=#sessions-(sessionPage-1)*4
        for i=first,math.max(1,first-3),-1 do if sessions[i] then out[#out+1]=sessions[i] end end
        historyLabel.Text=#out>0 and ("Past sessions | page "..sessionPage.."\n"..table.concat(out,"\n")) or "No completed sessions in this runtime. Close the Hub normally to record one."
    end
    button("OLDER SESSIONS",function() sessionPage=math.min(math.max(1,math.ceil(#sessions/4)),sessionPage+1);sessionHistory() end)
    button("NEWER SESSIONS",function() sessionPage=math.max(1,sessionPage-1);sessionHistory() end)
    button("CLEAR SESSION HISTORY",function() clearTable(sessions);_G.OmegaHubV53ClientSessions={};sessionPage=1;sessionHistory() end)
    sessionHistory()
    -- Config backup is data-only and session-local. Existing JSON export enables manual external copies.
    container=pages.Settings
    info("CONFIG BACKUP / RECOVERY",26)
    local backupStatus=info("Session backup only. Export visual JSON and keep it outside Roblox for later sessions.",66)
    button("CREATE CONFIG BACKUP",function()
        _G.OmegaHubV53ClientBackup=normalizedPreferences(settings)
        backupStatus.Text="Backup stored in this runtime"
    end)
    local function recover(source)
        if type(source)~="table" then backupStatus.Text="No valid snapshot in this runtime";return end
        if v45.observe then v45.observe(true) end
        local auto=settings.AutoSave
        applyPreferences(source);settings.AutoSave=auto;applyTheme()
        if v45.observe then v45.observe(true) end
        backupStatus.Text="Validated preferences restored. Undo available."
    end
    button("RECOVER CONFIG BACKUP",function() recover(_G.OmegaHubV53ClientBackup) end)
    button("RECOVER PREVIOUS SAVE",function() recover(_G.OmegaHubV53ClientPrevious) end)
    button("DELETE CONFIG BACKUP",function() _G.OmegaHubV53ClientBackup=nil;backupStatus.Text="Manual backup deleted" end)
    visualToggle("AutoDiagnostics","Auto Diagnostics")
    info("Runs the built-in interface and configuration checks at launch. It does not test external games or executors.",65)
    -- All changes participate in the existing preference normalization and UI refresh.
    table.insert(refreshers,function()
        for _,refresh in ipairs(sceneRefresh) do refresh() end
        if not settings.RGBCrosshair or settings.PerformanceMode or not settings.UIAnimations then restoreCrossColor() end
    end)
    local rainbowHue,animationElapsed=0,0
    local wasRainbow=false
    local loadingElapsed=0
    local loadingTween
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
        local rainbow=settings.RGBCrosshair and crosshair.Visible and not settings.PerformanceMode and settings.UIAnimations
        if rainbow then
            rainbowHue=(rainbowHue+dt*settings.RGBSpeed/500)%1
            animationElapsed=animationElapsed+dt
            if animationElapsed>=1/settings.InterfaceHz then animationElapsed=0;colorCrosshair(Color3.fromHSV(rainbowHue,0.85,1)) end
        elseif wasRainbow then restoreCrossColor() end
        wasRainbow=rainbow
        if v47.loading and v47.ready then
            loadingElapsed=loadingElapsed+dt
            if not settings.UIAnimations or settings.PerformanceMode then v47.loading:Destroy();v47.loading=nil
            elseif not loadingTween then
                v47.loading.Text="OMEGA HUB  V5.3\nReady"
                loadingTween=TweenService:Create(v47.loading,TweenInfo.new(0.45*100/settings.AnimationSpeed),{BackgroundTransparency=1,TextTransparency=1})
                loadingTween:Play()
            elseif loadingElapsed>=0.45*100/settings.AnimationSpeed+0.1 then v47.loading:Destroy();v47.loading=nil end
        end
    end
    function v47.sample()
        local value=tonumber(v44.lastPing:match("(%d+)%s*ms"))
        pingHistory[#pingHistory+1]=(value and value>=0) and value or false
        if #pingHistory>48 then table.remove(pingHistory,1) end
        drawPing()
    end
    function v47.startup()
        if settings.AutoDiagnostics and v45.systemCheck then
            local ok,err=pcall(v45.systemCheck)
            if not ok then record("Startup check: "..tostring(err),true) end
        end
        v47.ready=true
    end
    function v47.finish()
        v47.stopScene()
        if toastTween then toastTween:Cancel() end
        if loadingTween then loadingTween:Cancel() end
        sound:Destroy();v47.notificationSound=nil
        local avg=v44.totalTime>0 and string.format("%.0f FPS avg",v44.totalFrames/v44.totalTime) or "FPS n/a"
        local ping=v45.pingCount>0 and string.format("%.0f ms avg",v45.pingTotal/v45.pingCount) or "Ping n/a"
        sessions[#sessions+1]=string.format("%s | %s | %s | %s | %d errors",os.date("%Y-%m-%d %H:%M"),duration(os.clock()-v44.started),avg,ping,diagnostics.errors)
        if #sessions>20 then table.remove(sessions,1) end
        _G.OmegaHubV53ClientSessions=copyTable(sessions)
    end
    -- Register new labels with the existing bilingual label watcher.
    if v47.watchObject then for _,obj in ipairs(gui:GetDescendants()) do v47.watchObject(obj) end end
end


-- Extensions use the existing interface and lifecycle; no remote loader.
v48.menuOpen = function() return frame.Visible end
v48.context = {
    Players = Players, RunService = RunService, UIS = UIS, Player = me,
    Settings = settings, Gui = gui, Clamp = clamp, CopyTable = copyTable,
    Active = function() return active end,
    Enabled = function() return active and not v45.safe and not testMode end,
    Track = function(conn) table.insert(connections, conn); return conn end,
    Record = record,
    Notify = function(message) if v44.notify then v44.notify(message) else record(message) end end,
    Button = button, Info = info, Dropdown = createDropdown, Slider = slider,
    SetPage = function(name) assert(pages[name], "Unknown page"); container = pages[name] end,
    GetTarget = getTarget,
    MenuOpen = function() return frame.Visible end,
    CameraBusy = v48.automationBusy,
    MotionBusy = function() return v48.v5.motionOwner ~= nil end,
    BeforeMotionAction = function(reason)
        if v48.v5.motion then v48.v5.motion.CancelTransient(reason) end
    end,
    BeforeV49Movement = function(key, value)
        if v48.v5.motion then v48.v5.motion.OnV49Movement(key, value) end
    end,
    BeforeV49PositionChange = function(reason)
        if v48.v5.motion then v48.v5.motion.CancelTransient(reason) end
    end,
    SetCameraBusy = function(value) v48.cameraBusy = value == true; if value then v48.releaseInput() end end,
    StopFly = function() settings.Fly = false; styleToggle("Fly"); if stopFly then stopFly() end end,
    StopScene = function() if v47.stopScene then v47.stopScene() end end,
    SetSetting = function(key, value) settings[key] = value; styleToggle(key) end,
    Click = v48.click,
    Refresh = refreshControls,
    AddRefresher = function(fn) table.insert(refreshers, fn) end,
    Theme = theme,
    InputAllowed = v48.canInput
}

-- BEGIN extras_extension.lua
v48.extras = (
-- V4.8 client extras. Standard Lua syntax; Roblox client APIs are required.
-- No Drawing dependency, remote discovery, weapon-module patches, or fake unlocks.
function(ctx)
    local api = {}
    local Players, RunService, UIS = ctx.Players, ctx.RunService, ctx.UIS
    local me, settings, gui = ctx.Player, ctx.Settings, ctx.Gui
    local clamp = ctx.Clamp
    local alive = true
    local connections, visuals, partChoices, chanceChoices = {}, {}, {}, {}
    local buttons, errorTimes = {}, {}
    local espElapsed, uiElapsed, triggerElapsed = 0, 0, 0
    local wasEnabled = false
    local windowFocused = true
    local random = Random.new()

    local defaults = {
        TeamCheck = false, WallCheck = false, HitPart = "Head", HitChance = 100,
        AimSmoothness = 45, AimV2Smoothness = 65, Triggerbot = false,
        TriggerInterval = 150, ESPBox = true, ESPNames = true,
        ESPHealthBar = true, ESPHealthText = false, ESPDistance = true,
        ESPLookDirection = false, ESPSkeleton = false, ESPShowTeammates = false,
        ESPMaxDistance = 1500, ESPTextSize = 13, ESPVisibleColor = 3,
        ESPHiddenColor = 2, ESPTeammateColor = 4, ESPHighlight = true
    }
    for key, value in pairs(defaults) do
        if settings[key] == nil then settings[key] = value end
    end

    local colors = {
        {"White", Color3.fromRGB(245, 245, 255)},
        {"Red", Color3.fromRGB(255, 75, 100)},
        {"Green", Color3.fromRGB(85, 235, 135)},
        {"Blue", Color3.fromRGB(85, 165, 255)},
        {"Purple", Color3.fromRGB(185, 110, 255)},
        {"Yellow", Color3.fromRGB(255, 220, 90)}
    }

    local function track(connection)
        connections[#connections + 1] = connection
        ctx.Track(connection)
        return connection
    end

    local function enabled()
        return alive and ctx.Enabled()
    end

    local function isBusy()
        return ctx.CameraBusy and ctx.CameraBusy() or false
    end

    local function notify(message)
        ctx.Record(message)
        if ctx.Notify then ctx.Notify(message) end
    end

    local function limitedError(key, message)
        local now = os.clock()
        if not errorTimes[key] or now - errorTimes[key] > 5 then
            errorTimes[key] = now
            ctx.Record(message, true)
        end
    end

    local function characterParts(player)
        if not player or player == me or player.Parent ~= Players then return nil end
        local character = player.Character
        if not character or not character.Parent then return nil end
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then return nil end
        local root = character:FindFirstChild("HumanoidRootPart")
            or character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
        if not root or not root:IsA("BasePart") then return nil end
        return character, humanoid, root
    end

    local function sameTeam(player)
        -- Neutral players with no team are not automatically teammates.
        return me.Team ~= nil and player.Team ~= nil and not me.Neutral
            and not player.Neutral and me.Team == player.Team
    end

    local function bodyPart(character)
        local part = character:FindFirstChild("UpperTorso")
            or character:FindFirstChild("Torso")
            or character:FindFirstChild("HumanoidRootPart")
        return part and part:IsA("BasePart") and part or nil
    end

    function api.AimPart(player)
        local character = characterParts(player)
        if not character then return nil end
        local head = character:FindFirstChild("Head")
        if head and not head:IsA("BasePart") then head = nil end
        local body = bodyPart(character)
        if settings.HitPart == "Visible" then
            if ctx.SelectVisiblePart then return ctx.SelectVisiblePart(player) end
            return nil
        end
        if settings.HitPart == "Body" then return body or head end
        if settings.HitPart ~= "Random" then return head or body end
        local cached = partChoices[player]
        local now = os.clock()
        if cached and cached.character == character and cached.untilTime > now
            and cached.part and cached.part.Parent then
            return cached.part
        end
        local part = random:NextNumber() < 0.5 and (head or body) or (body or head)
        partChoices[player] = {character = character, part = part, untilTime = now + 0.25}
        return part
    end

    local function visibleToCamera(character, part)
        local camera = workspace.CurrentCamera
        if not camera or not part or not part.Parent then return false end
        local direction = part.Position - camera.CFrame.Position
        if direction.Magnitude < 0.05 then return true end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local exclude = {camera}
        if me.Character then exclude[#exclude + 1] = me.Character end
        params.FilterDescendantsInstances = exclude
        params.IgnoreWater = true
        local result = workspace:Raycast(camera.CFrame.Position, direction, params)
        return result == nil or result.Instance:IsDescendantOf(character)
    end

    function api.AllowsTarget(player, part)
        if settings.OmegaOnlyNPC then return false end
        local character = characterParts(player)
        if not character then return false end
        if settings.TeamCheck and sameTeam(player) then return false end
        part = part or api.AimPart(player)
        if not part or not part:IsDescendantOf(character) then return false end
        if settings.WallCheck and not visibleToCamera(character, part) then return false end
        return true
    end

    function api.AimAllowed(player)
        if not enabled() or isBusy() or not characterParts(player) then return false end
        local chance = clamp(tonumber(settings.HitChance) or 100, 0, 100)
        if chance <= 0 then return false end
        if chance >= 100 then return true end
        local now = os.clock()
        local cached = chanceChoices[player]
        if not cached or cached.untilTime <= now then
            cached = {allowed = random:NextNumber(0, 100) < chance, untilTime = now + 0.25}
            chanceChoices[player] = cached
        end
        return cached.allowed
    end

    function api.Smoothness(v2)
        local value = v2 and settings.AimV2Smoothness or settings.AimSmoothness
        return clamp((tonumber(value) or (v2 and 65 or 45)) / 100, 0.01, 1)
    end

    -- This container only holds client graphics; it does not change player models.
    local overlay = Instance.new("Frame")
    overlay.Name = "PH48_ESPOverlay"
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundTransparency = 1
    overlay.BorderSizePixel = 0
    overlay.Active = false
    overlay.ZIndex = 1
    overlay.Parent = gui

    local r15Edges = {
        {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
        {"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"},
        {"LeftLowerArm", "LeftHand"}, {"UpperTorso", "RightUpperArm"},
        {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
        {"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"},
        {"LeftLowerLeg", "LeftFoot"}, {"LowerTorso", "RightUpperLeg"},
        {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"}
    }
    local r6Edges = {
        {"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
        {"Torso", "Left Leg"}, {"Torso", "Right Leg"}
    }

    local function makeLine(parent, name)
        local line = Instance.new("Frame")
        line.Name = name
        line.BackgroundColor3 = Color3.new(1, 1, 1)
        line.BorderSizePixel = 0
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.Active = false
        line.ZIndex = 2
        line.Visible = false
        line.Parent = parent
        return line
    end

    local function makeLabel(parent, name)
        local label = Instance.new("TextLabel")
        label.Name = name
        label.BackgroundTransparency = 1
        label.BorderSizePixel = 0
        label.Font = Enum.Font.Gotham
        label.TextSize = settings.ESPTextSize
        label.TextColor3 = Color3.new(1, 1, 1)
        label.TextStrokeTransparency = 0.25
        label.TextWrapped = false
        label.Active = false
        label.ZIndex = 2
        label.Visible = false
        label.Parent = parent
        return label
    end

    local function newVisual(player)
        local holder = Instance.new("Frame")
        holder.Name = "ESP_" .. tostring(player.UserId)
        holder.BackgroundTransparency = 1
        holder.Size = UDim2.fromScale(1, 1)
        holder.Active = false
        holder.Visible = false
        holder.Parent = overlay
        local visual = {holder = holder, lines = {}, edges = nil, character = nil}
        visual.box = Instance.new("Frame")
        visual.box.Name = "Box"
        visual.box.BackgroundTransparency = 1
        visual.box.BorderSizePixel = 0
        visual.box.Active = false
        visual.box.Parent = holder
        visual.stroke = Instance.new("UIStroke")
        visual.stroke.Thickness = 1.5
        visual.stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        visual.stroke.Parent = visual.box
        visual.name = makeLabel(holder, "Name")
        visual.health = makeLabel(holder, "HealthText")
        visual.distance = makeLabel(holder, "Distance")
        visual.barBack = Instance.new("Frame")
        visual.barBack.Name = "HealthBackground"
        visual.barBack.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
        visual.barBack.BorderSizePixel = 0
        visual.barBack.ZIndex = 2
        visual.barBack.Active = false
        visual.barBack.Parent = holder
        visual.bar = Instance.new("Frame")
        visual.bar.Name = "Health"
        visual.bar.AnchorPoint = Vector2.new(0, 1)
        visual.bar.Position = UDim2.new(0, 1, 1, -1)
        visual.bar.BorderSizePixel = 0
        visual.bar.ZIndex = 3
        visual.bar.Active = false
        visual.bar.Parent = visual.barBack
        visual.look = makeLine(holder, "LookDirection")
        for i = 1, #r15Edges do visual.lines[i] = makeLine(holder, "Bone" .. i) end
        visuals[player] = visual
        return visual
    end

    local function clearVisual(player)
        local visual = visuals[player]
        if not visual then return end
        if visual.highlight then visual.highlight:Destroy() end
        visual.holder:Destroy()
        visuals[player] = nil
    end

    function api.ClearESP()
        for player in pairs(visuals) do clearVisual(player) end
        espElapsed = 0
    end

    local function hideVisual(visual, includeHighlight)
        if not visual then return end
        visual.holder.Visible = false
        if includeHighlight and visual.highlight then visual.highlight.Enabled = false end
    end

    local function drawLine(line, first, second, color, camera)
        local a, aVisible = camera:WorldToViewportPoint(first)
        local b, bVisible = camera:WorldToViewportPoint(second)
        if a.Z <= 0 or b.Z <= 0 or (not aVisible and not bVisible) then
            line.Visible = false
            return
        end
        local dx, dy = b.X - a.X, b.Y - a.Y
        local length = math.sqrt(dx * dx + dy * dy)
        if length < 0.5 or length > camera.ViewportSize.Magnitude * 2 then
            line.Visible = false
            return
        end
        line.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
        line.Size = UDim2.fromOffset(length, 1.5)
        line.Rotation = math.deg(math.atan2(dy, dx))
        line.BackgroundColor3 = color
        line.Visible = true
    end

    local function bounds(character, camera)
        local cf, size = character:GetBoundingBox()
        local half = size / 2
        local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
        for x = -1, 1, 2 do
            for y = -1, 1, 2 do
                for z = -1, 1, 2 do
                    local point = cf:PointToWorldSpace(Vector3.new(half.X * x, half.Y * y, half.Z * z))
                    local screen = camera:WorldToViewportPoint(point)
                    if screen.Z <= 0.05 then return nil end
                    minX, minY = math.min(minX, screen.X), math.min(minY, screen.Y)
                    maxX, maxY = math.max(maxX, screen.X), math.max(maxY, screen.Y)
                end
            end
        end
        local viewport = camera.ViewportSize
        if maxX < 0 or maxY < 0 or minX > viewport.X or minY > viewport.Y then return nil end
        if maxX - minX > viewport.X * 3 or maxY - minY > viewport.Y * 3 then return nil end
        return minX, minY, maxX - minX, maxY - minY
    end

    local function selectedColor(key)
        local index = clamp(math.floor(tonumber(settings[key]) or 1), 1, #colors)
        return colors[index][2]
    end

    local function updatePlayer(player, camera, viewerPosition)
        local character, humanoid, root = characterParts(player)
        local visual = visuals[player]
        if settings.OmegaOnlyNPC then hideVisual(visual,true);return end
        if not character then hideVisual(visual, true); return end
        local teammate = sameTeam(player)
        if teammate and not settings.ESPShowTeammates then hideVisual(visual, true); return end
        local distance = (root.Position - viewerPosition).Magnitude
        if distance > (tonumber(settings.ESPMaxDistance) or 1500) then hideVisual(visual, true); return end
        local head = character:FindFirstChild("Head")
        if head and not head:IsA("BasePart") then head = nil end
        local visible = visibleToCamera(character, head or root)
        local color = selectedColor(teammate and "ESPTeammateColor" or (visible and "ESPVisibleColor" or "ESPHiddenColor"))
        visual = visual or newVisual(player)
        if visual.character ~= character then
            if visual.highlight then visual.highlight:Destroy(); visual.highlight = nil end
            visual.character = character
            visual.edges = character:FindFirstChild("UpperTorso") and r15Edges or r6Edges
        end
        if settings.ESPHighlight then
            if not visual.highlight then
                local highlight = Instance.new("Highlight")
                highlight.Name = "PH48_ClientHighlight"
                highlight.Adornee = character
                highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                highlight.FillTransparency = 0.75
                highlight.OutlineTransparency = 0
                highlight.Parent = character
                visual.highlight = highlight
            end
            visual.highlight.FillColor = color
            visual.highlight.OutlineColor = color
            visual.highlight.Enabled = true
        elseif visual.highlight then
            visual.highlight:Destroy()
            visual.highlight = nil
        end
        local x, y, width, height = bounds(character, camera)
        if not x or width <= 0 or height <= 0 then hideVisual(visual, false); return end
        visual.holder.Visible = true
        visual.box.Visible = settings.ESPBox or settings.OmegaFilled
        visual.box.BackgroundColor3 = color
        visual.box.BackgroundTransparency = settings.OmegaFilled and 0.76 or 1
        visual.stroke.Enabled = settings.ESPBox
        visual.box.Position = UDim2.fromOffset(x, y)
        visual.box.Size = UDim2.fromOffset(width, height)
        visual.stroke.Color = color
        local textSize = clamp(tonumber(settings.ESPTextSize) or 13, 9, 24)
        local labelHeight = textSize + 6
        local labelWidth = math.max(width + 80, 160)
        visual.name.Text = settings.OmegaStreamer and "Player" or (player.DisplayName .. " (@" .. player.Name .. ")")
        visual.name.Position = UDim2.fromOffset(x + width / 2 - labelWidth / 2, y - labelHeight)
        visual.name.Size = UDim2.fromOffset(labelWidth, labelHeight)
        visual.name.Visible = settings.ESPNames
        local health, maxHealth = humanoid.Health, humanoid.MaxHealth
        local finite = health == health and maxHealth == maxHealth and health < math.huge and maxHealth < math.huge
        local fraction = finite and maxHealth > 0 and clamp(health / maxHealth, 0, 1) or 1
        visual.health.Text = finite and string.format("%.0f / %.0f HP", health, maxHealth) or "HP: --"
        visual.health.Position = UDim2.fromOffset(x + width + 5, y)
        visual.health.Size = UDim2.fromOffset(115, labelHeight)
        visual.health.TextXAlignment = Enum.TextXAlignment.Left
        visual.health.Visible = settings.ESPHealthText
        visual.distance.Text = string.format("%.0f studs", distance)
        visual.distance.Position = UDim2.fromOffset(x + width / 2 - 60, y + height + 2)
        visual.distance.Size = UDim2.fromOffset(120, labelHeight)
        visual.distance.Visible = settings.ESPDistance
        visual.barBack.Position = UDim2.fromOffset(x - 7, y)
        visual.barBack.Size = UDim2.fromOffset(4, height)
        visual.barBack.Visible = settings.ESPHealthBar
        visual.bar.Size = UDim2.new(1, -2, fraction, -2 * fraction)
        visual.bar.BackgroundColor3 = Color3.new(1 - fraction, fraction, 0.15)
        for _, label in ipairs({visual.name, visual.health, visual.distance}) do
            label.TextSize = textSize
            label.TextColor3 = color
        end
        if settings.ESPLookDirection and head then
            drawLine(visual.look, head.Position, head.Position + head.CFrame.LookVector * 5, color, camera)
        else visual.look.Visible = false end
        for i, line in ipairs(visual.lines) do
            local edge = visual.edges[i]
            local a = edge and character:FindFirstChild(edge[1])
            local b = edge and character:FindFirstChild(edge[2])
            if settings.ESPSkeleton and a and b and a:IsA("BasePart") and b:IsA("BasePart") then
                drawLine(line, a.Position, b.Position, color, camera)
            else line.Visible = false end
        end
    end

    function api.UpdateESP(dt)
        if not enabled() or not settings.ESP then
            if next(visuals) then api.ClearESP() end
            return
        end
        espElapsed = espElapsed + (tonumber(dt) or 0.05)
        if espElapsed < (settings.PerformanceMode and 0.1 or 0.05) then return end
        espElapsed = 0
        local camera = workspace.CurrentCamera
        if not camera then
            for _, visual in pairs(visuals) do hideVisual(visual, true) end
            return
        end
        local localRoot = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
        local viewerPosition = localRoot and localRoot.Position or camera.CFrame.Position
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= me then
                local ok, err = pcall(updatePlayer, player, camera, viewerPosition)
                if not ok then
                    hideVisual(visuals[player], true)
                    limitedError(player, "ESP " .. player.Name .. ": " .. tostring(err))
                end
            end
        end
    end

    local function pointerOverHub()
        if ctx.IsPointerOverHub then return ctx.IsPointerOverHub() end
        local playerGui = me:FindFirstChildOfClass("PlayerGui")
        if not playerGui then return false end
        local mouse = UIS:GetMouseLocation()
        local ok, objects = pcall(playerGui.GetGuiObjectsAtPosition, playerGui, mouse.X, mouse.Y)
        if not ok then return true end
        for _, object in ipairs(objects) do
            if object:IsDescendantOf(gui) and (object:IsA("GuiButton") or object:IsA("TextBox") or object:IsA("ScrollingFrame")) then
                return true
            end
        end
        return false
    end

    local function targetOfPart(part)
        local ancestor = part
        while ancestor and ancestor ~= workspace do
            if ancestor:IsA("Model") then
                local player = Players:GetPlayerFromCharacter(ancestor)
                if player then return player end
            end
            ancestor = ancestor.Parent
        end
        return nil
    end

    local function triggerStep(dt)
        local function reset()
            triggerElapsed = 0
            if ctx.ResetTrigger then ctx.ResetTrigger() end
        end
        if not settings.Triggerbot or not enabled() or isBusy() then reset(); return end
        if ctx.CanTrigger and not ctx.CanTrigger() then reset(); return end
        if not windowFocused or (ctx.MenuOpen and ctx.MenuOpen()) then reset(); return end
        if ctx.InputAllowed and not ctx.InputAllowed() then reset(); return end
        if UIS:GetFocusedTextBox() or pointerOverHub() then reset(); return end
        local localCharacter = me.Character
        local humanoid = localCharacter and localCharacter:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then reset(); return end
        local tool = localCharacter:FindFirstChildOfClass("Tool")
        local camera = workspace.CurrentCamera
        if not tool or tool.Enabled == false or not camera then reset(); return end
        local center = camera.ViewportSize / 2
        local ray = camera:ViewportPointToRay(center.X, center.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {localCharacter, camera}
        params.IgnoreWater = true
        local hit = workspace:Raycast(ray.Origin, ray.Direction * 5000, params)
        if not hit then reset(); return end
        local player = targetOfPart(hit.Instance)
        if not player or not api.AllowsTarget(player, hit.Instance) then reset(); return end
        if settings.HitPart == "Head" and hit.Instance.Name ~= "Head" then reset(); return end
        if settings.HitPart == "Body" and hit.Instance.Name == "Head" then reset(); return end
        triggerElapsed = triggerElapsed + math.min(tonumber(dt) or 0, 0.1)
        if ctx.TriggerCandidate and not ctx.TriggerCandidate(player, hit.Instance, dt) then return end
        local interval = clamp((tonumber(settings.TriggerInterval) or 150) / 1000, 0.05, 0.5)
        if triggerElapsed < interval or not api.AimAllowed(player) then return end
        triggerElapsed = 0
        local success, reason = false, "Mouse input API not available"
        if ctx.Click then success, reason = ctx.Click(1) end
        if not success then
            local ok, err = pcall(tool.Activate, tool)
            if ok then
                task.defer(function() if tool and tool.Parent then pcall(tool.Deactivate, tool) end end)
                success = true
            else reason = tostring(reason) .. "; Tool:Activate: " .. tostring(err) end
        end
        if not success then settings.Triggerbot = false; reset(); notify("Triggerbot OFF: " .. tostring(reason)) end
    end

    local function refreshButtons()
        for key, control in pairs(buttons) do
            if control.kind == "toggle" then
                control.button.Text = control.label .. (settings[key] and " : ON" or " : OFF")
            elseif control.kind == "color" then
                local index = clamp(math.floor(tonumber(settings[key]) or 1), 1, #colors)
                control.button.Text = control.label .. ": " .. colors[index][1]
                control.button.TextColor3 = colors[index][2]
            end
        end
        if buttons.HitPart then buttons.HitPart.button.Text = "HIT PART: " .. tostring(settings.HitPart) end
    end

    ctx.AddRefresher(refreshButtons)
    local function addToggle(key, label, gameplay)
        local control = ctx.Button(label, function()
            if gameplay and not enabled() then notify("Sal del modo seguro para activar " .. label); return end
            settings[key] = not settings[key]
            if key == "Triggerbot" then triggerElapsed = 0 end
            refreshButtons()
        end)
        buttons[key] = {button = control, kind = "toggle", label = label}
    end

    local function addColor(key, label)
        local control = ctx.Button(label, function()
            settings[key] = (tonumber(settings[key]) or 1) % #colors + 1
            refreshButtons()
        end)
        buttons[key] = {button = control, kind = "color", label = label}
    end

    ctx.SetPage("Main")
    ctx.SetPage("AIM")
    ctx.Info("AIM / TRIGGER OPTIONS", 30)
    addToggle("TeamCheck", "TEAM CHECK", false)
    addToggle("WallCheck", "WALL CHECK", false)
    local hitControl = ctx.Dropdown("HIT PART: " .. settings.HitPart, function()
        return {{label = "Head", value = "Head"}, {label = "Body", value = "Body"}, {label = "Random", value = "Random"}, {label = "Visible", value = "Visible"}}
    end, function(option)
        settings.HitPart = option.value
        partChoices, chanceChoices = {}, {}
        refreshButtons()
    end)
    buttons.HitPart = {button = hitControl, kind = "choice"}
    ctx.Slider("AimSmoothness", "Aimbot response (higher = faster)", 1, 100, 1, "%")
    ctx.Slider("AimV2Smoothness", "Aimbot V2 response", 1, 100, 1, "%")
    ctx.Slider("HitChance", "Aim / trigger activation chance", 0, 100, 5, "%")
    ctx.Info("Hit Chance decide si se activa la asistencia; no garantiza impactos ni altera el dano. Random conserva la parte elegida durante 0.25 s.", 64)
    ctx.SetPage("LEGIT")
    addToggle("Triggerbot", "TRIGGERBOT", true)
    ctx.Slider("TriggerInterval", "Trigger minimum interval", 50, 500, 25, " ms")
    ctx.Info("Triggerbot usa el centro de la pantalla, requiere Tool equipada y pausa al escribir o pulsar el menu. Head/Body filtra la parte bajo la mira. La cadencia real la decide el arma.", 85)

    ctx.SetPage("Visuals")
    ctx.SetPage("ESP")
    ctx.Info("ESP  /  PERSONAJES", 42)
    addToggle("ESPBox", "ESP BOX", false)
    addToggle("ESPNames", "ESP NAMES", false)
    addToggle("ESPHealthBar", "ESP HEALTH BAR", false)
    addToggle("ESPHealthText", "ESP HEALTH TEXT", false)
    addToggle("ESPDistance", "ESP DISTANCE", false)
    addToggle("ESPLookDirection", "ESP LOOK DIRECTION", false)
    addToggle("ESPSkeleton", "ESP SKELETON", false)
    addToggle("ESPShowTeammates", "ESP SHOW TEAMMATES", false)
    addToggle("ESPHighlight", "ESP HIGHLIGHT", false)
    ctx.Slider("ESPMaxDistance", "ESP max distance", 50, 5000, 50, " studs")
    ctx.Slider("ESPTextSize", "ESP text size", 9, 24, 1, " px")
    addColor("ESPVisibleColor", "ESP VISIBLE COLOR")
    addColor("ESPHiddenColor", "ESP HIDDEN COLOR")
    addColor("ESPTeammateColor", "ESP TEAMMATE COLOR")
    ctx.Info("ESP lee personajes y salud replicados al cliente. Skeleton reconoce R6/R15; modelos personalizados pueden mostrar menos segmentos. Un jugador no cargado no puede dibujarse.", 82)
    refreshButtons()

    function api.Stop()
        settings.Triggerbot = false
        triggerElapsed = 0
        partChoices, chanceChoices = {}, {}
        api.ClearESP()
        refreshButtons()
    end

    function api.Destroy()
        if not alive then return end
        api.Stop()
        alive = false
        for _, connection in ipairs(connections) do
            if connection.Connected then connection:Disconnect() end
        end
        connections = {}
        overlay:Destroy()
    end

    track(Players.PlayerRemoving:Connect(function(player)
        clearVisual(player)
        partChoices[player], chanceChoices[player], errorTimes[player] = nil, nil, nil
    end))
    track(me.CharacterRemoving:Connect(function()
        triggerElapsed = 0
        partChoices, chanceChoices = {}, {}
        api.ClearESP()
    end))
    track(UIS.WindowFocusReleased:Connect(function() windowFocused = false; triggerElapsed = 0 end))
    track(UIS.WindowFocused:Connect(function() windowFocused = true; triggerElapsed = 0 end))
    track(RunService.Heartbeat:Connect(function(dt)
        if not alive or not ctx.Active() then return end
        local isEnabled = enabled()
        if wasEnabled and not isEnabled then api.Stop() end
        wasEnabled = isEnabled
        uiElapsed = uiElapsed + dt
        if uiElapsed >= 0.25 then uiElapsed = 0; refreshButtons() end
        if isEnabled then
            local ok, err = pcall(triggerStep, dt)
            if not ok then
                settings.Triggerbot = false
                limitedError("trigger", "Triggerbot OFF: " .. tostring(err))
            end
        end
    end))
    return api
end

)(v48.context)
-- END extras_extension.lua

-- BEGIN gameplay_extension.lua
v48.gameplay = (
-- V4.8 portable client gameplay extension. Standard Lua syntax; Roblox APIs.
-- Does not create server objects, grant inventory or fabricate combat outcomes.
function(ctx)
    local Players, RunService, UIS = ctx.Players, ctx.RunService, ctx.UIS
    local player, settings = ctx.Player, ctx.Settings
    local clamp = ctx.Clamp
    local CAS = game:GetService("ContextActionService")
    local api = {}
    local alive = true
    local connections, toolConnections, buttons = {}, {}, {}
    local movement = {
        Dash = false, DoubleJump = false, WallJump = false, Slide = false,
        Sprint = false, LowGravity = false, AutoStrafe = false, InfiniteJumps = false,
        ReturnAfterRespawn = false
    }
    local dashSpeed, sprintSpeed, strafeSpeed, gravityPercent = 60, 24, 32, 35
    local lastDash, lastWall, lastSlide, lastJump = -10, -10, -10, -10
    local impulseUntil, lastGrounded, extraJumpUsed = 0, os.clock(), false
    local sprintOwner, sprintOriginal, sprintLast
    local slideOwner, slideOriginal, slideLast, slideUntil
    local gravityAttachment, gravityForce, gravityRoot
    local respawnPosition, generation = nil, 0
    local cameraMode, cameraState = "Normal", nil
    local selectedSpectator = nil
    local zoomDistance, freecamSpeed = 12, 26
    local freePosition, freeYaw, freePitch
    local history, playback, recordClock = {}, nil, 0
    local autoReplay = false
    local slot, primary, secondary, presets = 1, nil, nil, {}
    local activations = 0
    local statState = {kills = {total = 0}, damage = {total = 0}}
    local actionName = "PrivateHub48Camera_" .. tostring(math.floor(os.clock() * 1000000))
    local status, cameraStatus, inventoryStatus, statLabel, weaponLabel, presetButton
    local primaryButton, secondaryButton, spectateButton, replayButton
    local setCameraMode, stopCamera, refresh, stopMovement

    local function enabled()
        return alive and ctx.Active() and ctx.Enabled()
    end

    local function notice(message, isError)
        ctx.Record("V4.8: " .. tostring(message), isError)
        if status and status.Parent then status.Text = tostring(message) end
        if ctx.Notify then ctx.Notify(tostring(message)) end
    end

    local function safe(callback, ...)
        if not alive or not ctx.Active() then return end
        local ok, err = pcall(callback, ...)
        if not ok then
            ctx.Record("V4.8 client: " .. tostring(err), true)
            if api.Stop then pcall(api.Stop) end
        end
    end

    local function connect(signal, callback)
        local connection = signal:Connect(function(...) safe(callback, ...) end)
        connections[#connections + 1] = connection
        ctx.Track(connection)
        return connection
    end

    local function requireEnabled()
        if enabled() then return true end
        notice("Desactiva SAFE MODE y TEST MODE para usar esta funcion.")
        return false
    end

    local function characterParts()
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not character or not character.Parent or not humanoid or humanoid.Health <= 0
            or not root or not root:IsA("BasePart") then return nil end
        return character, humanoid, root
    end

    local function motionAllowed()
        return enabled() and cameraMode == "Normal" and not settings.Fly
            and not (ctx.MotionBusy and ctx.MotionBusy())
            and not UIS:GetFocusedTextBox() and not (ctx.CameraBusy and ctx.CameraBusy())
    end

    local function inputBlocked()
        return UIS:GetFocusedTextBox() ~= nil or (ctx.MenuOpen and ctx.MenuOpen())
    end

    local function direction(humanoid, root)
        local vector = humanoid.MoveDirection
        if vector.Magnitude < 0.05 then
            local camera = workspace.CurrentCamera
            vector = camera and camera.CFrame.LookVector or root.CFrame.LookVector
        end
        vector = Vector3.new(vector.X, 0, vector.Z)
        if vector.Magnitude < 0.01 then vector = Vector3.new(0, 0, -1) end
        return vector.Unit
    end

    local function restoreSprint()
        if sprintOwner then
            pcall(function()
                if sprintOwner.Parent and sprintOwner.WalkSpeed == sprintLast then
                    sprintOwner.WalkSpeed = sprintOriginal
                end
            end)
        end
        sprintOwner, sprintOriginal, sprintLast = nil, nil, nil
    end

    local function restoreSlide()
        if slideOwner then
            pcall(function()
                if slideOwner.Parent and slideOwner.HipHeight == slideLast then
                    slideOwner.HipHeight = slideOriginal
                end
            end)
        end
        slideOwner, slideOriginal, slideLast, slideUntil = nil, nil, nil, nil
    end

    local function removeGravity()
        if gravityForce then pcall(function() gravityForce:Destroy() end) end
        if gravityAttachment then pcall(function() gravityAttachment:Destroy() end) end
        gravityForce, gravityAttachment, gravityRoot = nil, nil, nil
    end

    local function dash()
        if movement.Dash and ctx.BeforeMotionAction then ctx.BeforeMotionAction("Dash") end
        if not movement.Dash or not motionAllowed() then return end
        local _, humanoid, root = characterParts()
        local now = os.clock()
        if not root or humanoid.Sit or now - lastDash < 0.7 then return end
        lastDash, impulseUntil = now, now + 0.35
        local velocity = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = direction(humanoid, root) * dashSpeed
            + Vector3.new(0, velocity.Y, 0)
    end

    local function wallJump()
        if movement.WallJump and ctx.BeforeMotionAction then ctx.BeforeMotionAction("WallJump") end
        if not movement.WallJump or not motionAllowed() then return end
        local character, humanoid, root = characterParts()
        local now = os.clock()
        if not root or humanoid.Sit or humanoid.FloorMaterial ~= Enum.Material.Air
            or now - lastWall < 0.45 then return end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {character}
        params.RespectCanCollide = true
        local forward = direction(humanoid, root)
        local right = Vector3.new(-forward.Z, 0, forward.X)
        local best
        for _, vector in ipairs({forward, right, -right, -forward}) do
            local hit = workspace:Raycast(root.Position, vector * 3.5, params)
            if hit and math.abs(hit.Normal.Y) < 0.4
                and (not best or hit.Distance < best.Distance) then best = hit end
        end
        if not best then return end
        lastWall, impulseUntil = now, now + 0.35
        root.AssemblyLinearVelocity = best.Normal * 34 + Vector3.new(0, 48, 0)
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end

    local function slide()
        if movement.Slide and ctx.BeforeMotionAction then ctx.BeforeMotionAction("Slide") end
        if not movement.Slide or not motionAllowed() then return end
        local _, humanoid, root = characterParts()
        local now = os.clock()
        if not root or humanoid.Sit or humanoid.FloorMaterial == Enum.Material.Air
            or now - lastSlide < 1.2 then return end
        restoreSlide()
        lastSlide, slideUntil, impulseUntil = now, now + 0.65, now + 0.65
        slideOwner, slideOriginal = humanoid, humanoid.HipHeight
        slideLast = math.max(0, slideOriginal - 1)
        humanoid.HipHeight = slideLast
        local velocity = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = direction(humanoid, root) * (ctx.Settings.OmegaSlideBoost and 50 or 37)
            + Vector3.new(0, ctx.Settings.OmegaSlideHop and math.max(velocity.Y,26) or velocity.Y, 0)
    end

    local function extraJump()
        if ctx.BlockLegacyJump and ctx.BlockLegacyJump() then return end
        if not (movement.DoubleJump or movement.InfiniteJumps) or not motionAllowed() or inputBlocked() then return end
        local _, humanoid, root = characterParts()
        local now = os.clock()
        if not root or humanoid.Sit or humanoid.FloorMaterial ~= Enum.Material.Air
            or now - lastGrounded < 0.16 or now - lastJump < 0.22
            or (extraJumpUsed and not movement.InfiniteJumps) then return end
        extraJumpUsed, lastJump, impulseUntil = true, now, now + 0.18
        local velocity = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(velocity.X, 48, velocity.Z)
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end

    local function addToggle(key, label)
        buttons[key] = ctx.Button(label .. " : OFF", function()
            if not movement[key] and not requireEnabled() then return end
            local newValue = not movement[key]
            if ctx.BeforeLegacyMovement then ctx.BeforeLegacyMovement(key, newValue) end
            movement[key] = newValue
            if key == "Sprint" and not movement[key] then restoreSprint() end
            if key == "Slide" and not movement[key] then restoreSlide() end
            if key == "LowGravity" and not movement[key] then removeGravity() end
            if key == "ReturnAfterRespawn" and movement[key] and not respawnPosition then
                movement[key] = false
                notice("Guarda primero una posicion con SAVE RESPAWN POSITION.")
            end
            refresh()
        end)
        buttons[key]:SetAttribute("PH48Label", label)
    end

    local function saveCameraProperty(object, property, value)
        local state = cameraState
        if not state then return end
        local entries = state.properties[object]
        if not entries then entries = {}; state.properties[object] = entries end
        local entry = entries[property]
        if not entry then
            entry = {original = object[property], hasOriginal = true}
            entries[property] = entry
        end
        object[property] = value
        entry.last = object[property]
    end

    local function applyZoom()
        if not cameraState then return end
        if not cameraState.zoom then
            cameraState.zoom = {
                minimum = player.CameraMinZoomDistance,
                maximum = player.CameraMaxZoomDistance
            }
        end
        player.CameraMinZoomDistance = 0.5
        player.CameraMaxZoomDistance = zoomDistance
        player.CameraMinZoomDistance = zoomDistance
        cameraState.zoom.lastMin = player.CameraMinZoomDistance
        cameraState.zoom.lastMax = player.CameraMaxZoomDistance
    end

    stopCamera = function()
        local old = cameraState
        cameraMode, cameraState, playback = "Normal", nil, nil
        pcall(function() CAS:UnbindAction(actionName) end)
        if old then
            if old.zoom then
                pcall(function()
                    if player.CameraMinZoomDistance == old.zoom.lastMin
                        and player.CameraMaxZoomDistance == old.zoom.lastMax then
                        player.CameraMinZoomDistance = 0.5
                        player.CameraMaxZoomDistance = old.zoom.maximum
                        player.CameraMinZoomDistance = old.zoom.minimum
                    end
                end)
            end
            for object, entries in pairs(old.properties) do
                -- Restore CameraType last so a recovered default camera has its subject.
                for property, entry in pairs(entries) do
                    if property ~= "CameraType" then
                        pcall(function()
                            if object[property] == entry.last then
                                local original = entry.original
                                if property == "CameraSubject" and original and not original.Parent then
                                    local _, humanoid = characterParts()
                                    original = humanoid
                                end
                                object[property] = original
                            end
                        end)
                    end
                end
                local entry = entries.CameraType
                if entry then pcall(function()
                    if object.CameraType == entry.last then object.CameraType = entry.original end
                end) end
            end
        end
        if ctx.SetCameraBusy then ctx.SetCameraBusy(false) end
        if cameraStatus and cameraStatus.Parent then cameraStatus.Text = "CAMERA: Normal" end
    end

    local function suppressCharacterKeys()
        CAS:BindActionAtPriority(actionName, function()
            if cameraMode == "Freecam" or cameraMode == "Replay" then
                return Enum.ContextActionResult.Sink
            end
            return Enum.ContextActionResult.Pass
        end, false, 3000, Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S,
            Enum.KeyCode.D, Enum.KeyCode.Space, Enum.KeyCode.Q, Enum.KeyCode.E,
            Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right)
    end

    local function spectatorSubject()
        local target = selectedSpectator
        if not target or target.Parent ~= Players or target == player then return nil end
        local character = target.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        return humanoid and humanoid.Health > 0 and humanoid or nil
    end

    setCameraMode = function(mode, frames)
        if cameraMode == mode then stopCamera(); refresh(); return end
        if not requireEnabled() then return end
        local camera = workspace.CurrentCamera
        if not camera then notice("No hay una camara activa."); return end
        local subject
        if mode == "Spectator" then
            subject = spectatorSubject()
            if not subject then notice("Selecciona un jugador vivo en SPECTATOR TARGET."); return end
        elseif mode == "Third Person" or mode == "Zoom" then
            local _, humanoid = characterParts()
            subject = humanoid
            if not subject then notice("Espera a que aparezca tu personaje."); return end
        elseif mode == "Replay" and (not frames or #frames < 2) then
            notice("Aun no hay al menos dos muestras de camara para reproducir."); return
        end
        stopCamera()
        if ctx.BeforeLegacyCamera then ctx.BeforeLegacyCamera(mode) end
        if ctx.StopScene then ctx.StopScene() end
        if ctx.StopFly then ctx.StopFly() end
        restoreSlide()
        cameraState = {camera = camera, properties = {}}
        cameraMode = mode
        if ctx.SetCameraBusy then ctx.SetCameraBusy(true) end
        if mode == "Freecam" then
            freePosition = camera.CFrame.Position
            local look = camera.CFrame.LookVector
            freeYaw, freePitch = math.atan2(-look.X, -look.Z), math.asin(clamp(look.Y, -1, 1))
            saveCameraProperty(camera, "CameraType", Enum.CameraType.Scriptable)
            saveCameraProperty(camera, "CFrame", camera.CFrame)
            suppressCharacterKeys()
        elseif mode == "Replay" then
            playback = {frames = frames, index = 1, elapsed = 0}
            saveCameraProperty(camera, "CameraType", Enum.CameraType.Scriptable)
            saveCameraProperty(camera, "CFrame", frames[1].cf)
            saveCameraProperty(camera, "FieldOfView", frames[1].fov)
            suppressCharacterKeys()
        else
            saveCameraProperty(player, "CameraMode", Enum.CameraMode.Classic)
            saveCameraProperty(camera, "CameraType", Enum.CameraType.Custom)
            saveCameraProperty(camera, "CameraSubject", subject)
            applyZoom()
        end
        refresh()
    end

    local function replay()
        if not requireEnabled() then return end
        if cameraMode == "Replay" then stopCamera(); refresh(); return end
        local frames = {}
        for _, sample in ipairs(history) do
            frames[#frames + 1] = {t = sample.t, cf = sample.cf, fov = sample.fov}
        end
        setCameraMode("Replay", frames)
    end

    local function cameraStep(dt)
        local camera = workspace.CurrentCamera
        if not camera then if cameraMode ~= "Normal" then stopCamera() end; return end
        if not enabled() then
            if cameraMode ~= "Normal" then stopCamera() end
            return
        end
        if cameraMode == "Normal" then
            recordClock = recordClock + dt
            if recordClock >= 0.05 then
                recordClock = recordClock % 0.05
                local now = os.clock()
                history[#history + 1] = {t = now, cf = camera.CFrame, fov = camera.FieldOfView}
                while #history > 180 or (#history > 1 and now - history[1].t > 6) do
                    table.remove(history, 1)
                end
            end
            return
        end
        if not cameraState or cameraState.camera ~= camera then stopCamera(); refresh(); return end
        if cameraMode == "Spectator" then
            local subject = spectatorSubject()
            if not subject then stopCamera(); refresh(); notice("El objetivo de espectador ya no esta disponible."); return end
            if camera.CameraSubject ~= subject then saveCameraProperty(camera, "CameraSubject", subject) end
        elseif cameraMode == "Freecam" then
            if camera.CameraType ~= Enum.CameraType.Scriptable then stopCamera(); refresh(); return end
            local delta = math.min(dt, 0.1)
            local x, y, z, yaw, pitch = 0, 0, 0, 0, 0
            if not inputBlocked() then
                if UIS:IsKeyDown(Enum.KeyCode.W) then z = z - 1 end
                if UIS:IsKeyDown(Enum.KeyCode.S) then z = z + 1 end
                if UIS:IsKeyDown(Enum.KeyCode.A) then x = x - 1 end
                if UIS:IsKeyDown(Enum.KeyCode.D) then x = x + 1 end
                if UIS:IsKeyDown(Enum.KeyCode.Q) then y = y - 1 end
                if UIS:IsKeyDown(Enum.KeyCode.E) then y = y + 1 end
                if UIS:IsKeyDown(Enum.KeyCode.Left) then yaw = yaw + 1 end
                if UIS:IsKeyDown(Enum.KeyCode.Right) then yaw = yaw - 1 end
                if UIS:IsKeyDown(Enum.KeyCode.Up) then pitch = pitch + 1 end
                if UIS:IsKeyDown(Enum.KeyCode.Down) then pitch = pitch - 1 end
            end
            freeYaw = freeYaw + yaw * delta * 1.5
            freePitch = clamp(freePitch + pitch * delta * 1.2, -1.5, 1.5)
            local rotation = CFrame.Angles(0, freeYaw, 0) * CFrame.Angles(freePitch, 0, 0)
            local vector = rotation:VectorToWorldSpace(Vector3.new(x, 0, z)) + Vector3.new(0, y, 0)
            if vector.Magnitude > 0 then freePosition = freePosition + vector.Unit * freecamSpeed * delta end
            saveCameraProperty(camera, "CFrame", CFrame.new(freePosition) * rotation)
            local _, humanoid = characterParts()
            if humanoid then humanoid:Move(Vector3.zero, false) end
        elseif cameraMode == "Replay" then
            if camera.CameraType ~= Enum.CameraType.Scriptable then stopCamera(); refresh(); return end
            local replayState = playback
            if not replayState then stopCamera(); refresh(); return end
            replayState.elapsed = replayState.elapsed + dt
            local frames = replayState.frames
            local position = frames[1].t + replayState.elapsed
            if position >= frames[#frames].t then stopCamera(); refresh(); return end
            while replayState.index < #frames - 1 and frames[replayState.index + 1].t < position do
                replayState.index = replayState.index + 1
            end
            local a, b = frames[replayState.index], frames[replayState.index + 1]
            local alpha = clamp((position - a.t) / math.max(0.001, b.t - a.t), 0, 1)
            saveCameraProperty(camera, "CFrame", a.cf:Lerp(b.cf, alpha))
            saveCameraProperty(camera, "FieldOfView", a.fov + (b.fov - a.fov) * alpha)
            local _, humanoid = characterParts()
            if humanoid then humanoid:Move(Vector3.zero, false) end
        end
    end

    local function ownedTools()
        local list, parents = {}, {}
        local backpack = player:FindFirstChildOfClass("Backpack")
        if backpack then parents[#parents + 1] = backpack end
        if player.Character then parents[#parents + 1] = player.Character end
        for _, parent in ipairs(parents) do
            if parent then
                for _, object in ipairs(parent:GetChildren()) do
                    if object:IsA("Tool") then list[#list + 1] = object end
                end
            end
        end
        table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
        return list
    end

    local function toolByName(name)
        if not name then return nil end
        for _, tool in ipairs(ownedTools()) do if tool.Name == name then return tool end end
        return nil
    end

    local function equippedTool()
        local character = player.Character
        return character and character:FindFirstChildOfClass("Tool") or nil
    end

    local function equip(name)
        if not requireEnabled() then return end
        local _, humanoid = characterParts()
        local tool = toolByName(name)
        if not humanoid or not tool then notice("Esa herramienta no esta en tu inventario actual."); return end
        humanoid:EquipTool(tool)
        notice("Equipado solicitado: " .. tool.Name .. ". El juego puede aplicar sus propias restricciones.")
    end

    local function inventoryOptions()
        local choices, seen = {}, {}
        for _, tool in ipairs(ownedTools()) do
            if not seen[tool.Name] then
                seen[tool.Name] = true
                choices[#choices + 1] = {label = tool.Name, name = tool.Name}
            end
        end
        if #choices == 0 then choices[1] = {label = "Sin Tools visibles en Backpack/Character"} end
        return choices
    end

    local function scanTools()
        local present = {}
        for _, tool in ipairs(ownedTools()) do
            present[tool] = true
            if not toolConnections[tool] then
                toolConnections[tool] = tool.Activated:Connect(function()
                    if alive and enabled() then activations = activations + 1 end
                end)
            end
        end
        for tool, connection in pairs(toolConnections) do
            if not present[tool] then connection:Disconnect(); toolConnections[tool] = nil end
        end
    end

    local function numeric(value)
        return type(value) == "number" and value == value and math.abs(value) < math.huge
    end

    local statNames = {
        kills = {"Kills", "Eliminations", "Eliminaciones"},
        damage = {"DamageDealt", "TotalDamageDealt", "DamageDone", "DanoInfligido"}
    }

    local function explicitStat(kind)
        for _, containerName in ipairs({"leaderstats", "Stats", "stats"}) do
            local container = player:FindFirstChild(containerName)
            if container then
                for _, name in ipairs(statNames[kind]) do
                    local object = container:FindFirstChild(name)
                    if object and (object:IsA("IntValue") or object:IsA("NumberValue")) and numeric(object.Value) then
                        return object.Value, object, name, containerName .. "." .. name
                    end
                end
            end
        end
        for _, name in ipairs(statNames[kind]) do
            local value = player:GetAttribute(name)
            if numeric(value) then return value, player, name, "Player attribute: " .. name end
        end
        return nil
    end

    local function updateStats()
        local lines = {}
        for _, kind in ipairs({"kills", "damage"}) do
            local value, object, name, path = explicitStat(kind)
            local state = statState[kind]
            if value ~= nil then
                if state.object == object and state.name == name and state.last ~= nil then
                    local change = math.max(0, value - state.last)
                    state.total = state.total + change
                    if kind == "kills" and change > 0 and autoReplay and cameraMode == "Normal" and enabled() then
                        replay()
                    end
                end
                state.object, state.name, state.last, state.path = object, name, value, path
                lines[#lines + 1] = (kind == "kills" and "KILLS" or "DAMAGE DEALT") .. ": "
                    .. tostring(value) .. " | session +" .. tostring(state.total) .. "\n" .. path
            else
                state.object, state.name, state.last, state.path = nil, nil, nil, nil
                lines[#lines + 1] = (kind == "kills" and "KILLS" or "DAMAGE DEALT")
                    .. ": N/D (el juego no publica una estadistica compatible)"
            end
        end
        statLabel.Text = table.concat(lines, "\n")
    end

    local function weaponDetails()
        local tool = equippedTool()
        local lines = {"Activaciones de Tool observadas: " .. tostring(activations)
            .. " (no equivalen a disparos/impactos confirmados)"}
        if not tool then
            lines[#lines + 1] = "Arma equipada: ninguna Tool visible"
        else
            lines[#lines + 1] = "Tool: " .. tool.Name .. " | Enabled: " .. tostring(tool.Enabled)
            local shown = 0
            for _, name in ipairs({"Ammo", "Magazine", "MagazineSize", "Clip", "Damage", "FireRate", "ReloadTime"}) do
                local value = tool:GetAttribute(name)
                if value ~= nil and (type(value) == "string" or type(value) == "number" or type(value) == "boolean") then
                    lines[#lines + 1] = name .. " = " .. tostring(value):sub(1, 60)
                    shown = shown + 1
                end
            end
            if shown == 0 then lines[#lines + 1] = "Sin atributos de arma compatibles publicados." end
        end
        weaponLabel.Text = table.concat(lines, "\n")
    end

    refresh = function()
        for key, button in pairs(buttons) do
            if button.Parent then button.Text = button:GetAttribute("PH48Label") .. (movement[key] and " : ON" or " : OFF") end
        end
        if cameraStatus then cameraStatus.Text = "CAMERA: " .. cameraMode .. " | Zoom: " .. tostring(zoomDistance) .. " studs" end
        if presetButton then presetButton.Text = "LOADOUT SLOT: " .. tostring(slot) .. (presets[slot] and " (saved)" or " (empty)") end
        if primaryButton then primaryButton.Text = "PRIMARY OWNED TOOL: " .. (primary or "NONE") end
        if secondaryButton then secondaryButton.Text = "SECONDARY OWNED TOOL: " .. (secondary or "NONE") end
        if spectateButton then spectateButton.Text = "SPECTATOR TARGET: " .. (selectedSpectator and selectedSpectator.Name or "NONE") end
        if replayButton then replayButton.Text = "AUTO CAMERA REPLAY ON KILL STAT: " .. (autoReplay and "ON" or "OFF") end
        if inventoryStatus then
            inventoryStatus.Text = "Se seleccionan y equipan Tools que ya posees. Los presets duran esta sesion; no conceden armas ni skins."
        end
    end

    ctx.SetPage("Main")
    ctx.SetPage("MOVEMENT")
    ctx.Info("V4.8 CLIENT GAMEPLAY", 28)
    status = ctx.Info("Funciones locales. El servidor puede corregir movimiento y equipamiento. Q: Dash; E: Wall Jump; C: Slide; salto adicional: Space.", 78)
    for _, entry in ipairs({
        {"Dash", "Dash [Q]"}, {"DoubleJump", "Double Jump"}, {"InfiniteJumps", "Infinite Double Jumps"},
        {"WallJump", "Wall Jump [E]"}, {"Slide", "Slide [C]"}, {"Sprint", "Sprint"},
        {"LowGravity", "Low Gravity (local force)"}, {"AutoStrafe", "Auto Strafe (airborne)"}
    }) do addToggle(entry[1], entry[2]) end
    ctx.Button("DASH NOW", dash)
    ctx.Button("WALL JUMP NOW", wallJump)
    ctx.Button("SLIDE NOW", slide)
    ctx.Button("SPRINT SPEED: 24", function(button)
        sprintSpeed = sprintSpeed >= 40 and 16 or sprintSpeed + 4
        button.Text = "SPRINT SPEED: " .. tostring(sprintSpeed)
    end)
    ctx.Button("AUTO STRAFE SPEED: 32", function(button)
        strafeSpeed = strafeSpeed >= 64 and 16 or strafeSpeed + 8
        button.Text = "AUTO STRAFE SPEED: " .. tostring(strafeSpeed)
    end)
    ctx.Button("LOW GRAVITY: 35%", function(button)
        gravityPercent = gravityPercent >= 85 and 15 or gravityPercent + 10
        button.Text = "LOW GRAVITY: " .. tostring(gravityPercent) .. "%"
    end)
    ctx.SetPage("PLAYER")
    ctx.Info("CUSTOM RESPAWN POSITION", 28)
    ctx.Info("Vuelve a una posicion guardada despues de que el juego te reaparezca. No cambia la espera ni fuerza un respawn del servidor.", 70)
    ctx.Button("SAVE RESPAWN POSITION", function()
        if not requireEnabled() then return end
        local _, _, root = characterParts()
        if not root then notice("Tu personaje aun no esta disponible."); return end
        respawnPosition = root.CFrame
        notice("Posicion guardada para esta sesion.")
    end)
    addToggle("ReturnAfterRespawn", "Return to saved position after respawn")
    ctx.Button("CLEAR RESPAWN POSITION", function()
        movement.ReturnAfterRespawn, respawnPosition = false, nil
        generation = generation + 1
        refresh()
    end)

    ctx.SetPage("Main")
    ctx.Info("OWNED WEAPONS / LOADOUTS", 28)
    inventoryStatus = ctx.Info("", 80)
    primaryButton = ctx.Dropdown("PRIMARY OWNED TOOL: NONE", inventoryOptions, function(choice)
        primary = choice.name; refresh()
    end)
    secondaryButton = ctx.Dropdown("SECONDARY OWNED TOOL: NONE", inventoryOptions, function(choice)
        secondary = choice.name; refresh()
    end)
    ctx.Button("WEAPON RANDOMIZER (OWNED TOOLS)", function()
        if not requireEnabled() then return end
        local choices = inventoryOptions()
        if not choices[1] or not choices[1].name then notice("No se encontraron Tools propias para seleccionar."); return end
        local index = math.random(1, #choices)
        primary = choices[index].name
        table.remove(choices, index)
        secondary = #choices > 0 and choices[math.random(1, #choices)].name or nil
        refresh()
        equip(primary)
    end)
    ctx.Button("EQUIP PRIMARY", function() equip(primary) end)
    ctx.Button("EQUIP SECONDARY", function() equip(secondary) end)
    presetButton = ctx.Button("LOADOUT SLOT: 1 (empty)", function()
        slot = slot % 3 + 1; refresh()
    end)
    ctx.Button("SAVE LOADOUT PRESET", function()
        if not primary or not toolByName(primary) then notice("Selecciona una Tool primaria que poseas."); return end
        presets[slot] = {primary = primary, secondary = secondary}
        refresh()
        notice("Preset " .. tostring(slot) .. " guardado en esta sesion.")
    end)
    ctx.Button("LOAD LOADOUT PRESET", function()
        if not requireEnabled() then return end
        local preset = presets[slot]
        if not preset then notice("Esta ranura esta vacia."); return end
        primary, secondary = preset.primary, preset.secondary
        refresh()
        equip(primary)
        if secondary and not toolByName(secondary) then notice("La Tool secundaria guardada ya no esta en tu inventario.") end
    end)
    ctx.Button("CLEAR LOADOUT PRESET", function() presets[slot] = nil; refresh() end)

    ctx.Info("KILL / DAMAGE COUNTERS", 28)
    statLabel = ctx.Info("Comprobando estadisticas replicadas...", 112)
    ctx.Button("RESET SESSION COUNTER BASELINE", function()
        updateStats()
        statState.kills.total, statState.damage.total = 0, 0
        updateStats()
    end)
    ctx.Info("WEAPON TESTING / INSPECTION", 28)
    weaponLabel = ctx.Info("Sin Tool equipada.", 178)
    ctx.Button("REFRESH WEAPON DETAILS", weaponDetails)
    ctx.Button("RESET OBSERVED TOOL ACTIVATIONS", function() activations = 0; weaponDetails() end)
    ctx.Info("SERVER FEATURES", 28)
    ctx.Info("Las siguientes mecanicas de la arena V4.8 eran ejecutadas por su servidor. No hay adaptador de servidor para el juego actual.", 76)
    for _, label in ipairs({"BOT SPAWNER", "ONE SHOT MODE", "INFINITE AMMO"}) do
        local name = label
        ctx.Button(name .. " : UNAVAILABLE", function()
            notice(name .. ": requiere soporte del servidor; no se ha activado.")
        end)
    end
    ctx.Button("STOP V4.8 GAMEPLAY / RESTORE", function() api.Stop() end)

    ctx.SetPage("Visuals")
    ctx.SetPage("LEGIT")
    ctx.Info("V4.8 CAMERA", 28)
    cameraStatus = ctx.Info("CAMERA: Normal", 46)
    ctx.Info("Los modos de camara son excluyentes y pausan los automatismos de combate. Oculta el menu para FREECAM: WASD, Q/E y flechas.", 76)
    ctx.Button("FREECAM", function() setCameraMode("Freecam") end)
    ctx.Button("THIRD PERSON", function() setCameraMode("Third Person") end)
    ctx.Button("CUSTOM CAMERA ZOOM", function() setCameraMode("Zoom") end)
    ctx.Button("CAMERA ZOOM DISTANCE: 12", function(button)
        zoomDistance = zoomDistance >= 30 and 6 or zoomDistance + 2
        button.Text = "CAMERA ZOOM DISTANCE: " .. tostring(zoomDistance)
        if cameraMode == "Third Person" or cameraMode == "Zoom" or cameraMode == "Spectator" then applyZoom() end
        refresh()
    end)
    ctx.Button("FREECAM SPEED: 26", function(button)
        freecamSpeed = freecamSpeed >= 66 and 10 or freecamSpeed + 8
        button.Text = "FREECAM SPEED: " .. tostring(freecamSpeed)
    end)
    spectateButton = ctx.Dropdown("SPECTATOR TARGET: NONE", function()
        local choices = {{label = "NONE"}}
        for _, target in ipairs(Players:GetPlayers()) do
            if target ~= player then choices[#choices + 1] = {label = target.DisplayName .. " (@" .. target.Name .. ")", player = target} end
        end
        return choices
    end, function(choice)
        selectedSpectator = choice.player
        if cameraMode == "Spectator" then
            stopCamera()
            if selectedSpectator then setCameraMode("Spectator") end
        end
        refresh()
    end)
    ctx.Button("SPECTATOR", function() setCameraMode("Spectator") end)
    ctx.Button("CLEAR SPECTATOR TARGET", function()
        selectedSpectator = nil
        if cameraMode == "Spectator" then stopCamera() end
        refresh()
    end)
    ctx.Info("CAMERA REPLAY: ultimos 6 segundos de tu camara. El mundo sigue en vivo; no es una grabacion de bajas ni reconstruye a otros jugadores.", 78)
    ctx.Button("PLAY / STOP CAMERA REPLAY", replay)
    replayButton = ctx.Button("AUTO CAMERA REPLAY ON KILL STAT: OFF", function()
        if not autoReplay and not requireEnabled() then return end
        if not autoReplay and not explicitStat("kills") then notice("El juego no publica un contador de bajas compatible."); return end
        autoReplay = not autoReplay; refresh()
    end)
    ctx.Button("RESTORE V4.8 CAMERA", function() stopCamera(); refresh() end)

    stopMovement = function()
        restoreSprint()
        restoreSlide()
        removeGravity()
        extraJumpUsed = false
    end

    function api.Stop()
        for key in pairs(movement) do movement[key] = false end
        autoReplay = false
        generation = generation + 1
        stopCamera()
        stopMovement()
        history = {}
        refresh()
    end

    function api.SetMovementEnabled(key, value)
        if movement[key] == nil then return false end
        value = value == true
        if value and not enabled() then return false end
        movement[key] = value
        if key == "Sprint" and not value then restoreSprint() end
        if key == "Slide" and not value then restoreSlide() end
        if key == "LowGravity" and not value then removeGravity() end
        if key == "DoubleJump" or key == "InfiniteJumps" then extraJumpUsed = false end
        refresh()
        return true
    end

    function api.GetMovementEnabled(key) return movement[key] == true end

    function api.StopCamera()
        stopCamera()
        refresh()
    end

    function api.IsFreecam() return cameraMode=="Freecam" end
    function api.CameraBusy()
        return cameraMode ~= "Normal"
    end

    function api.Destroy()
        if not alive then return end
        api.Stop()
        alive = false
        for _, connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        for tool, connection in pairs(toolConnections) do
            pcall(function() connection:Disconnect() end)
            toolConnections[tool] = nil
        end
        history, presets = {}, {}
    end

    local scanClock = 0
    connect(RunService.Heartbeat, function(dt)
        if not enabled() then
            if cameraMode ~= "Normal" then stopCamera() end
            stopMovement()
            return
        end
        local now = os.clock()
        local _, humanoid, root = characterParts()
        if humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then
            lastGrounded, extraJumpUsed = now, false
        end
        if slideOwner and (not movement.Slide or now >= slideUntil or humanoid ~= slideOwner or not motionAllowed()) then restoreSlide() end
        if movement.Sprint and humanoid and cameraMode == "Normal" and not settings.Fly then
            if sprintOwner ~= humanoid then
                restoreSprint()
                sprintOwner, sprintOriginal = humanoid, humanoid.WalkSpeed
            end
            if sprintLast ~= sprintSpeed then
                humanoid.WalkSpeed = sprintSpeed
                sprintLast = humanoid.WalkSpeed
            end
        elseif sprintOwner then restoreSprint() end
        if movement.LowGravity and root and not humanoid.Sit and cameraMode == "Normal" and not settings.Fly then
            if gravityRoot ~= root or not gravityForce or not gravityForce.Parent then
                removeGravity()
                gravityRoot = root
                gravityAttachment = Instance.new("Attachment")
                gravityAttachment.Name = "PrivateHub48GravityAttachment"
                gravityAttachment.Parent = root
                gravityForce = Instance.new("VectorForce")
                gravityForce.Name = "PrivateHub48LocalGravity"
                gravityForce.Attachment0 = gravityAttachment
                gravityForce.RelativeTo = Enum.ActuatorRelativeTo.World
                gravityForce.ApplyAtCenterOfMass = true
                gravityForce.Parent = root
            end
            local mass = root.AssemblyMass
            if numeric(mass) and mass > 0 then
                gravityForce.Force = Vector3.new(0, mass * workspace.Gravity * (1 - gravityPercent / 100), 0)
            else removeGravity() end
        elseif gravityForce then removeGravity() end
        if movement.AutoStrafe and root and not humanoid.Sit and motionAllowed() and not inputBlocked()
            and humanoid.FloorMaterial == Enum.Material.Air and now > impulseUntil
            and humanoid.MoveDirection.Magnitude > 0.05 then
            local forward = direction(humanoid, root)
            local right = Vector3.new(-forward.Z, 0, forward.X)
            local side = math.sin(now * 8) >= 0 and 1 or -1
            local heading = (forward + right * side * 0.65).Unit
            local velocity = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = heading * strafeSpeed + Vector3.new(0, velocity.Y, 0)
        end
        scanClock = scanClock + dt
        if scanClock >= 0.5 then
            scanClock = scanClock % 0.5
            scanTools()
            updateStats()
            weaponDetails()
        end
    end)
    connect(RunService.RenderStepped, cameraStep)
    connect(UIS.JumpRequest, extraJump)
    connect(UIS.InputBegan, function(input, processed)
        if processed or not motionAllowed() or inputBlocked() then return end
        local name = input.KeyCode.Name
        if name == settings.MenuKey or name == settings.CloseKey or name == settings.ManualKey then return end
        if input.KeyCode == Enum.KeyCode.Q then dash()
        elseif input.KeyCode == Enum.KeyCode.E then wallJump()
        elseif input.KeyCode == Enum.KeyCode.C then slide() end
    end)
    connect(UIS.WindowFocusReleased, function()
        restoreSlide()
        if cameraMode == "Freecam" or cameraMode == "Replay" then stopCamera(); refresh() end
    end)
    connect(Players.PlayerRemoving, function(target)
        if target == selectedSpectator then
            selectedSpectator = nil
            if cameraMode == "Spectator" then stopCamera() end
            refresh()
        end
    end)
    connect(player.CharacterRemoving, function()
        generation = generation + 1
        stopCamera()
        stopMovement()
        refresh()
    end)
    connect(player.CharacterAdded, function(character)
        generation = generation + 1
        local captured = generation
        stopCamera()
        stopMovement()
        history = {}
        refresh()
        task.spawn(function()
            local root = character:WaitForChild("HumanoidRootPart", 8)
            local humanoid = character:WaitForChild("Humanoid", 8)
            if root and humanoid and humanoid:IsA("Humanoid") and humanoid.Health > 0
                and root:IsA("BasePart") and captured == generation and alive and enabled()
                and player.Character == character and movement.ReturnAfterRespawn and respawnPosition then
                safe(function()
                    if ctx.BeforePositionChange then ctx.BeforePositionChange("respawn return") end
                    root.CFrame = respawnPosition
                    root.AssemblyLinearVelocity = Vector3.zero
                    notice("Posicion de respawn aplicada localmente; el servidor puede corregirla.")
                end)
            end
        end)
    end)
    connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
        if cameraMode ~= "Normal" then stopCamera(); refresh() end
        history = {}
    end)
    scanTools()
    updateStats()
    weaponDetails()
    refresh()
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    return api
end

)(v48.context)
-- END gameplay_extension.lua

-- BEGIN effects_extension.lua
v48.effects = (
-- Best-effort removals of named client visual objects, with reversible ownership.
-- Does not replace game modules, patch remotes or claim changes to server weapons.
function(ctx)
    local api = {}
    local alive = true
    local player, settings = ctx.Player, ctx.Settings
    local Lighting = game:GetService("Lighting")
    local playerGui = player:WaitForChild("PlayerGui", 10)
    local entries, connections = {}, {}
    local master, autoActivate = false, false
    local interval, clock, activeTool = 0.15, 0, nil
    local windowFocused = true
    local function normalize(name) return string.lower(name):gsub("[^%w]", "") end
    local rules = {
        {key = "scope", label = "NO SCOPE OVERLAY", names = {scopeoverlay=true, sniperscope=true, scopemask=true, scopegui=true}},
        {key = "reticle", label = "NO SCOPE RETICLE", names = {scopereticle=true, sniperreticle=true, scopecrosshair=true}},
        {key = "tracer", label = "NO GUN TRACERS", names = {bullettracer=true, guntracer=true, bullettrail=true, tracerbeam=true}, fx=true},
        {key = "muzzle", label = "NO MUZZLE FLASH", names = {muzzleflash=true, muzzlelight=true, muzzleflare=true}, fx=true},
        {key = "hit", label = "NO HITMARKER", names = {hitmarker=true, hitmarkers=true, hitmarkergui=true}},
        {key = "flash", label = "NO FLASHBANG OVERLAY", names = {flashbang=true, flashbangoverlay=true, flashbangeffect=true, flashbanggui=true, flashbangblur=true}, post=true},
        {key = "burn", label = "NO BURN OVERLAY", names = {burnoverlay=true, burningoverlay=true, fireoverlay=true, burneffect=true}, post=true},
        {key = "ads", label = "NO ADS VIGNETTE", names = {adsvignette=true, aimvignette=true, scopevignette=true}}
    }
    local selected, controls = {}, {}
    for _, rule in ipairs(rules) do selected[rule.key] = true end

    local function connected(signal, callback)
        local connection = signal:Connect(function(...)
            if not alive or not ctx.Active() then return end
            local ok, err = pcall(callback, ...)
            if not ok then ctx.Record("Client effects: " .. tostring(err), true) end
        end)
        connections[#connections + 1] = connection
        ctx.Track(connection)
        return connection
    end

    local function ignore(object)
        return object == ctx.Gui or object:IsDescendantOf(ctx.Gui)
    end

    local function propertyFor(object, rule)
        if object:IsA("GuiObject") then return "Visible" end
        if object:IsA("ScreenGui") or object:IsA("BillboardGui") or object:IsA("SurfaceGui") then return "Enabled" end
        if rule.fx and (object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam") or object:IsA("Light")) then return "Enabled" end
        if rule.post and (object:IsA("BlurEffect") or object:IsA("ColorCorrectionEffect") or object:IsA("BloomEffect")) then return "Enabled" end
        return nil
    end

    local function affectedRule(object)
        if ignore(object) then return nil end
        local name = normalize(object.Name)
        for _, rule in ipairs(rules) do
            if selected[rule.key] and rule.names[name] then
                local property = propertyFor(object, rule)
                if property then return rule, property end
            end
        end
        -- Named effect containers can hold unnamed emitters; only inspect one parent.
        local parent = object.Parent
        if parent and (object:IsA("ParticleEmitter") or object:IsA("Light") or object:IsA("Beam") or object:IsA("Trail")) then
            local parentName = normalize(parent.Name)
            for _, rule in ipairs(rules) do
                if rule.fx and selected[rule.key] and rule.names[parentName] then return rule, "Enabled" end
            end
        end
        return nil
    end

    local function removeEntry(object, restore)
        local entry = entries[object]
        if not entry then return end
        entries[object] = nil
        if entry.connection then entry.connection:Disconnect() end
        if restore and object.Parent then
            pcall(function() if object[entry.property] == false then object[entry.property] = entry.original end end)
        end
    end

    local function restoreAll()
        local objects = {}
        for object in pairs(entries) do objects[#objects + 1] = object end
        for _, object in ipairs(objects) do removeEntry(object, true) end
    end

    local function consider(object)
        if not master or not ctx.Enabled() or not object.Parent or ignore(object) then return end
        local rule, property = affectedRule(object)
        if not rule or entries[object] then return end
        local entry = {property = property, original = object[property], rule = rule.key, writing = false}
        entries[object] = entry
        local function apply()
            if entry.writing or not alive or not master or not ctx.Enabled() or not object.Parent then return end
            if object[property] ~= false then
                -- Remember a later game write so restoring follows the live UI state.
                entry.original = object[property]
                entry.writing = true
                object[property] = false
                entry.writing = false
            end
        end
        entry.connection = object:GetPropertyChangedSignal(property):Connect(function()
            local ok, err = pcall(apply)
            if not ok then removeEntry(object, true); ctx.Record("Visual removal: " .. tostring(err), true) end
        end)
        apply()
    end

    local function scan()
        local roots = {playerGui, workspace.CurrentCamera, Lighting}
        for _, name in ipairs({"Effects", "FX", "Debris", "Projectiles"}) do
            local object = workspace:FindFirstChild(name)
            if object then roots[#roots + 1] = object end
        end
        for _, root in pairs(roots) do
            if root then
                consider(root)
                for _, object in ipairs(root:GetDescendants()) do consider(object) end
            end
        end
    end

    local function refresh()
        local counts = {}
        for object, entry in pairs(entries) do
            if object.Parent then counts[entry.rule] = (counts[entry.rule] or 0) + 1 end
        end
        if controls.master then controls.master.Text = "OVERLAY / EFFECT REMOVALS: " .. (master and "ON" or "OFF") end
        for _, rule in ipairs(rules) do
            local button = controls[rule.key]
            if button then
                button.Text = rule.label .. ": " .. (selected[rule.key] and "SELECTED" or "OFF") .. " | " .. tostring(counts[rule.key] or 0)
            end
        end
        if controls.auto then controls.auto.Text = "REPEAT TOOL ACTIVATION: " .. (autoActivate and "ON" or "OFF") end
    end

    local function stopActivation()
        autoActivate = false
        clock = 0
        if activeTool then pcall(function() activeTool:Deactivate() end) end
        activeTool = nil
    end

    ctx.SetPage("Visuals")
    ctx.SetPage("LEGIT")
    ctx.Info("LOCAL OVERLAY / EFFECT REMOVALS", 30)
    ctx.Info("Oculta objetos visuales con nombres reconocidos. El numero muestra objetos encontrados; 0 significa que ese efecto no se ha localizado. No elimina efectos que el juego dibuje de otra forma.", 95)
    controls.master = ctx.Button("OVERLAY / EFFECT REMOVALS: OFF", function()
        if not master and not ctx.Enabled() then ctx.Notify("Sal de SAFE MODE primero."); return end
        master = not master
        if master then scan() else restoreAll() end
        refresh()
    end)
    for _, rule in ipairs(rules) do
        local key = rule.key
        controls[key] = ctx.Button(rule.label, function()
            selected[key] = not selected[key]
            restoreAll()
            if master then scan() end
            refresh()
        end)
    end
    ctx.Button("RESCAN LOCAL EFFECTS", function()
        if master and ctx.Enabled() then scan() else ctx.Notify("Activa OVERLAY / EFFECT REMOVALS para buscar efectos.") end
        refresh()
    end)

    ctx.SetPage("Main")
    ctx.SetPage("RAGE")
    ctx.Info("WEAPON INPUT", 26)
    ctx.Info("Repetir Tool:Activate puede servir para Tools estandar. No reduce la cadencia autorizada ni cambia spread, dano o municion.", 65)
    controls.auto = ctx.Button("REPEAT TOOL ACTIVATION: OFF", function()
        if autoActivate then stopActivation()
        elseif ctx.Enabled() then autoActivate = true
        else ctx.Notify("Sal de SAFE MODE primero.") end
        refresh()
    end)
    controls.interval = ctx.Button("TOOL ACTIVATION INTERVAL: 150 ms", function()
        interval = interval >= 0.5 and 0.1 or interval + 0.05
        controls.interval.Text = "TOOL ACTIVATION INTERVAL: " .. tostring(math.floor(interval * 1000 + 0.5)) .. " ms"
    end)
    ctx.Info("FUNCIONES QUE NECESITAN INTEGRACION DEL JUEGO", 38)
    ctx.Info("No Spread y Rapid Fire real requieren integración del juego. En LEGIT encontrarás un filtro de cámara y un estabilizador del modelo de primera persona.", 105)
    ctx.Info("SPOOF permite cambiar etiquetas locales de nombre, nivel, racha, dispositivo e insignias. Los demás jugadores ven los datos originales.", 95)
    ctx.Info("Skins / Wraps / Charms: representaciones visuales locales en Cosméticos. Emotes: visor privado del avatar. Se usan modelos y animaciones disponibles; no se concede inventario ni se incluye un catalogo completo de RIVALS.", 95)

    function api.Stop()
        master = false
        restoreAll()
        stopActivation()
        refresh()
    end

    function api.Destroy()
        if not alive then return end
        api.Stop()
        alive = false
        for _, connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        connections = {}
    end

    if playerGui then connected(playerGui.DescendantAdded, consider) end
    connected(Lighting.DescendantAdded, consider)
    connected(Lighting.DescendantRemoving, function(object) removeEntry(object, true) end)
    connected(workspace.DescendantAdded, consider)
    connected(workspace.DescendantRemoving, function(object) removeEntry(object, true) end)
    if playerGui then connected(playerGui.DescendantRemoving, function(object) removeEntry(object, true) end) end
    connected(workspace:GetPropertyChangedSignal("CurrentCamera"), function() if master then scan() end end)
    connected(ctx.UIS.WindowFocusReleased, function() windowFocused = false; stopActivation(); refresh() end)
    connected(ctx.UIS.WindowFocused, function() windowFocused = true end)
    connected(player.CharacterRemoving, stopActivation)
    local refreshClock = 0
    connected(ctx.RunService.Heartbeat, function(dt)
        if not ctx.Enabled() then
            if master or autoActivate or next(entries) then api.Stop() end
            return
        end
        refreshClock = refreshClock + dt
        if refreshClock >= 1 then
            refreshClock = 0
            local gone = {}
            for object in pairs(entries) do if not object.Parent then gone[#gone + 1] = object end end
            for _, object in ipairs(gone) do removeEntry(object, false) end
            refresh()
        end
        if not autoActivate then return end
        if settings.Triggerbot or settings.Ragebot or not windowFocused or (ctx.InputAllowed and not ctx.InputAllowed()) or (ctx.CameraBusy and ctx.CameraBusy())
            or ctx.UIS:GetFocusedTextBox() or (ctx.MenuOpen and ctx.MenuOpen()) then
            if activeTool then pcall(function() activeTool:Deactivate() end); activeTool = nil end
            clock = 0
            return
        end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local tool = character and character:FindFirstChildOfClass("Tool")
        if activeTool and activeTool ~= tool then
            pcall(function() activeTool:Deactivate() end)
            activeTool, clock = nil, 0
        end
        if not humanoid or humanoid.Health <= 0 or not tool or not tool.Enabled then
            if activeTool then pcall(function() activeTool:Deactivate() end) end
            activeTool, clock = nil, 0
            return
        end
        clock = clock + dt
        if clock < interval then return end
        clock = 0
        if activeTool then pcall(function() activeTool:Deactivate() end) end
        activeTool = tool
        local ok, err = pcall(function() tool:Activate() end)
        if not ok then stopActivation(); ctx.Record("Tool autoactivation: " .. tostring(err), true); refresh() end
    end)
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    refresh()
    return api
end

)(v48.context)
-- END effects_extension.lua


-- V4.9 integrates into the existing lifecycle; each factory owns only its additions.
do
    local ctx = copyTable(v48.context)
    ctx.Enabled = function() return active and not v45.safe and not testMode and not v48.v49.stopping and not v48.v49.destroyed end
    ctx.GetSelectedTarget = function() return selectedTarget end
    ctx.GetExtras = function() return v48.extras end
    ctx.ValidTarget = validTarget
    ctx.WindowFocused = function() return v48.windowFocused end
    ctx.SyntheticMouseActive = v48.syntheticMouseActive
    ctx.RegisterCleanup = function(callback)
        assert(type(callback) == "function", "cleanup must be a function")
        v48.v49.cleanups[#v48.v49.cleanups + 1] = callback
    end
    ctx.SetLegacyMovement = function(key, value)
        return v48.gameplay and v48.gameplay.SetMovementEnabled(key, value) or false
    end
    ctx.GetLegacyMovement = function(key)
        return v48.gameplay and v48.gameplay.GetMovementEnabled(key) or false
    end
    ctx.ClaimCamera = function(owner)
        if not ctx.Enabled() then return false end
        v48.v51.stopReplay()
        if v48.v5.camera then v48.v5.camera.StopCamera() end
        if v48.v5.motion then v48.v5.motion.BeginCamera() end
        if v48.v49.cameraOwner and v48.v49.cameraOwner ~= owner then return false end
        if v48.gameplay then v48.gameplay.StopCamera() end
        if v47.stopScene then v47.stopScene() end
        if v48.v49.motion then v48.v49.motion.BeginCamera() end
        ctx.StopFly()
        v48.releaseInput()
        v48.v49.cameraOwner = owner
        return true
    end
    ctx.ReleaseCamera = function(owner)
        if v48.v49.cameraOwner == owner then v48.v49.cameraOwner = nil end
    end
    ctx.TextInput = function(label, initial, onCommit, maxLength)
        info(label, 25)
        local box = Instance.new("TextBox")
        layoutOrder = layoutOrder + 1
        box.LayoutOrder = layoutOrder
        box.Size = UDim2.new(1, -7, 0, 36)
        box.ClearTextOnFocus = false
        box.MultiLine = false
        box.Text = tostring(initial or "")
        box.PlaceholderText = label
        box.TextSize = 13
        box.Font = Enum.Font.Gotham
        box.TextColor3 = Color3.new(1, 1, 1)
        box.ZIndex = 4
        box.Parent = container
        themePart(box, "BackgroundColor3", "button")
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 7)
        table.insert(connections, box.FocusLost:Connect(function()
            if not active then return end
            local value = tostring(box.Text):gsub("[%c]", " "):sub(1, clamp(math.floor(tonumber(maxLength) or 40), 1, 2048))
            box.Text = value
            if onCommit then
                local ok, err = pcall(onCommit, value, box)
                if not ok then record("V4.9 text input: " .. tostring(err), true) end
            end
        end))
        v44.registerControl(label, box, container)
        return box
    end
    v48.v5.textInput = ctx.TextInput

-- BEGIN V49 aim_extension.lua
v48.v49.aim = (
-- V4.9 target selection and assistance options. Standard Lua syntax.
-- Client-only observations; no damage, bullet, inventory, or server modifications.
function(ctx)
    local api = {}
    local Players, UIS, RunService = ctx.Players, ctx.UIS, ctx.RunService
    local me, settings, clamp = ctx.Player, ctx.Settings, ctx.Clamp
    local alive, focused = true, true
    local connections, ignored, controls = {}, {}, {}
    local retained, trigger, refresh = nil, nil, nil
    local elapsedUI = 0
    local defaults = {
        V49AimMode = "Toggle", V49AimBinding = "MouseButton2",
        V49TargetPriority = "Crosshair", V49TargetMaxDistance = 0,
        V49StickyAim = false, V49StickyGrace = 200, V49StickyFOV = 125,
        V49Prediction = false, V49PredictionMs = 100,
        V49PredictionMaxLead = 12, V49PredictVertical = false,
        V49TriggerConfirm = false, V49TriggerConfirmMs = 120
    }
    for key, value in pairs(defaults) do if settings[key] == nil then settings[key] = value end end
    local bindings = {
        {label = "Right mouse", name = "MouseButton2", mouse = true},
        {label = "Left mouse", name = "MouseButton1", mouse = true},
        {label = "Right Alt", name = "RightAlt"},
        {label = "Right Control", name = "RightControl"},
        {label = "F6", name = "F6"}
    }

    local function enabled()
        return alive and ctx.Active() and ctx.Enabled()
    end

    local function number(value, fallback, low, high)
        if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then value = fallback end
        return clamp(value, low, high)
    end

    local function uid(player)
        return player and type(player.UserId) == "number" and player.UserId or nil
    end

    local function notice(message)
        ctx.Record("V4.9 aim: " .. message)
        if ctx.Notify then ctx.Notify(message) end
    end

    function api.IsIgnored(player)
        local id = uid(player)
        return id ~= nil and ignored[id] ~= nil
    end

    function api.ResetTrigger()
        trigger = nil
    end

    function api.Stop()
        retained = nil
        api.ResetTrigger()
        if refresh then refresh() end
    end

    function api.Destroy()
        if not alive then return end
        api.Stop()
        alive = false
        for _, connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        connections, ignored = {}, {}
    end

    -- Register before constructing controls: initialization failures can still release events.
    if ctx.RegisterCleanup then ctx.RegisterCleanup(api.Destroy) end

    local function connect(signal, callback)
        local connection = signal:Connect(function(...)
            if not alive or not ctx.Active() then return end
            local ok, err = pcall(callback, ...)
            if not ok then api.Stop(); ctx.Record("V4.9 aim: " .. tostring(err), true) end
        end)
        connections[#connections + 1] = connection
        ctx.Track(connection)
        return connection
    end

    local function bindingInfo(name)
        for _, item in ipairs(bindings) do if item.name == name then return item end end
        return bindings[1]
    end

    local function bindingConflict(item)
        if item.mouse then return false end
        return item.name == settings.MenuKey or item.name == settings.ManualKey or item.name == settings.CloseKey
    end

    function api.CanAim()
        if not enabled() or not focused or (ctx.WindowFocused and not ctx.WindowFocused())
            or (ctx.MenuOpen and ctx.MenuOpen()) or UIS:GetFocusedTextBox() or (ctx.CameraBusy and ctx.CameraBusy()) then
            retained = nil
            return false
        end
        if settings.V49AimMode ~= "Hold" then return true end
        local item = bindingInfo(settings.V49AimBinding)
        if bindingConflict(item) then return false end
        if item.mouse then
            -- Root can identify its own dispatched presses, not arbitrary OS input origins.
            if ctx.SyntheticMouseActive and ctx.SyntheticMouseActive(item.name) then return false end
            return UIS:IsMouseButtonPressed(Enum.UserInputType[item.name])
        end
        return UIS:IsKeyDown(Enum.KeyCode[item.name])
    end

    local function sameTeam(player)
        return not me.Neutral and not player.Neutral and me.Team ~= nil and me.Team == player.Team
    end

    local function live(player)
        if not player or player == me or player.Parent ~= Players or api.IsIgnored(player) then return nil end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not character or not character.Parent or not humanoid or humanoid.Health <= 0 then return nil end
        local extras = ctx.GetExtras and ctx.GetExtras()
        local part
        if extras then part = extras.AimPart(player)
        else part = character:FindFirstChild("Head") end
        if not part or not part:IsA("BasePart") or not part:IsDescendantOf(character) then return nil end
        if settings.TeamCheck and sameTeam(player) then return nil end
        return character, humanoid, part, extras
    end

    local function candidate(player, screenMultiplier, useFOV)
        local character, humanoid, part, extras = live(player)
        if not character then return nil, "invalid" end
        local camera = workspace.CurrentCamera
        if not camera then return nil, "camera" end
        local localRoot = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
        local from = localRoot and localRoot:IsA("BasePart") and localRoot.Position or camera.CFrame.Position
        local distance = (part.Position - from).Magnitude
        local maximum = number(settings.V49TargetMaxDistance, 0, 0, 10000)
        if maximum > 0 and distance > maximum then return nil, "range" end
        local point, onScreen = camera:WorldToViewportPoint(part.Position)
        local screenDistance = (Vector2.new(point.X, point.Y) - camera.ViewportSize / 2).Magnitude
        if useFOV then
            local radius = number(settings.FOV, 500, 1, 2000) * (screenMultiplier or 1)
            if not onScreen or point.Z <= 0 or screenDistance > radius then return nil, "fov" end
        end
        local record = {player = player, character = character, part = part,
            distance = distance, screenDistance = screenDistance, health = humanoid.Health}
        if extras and not extras.AllowsTarget(player, part) then return record, "blocked" end
        return record
    end

    local function score(record)
        if settings.V49TargetPriority == "Distance" then return record.distance end
        if settings.V49TargetPriority == "Health" then return record.health end
        return record.screenDistance
    end

    function api.GetTarget()
        if not enabled() then retained = nil; return nil end
        if settings.TargetLock then
            retained = nil
            local selected = ctx.GetSelectedTarget and ctx.GetSelectedTarget()
            local record, reason = candidate(selected, 1, false)
            return record and not reason and selected or nil
        end
        if not settings.V49StickyAim then retained = nil end
        if retained then
            local multiplier = number(settings.V49StickyFOV, 125, 100, 200) / 100
            local record, reason = candidate(retained.player, multiplier, true)
            if record and record.character == retained.character then
                if not reason then retained.lostAt = nil; return retained.player end
                if reason == "blocked" then
                    local now = os.clock()
                    retained.lostAt = retained.lostAt or now
                    local grace = number(settings.V49StickyGrace, 200, 0, 1500) / 1000
                    -- Keep ownership during short occlusion, but never return a blocked target.
                    if now - retained.lostAt < grace then return nil end
                end
            end
            retained = nil
        end
        local best, bestScore
        for _, player in ipairs(Players:GetPlayers()) do
            local record, reason = candidate(player, 1, true)
            if record and not reason then
                local value = score(record)
                local better = not best or value < bestScore
                if best and math.abs(value - bestScore) < 0.000001 then
                    better = record.screenDistance < best.screenDistance
                        or (record.screenDistance == best.screenDistance and (uid(player) or 0) < (uid(best.player) or 0))
                end
                if better then best, bestScore = record, value end
            end
        end
        if not best then return nil end
        if settings.V49StickyAim then retained = {player = best.player, character = best.character} end
        return best.player
    end

    local function finiteVector(value)
        return typeof(value) == "Vector3"
            and value.X == value.X and value.Y == value.Y and value.Z == value.Z
            and math.abs(value.X) < math.huge and math.abs(value.Y) < math.huge and math.abs(value.Z) < math.huge
    end

    function api.AimPosition(player, part)
        if not part or not part:IsA("BasePart") then return nil end
        local position = part.Position
        if not enabled() or not settings.V49Prediction or not finiteVector(position) then return position end
        local character = player and player.Character
        if not character or not part:IsDescendantOf(character) then return position end
        local root = character:FindFirstChild("HumanoidRootPart")
        local source = root and root:IsA("BasePart") and root or part
        local velocity = source.AssemblyLinearVelocity
        if not finiteVector(velocity) then return position end
        if not settings.V49PredictVertical then velocity = Vector3.new(velocity.X, 0, velocity.Z) end
        local duration = number(settings.V49PredictionMs, 100, 0, 250) / 1000
        if settings.OmegaBallistic and workspace.CurrentCamera then
            duration = math.min(1,(part.Position-workspace.CurrentCamera.CFrame.Position).Magnitude / math.max(1,settings.OmegaTravel))
        end
        local lead = velocity * (duration * (settings.OmegaLeadScale or 100)/100)
        local maximum = number(settings.V49PredictionMaxLead, 12, 0, 40)
        if lead.Magnitude > maximum then lead = maximum > 0 and lead.Unit * maximum or Vector3.zero end
        local predicted = position + lead
        if settings.WallCheck and lead.Magnitude > 0 then
            local camera = workspace.CurrentCamera
            if not camera then return position end
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local excluded = {character, camera}
            if me.Character then excluded[#excluded + 1] = me.Character end
            params.FilterDescendantsInstances = excluded
            params.IgnoreWater = true
            if workspace:Raycast(camera.CFrame.Position, predicted - camera.CFrame.Position, params) then return position end
        end
        return predicted
    end

    function api.TriggerCandidate(player, part, dt)
        if not enabled() or not focused or (ctx.WindowFocused and not ctx.WindowFocused())
            or (ctx.InputAllowed and not ctx.InputAllowed()) then api.ResetTrigger(); return false end
        local character = live(player)
        if not character or not part or not part:IsA("BasePart") or not part:IsDescendantOf(character) then
            api.ResetTrigger(); return false
        end
        if not settings.V49TriggerConfirm then api.ResetTrigger(); return true end
        local delay = number(settings.V49TriggerConfirmMs, 120, 0, 1000) / 1000
        local now = os.clock()
        local delta = number(dt, 0, 0, 0.1)
        if not trigger or trigger.player ~= player or trigger.character ~= character
            or trigger.delay ~= delay or now - trigger.lastAt > 0.25 then
            trigger = {player = player, character = character, delay = delay, duration = 0, lastAt = now}
        else
            trigger.duration = trigger.duration + delta
            trigger.lastAt = now
        end
        return trigger.duration + 0.000001 >= delay
    end

    local function addToggle(key, label)
        controls[key] = ctx.Button(label, function()
            settings[key] = not settings[key]
            retained = nil
            api.ResetTrigger()
            refresh()
        end)
    end

    local ignoreLabel, trackedLabel
    refresh = function()
        if not alive then return end
        if controls.mode then controls.mode.Text = "AIM ACTIVATION: " .. (settings.V49AimMode == "Hold" and "HOLD" or "TOGGLE") end
        if controls.binding then
            local item = bindingInfo(settings.V49AimBinding)
            controls.binding.Text = "AIM HOLD KEY: " .. item.label .. (bindingConflict(item) and " (CONFLICT)" or "")
        end
        if controls.priority then controls.priority.Text = "AUTO TARGET PRIORITY: " .. tostring(settings.V49TargetPriority) end
        for key, label in pairs({V49StickyAim = "STABLE AUTO TARGET", V49Prediction = "MOTION PREDICTION",
            V49PredictVertical = "INCLUDE VERTICAL PREDICTION", V49TriggerConfirm = "TRIGGER CONFIRMATION"}) do
            if controls[key] then controls[key].Text = label .. (settings[key] and " : ON" or " : OFF") end
        end
        if ignoreLabel then
            local names = {}
            for id, item in pairs(ignored) do names[#names + 1] = item.name .. " (" .. tostring(id) .. ")" end
            table.sort(names)
            local total = #names
            while #names > 6 do table.remove(names) end
            ignoreLabel.Text = total == 0 and "IGNORED: none" or ("IGNORED: " .. total .. "\n" .. table.concat(names, ", ") .. (total > 6 and " ..." or ""))
        end
        if trackedLabel then trackedLabel.Text = "AUTO RETAINED: " .. (retained and retained.player.Name or "NONE") end
    end

    ctx.SetPage("Main")
    ctx.SetPage("AIM")
    ctx.Info("V4.9 AIM / TARGET CONTROL", 28)
    controls.mode = ctx.Button("AIM ACTIVATION", function()
        settings.V49AimMode = settings.V49AimMode == "Hold" and "Toggle" or "Hold"
        retained = nil; refresh()
    end)
    controls.binding = ctx.Dropdown("AIM HOLD KEY", function()
        local options = {}
        for _, item in ipairs(bindings) do options[#options + 1] = {label = item.label, name = item.name} end
        return options
    end, function(option)
        local item = bindingInfo(option.name)
        if bindingConflict(item) then notice("Esa tecla ya controla Menu, Ragebot manual o Close."); return end
        settings.V49AimBinding = item.name; retained = nil; refresh()
    end)
    ctx.Info("Hold limita Aimbot y Aimbot V2 a la tecla elegida. No cambia la tecla de Ragebot ni activa los aimbots por si mismo.", 64)
    controls.priority = ctx.Dropdown("AUTO TARGET PRIORITY", function()
        return {{label = "Closest to crosshair", value = "Crosshair"}, {label = "Closest to character", value = "Distance"}, {label = "Lowest published health", value = "Health"}}
    end, function(option) settings.V49TargetPriority = option.value; retained = nil; refresh() end)
    ctx.Slider("V49TargetMaxDistance", "Aim max distance (0 = unlimited)", 0, 10000, 50, " studs")
    addToggle("V49StickyAim", "STABLE AUTO TARGET")
    ctx.Slider("V49StickyGrace", "Visibility loss grace", 0, 1500, 50, " ms")
    ctx.Slider("V49StickyFOV", "Retention FOV relative to normal FOV", 100, 200, 5, "%")
    trackedLabel = ctx.Info("AUTO RETAINED: NONE", 30)
    ctx.Info("Retains AUTO candidates until they die, leave range/FOV, become ignored or remain blocked beyond grace. Wall Check pauses aim immediately during obstruction. Manual TargetLock keeps its original selector.", 96)
    ctx.Dropdown("ADD IGNORED PLAYER", function()
        local choices = {}
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= me and not api.IsIgnored(player) then choices[#choices + 1] = {label = player.DisplayName .. " (@" .. player.Name .. ")", player = player} end
        end
        table.sort(choices, function(a, b) return a.label < b.label end)
        if #choices == 0 then choices[1] = {label = "No available players"} end
        return choices
    end, function(option)
        local player = option.player
        if not player or player == me or player.Parent ~= Players or not uid(player) then return end
        ignored[uid(player)] = {name = player.Name}
        if retained and retained.player == player then retained = nil end
        api.ResetTrigger(); refresh()
    end)
    ctx.Dropdown("REMOVE IGNORED PLAYER", function()
        local choices = {}
        for id, item in pairs(ignored) do choices[#choices + 1] = {label = item.name .. " (" .. tostring(id) .. ")", id = id} end
        table.sort(choices, function(a, b) return a.label < b.label end)
        if #choices == 0 then choices[1] = {label = "Ignore list is empty"} end
        return choices
    end, function(option) if option.id then ignored[option.id] = nil; refresh() end end)
    ctx.Button("CLEAR IGNORED PLAYERS", function() ignored = {}; retained = nil; api.ResetTrigger(); refresh() end)
    ignoreLabel = ctx.Info("IGNORED: none", 82)
    ctx.Info("Ignore list affects aim/trigger only, is kept by UserId for this session, and does not change either player selector or Ragebot's target.", 66)
    addToggle("V49Prediction", "MOTION PREDICTION")
    ctx.Slider("V49PredictionMs", "Prediction lead", 0, 250, 10, " ms")
    ctx.Slider("V49PredictionMaxLead", "Maximum predicted displacement", 0, 40, 1, " studs")
    addToggle("V49PredictVertical", "INCLUDE VERTICAL PREDICTION")
    ctx.Info("Estimated camera aim point from observed velocity. It is not exact ballistic compensation and does not guarantee hits; disable it if it worsens aim.", 70)
    ctx.SetPage("LEGIT")
    addToggle("V49TriggerConfirm", "TRIGGER CONFIRMATION")
    ctx.Slider("V49TriggerConfirmMs", "Required continuous target time", 0, 1000, 20, " ms")
    ctx.Info("The confirmation timer restarts when the target changes or leaves the crosshair, while typing, with the menu open, or when input is suspended. The existing trigger interval still controls repeated requests.", 88)

    connect(Players.PlayerRemoving, function(player)
        if retained and retained.player == player then retained = nil end
        if trigger and trigger.player == player then api.ResetTrigger() end
        refresh()
    end)
    connect(me.CharacterRemoving, api.Stop)
    connect(UIS.WindowFocusReleased, function() focused = false; api.Stop() end)
    connect(UIS.WindowFocused, function() focused = true end)
    connect(RunService.Heartbeat, function(dt)
        if not enabled() then retained = nil; api.ResetTrigger() end
        elapsedUI = elapsedUI + dt
        if elapsedUI >= 0.25 then elapsedUI = 0; refresh() end
    end)
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    refresh()
    return api
end

)(ctx)
-- END V49 aim_extension.lua

-- BEGIN V49 motion_extension.lua
v48.v49.motion = (
-- V4.9 client movement additions. No server remotes or second flight actuator.
function(ctx)
    local api = {}
    local UIS, RunService, player = ctx.UIS, ctx.RunService, ctx.Player
    local settings, clamp = ctx.Settings, ctx.Clamp
    local alive = true
    local connections, controls = {}, {}
    local flags = {BunnyHop=false, Crouch=false, AutoSprint=false, ClickTP=false, PeekReturn=false, FlySmooth=false}
    local defaults = {
        V49CrouchSpeed=8, V49CrouchDrop=1, V49AutoSprintSpeed=26,
        V49SprintForwardOnly=false, V49FlyVerticalSpeed=60,
        V49FlyAcceleration=300, V49FlyDeceleration=500
    }
    for key,value in pairs(defaults) do if settings[key]==nil then settings[key]=value end end
    local held = {jump=false, crouch=false, peek=false}
    local speedEntry, hipEntry, offsetEntry
    local bunnyGroundLatch, bunnyLastJump = false, -10
    local generation, peek = 0, nil
    local waypoints, waypointSlot, waypointName = {}, 1, "Punto 1"
    local previousPosition, teleportAt = nil, -10
    local flyRoot, flyValue = nil, Vector3.zero
    local status, slotControl, pointNameInput, slotLabel
    local refresh, restorePosture, cancelTransient
    local localFocused = true

    local function finite(value)
        return type(value)=="number" and value==value and math.abs(value)<math.huge
    end

    local function finiteVector(value)
        return typeof(value)=="Vector3" and finite(value.X) and finite(value.Y) and finite(value.Z)
    end

    local function finiteFrame(value)
        if typeof(value)~="CFrame" then return false end
        local values={value:GetComponents()}
        for _,number in ipairs(values) do if not finite(number) then return false end end
        local position=value.Position
        return math.abs(position.X)<10000000 and math.abs(position.Y)<10000000 and math.abs(position.Z)<10000000
    end

    local function enabled()
        return alive and ctx.Active() and ctx.Enabled()
    end

    local function focused()
        return localFocused and (not ctx.WindowFocused or ctx.WindowFocused())
    end

    local function inputAvailable()
        return enabled() and focused() and not UIS:GetFocusedTextBox()
            and not (ctx.MenuOpen and ctx.MenuOpen()) and not (ctx.CameraBusy and ctx.CameraBusy())
            and not (ctx.MotionBusy and ctx.MotionBusy())
    end

    local function characterParts()
        local character=player.Character
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not character or not character.Parent or not humanoid or humanoid.Health<=0
            or not root or not root:IsA("BasePart") or root.Anchored or humanoid.Sit then return nil end
        return character,humanoid,root
    end

    local function motionAvailable()
        return inputAvailable() and not settings.Fly
    end

    local function notice(message, isError)
        if status and status.Parent then status.Text=tostring(message) end
        ctx.Record("V4.9 movimiento: "..tostring(message),isError)
        if ctx.Notify then ctx.Notify(tostring(message)) end
    end

    local function allowedButton()
        if not enabled() then notice("Desactiva SAFE MODE y TEST MODE primero."); return false end
        if ctx.CameraBusy and ctx.CameraBusy() then notice("Restaura la camara antes de mover el personaje."); return false end
        return true
    end

    local function reserved(key)
        local name=key and key.Name
        return name and (name==settings.MenuKey or name==settings.ManualKey or name==settings.CloseKey)
    end

    local function restoreEntry(entry)
        if not entry then return end
        pcall(function()
            if entry.object.Parent and entry.object[entry.property]==entry.last then
                entry.object[entry.property]=entry.original
            end
        end)
    end

    local function writeOwned(entry, object, property, value)
        if entry and (entry.object~=object or entry.property~=property) then restoreEntry(entry);entry=nil end
        if not entry then entry={object=object,property=property,original=object[property]}
        elseif object[property]~=entry.last then entry.original=object[property] end
        if object[property]~=value then object[property]=value end
        entry.last=object[property]
        return entry
    end

    restorePosture=function()
        restoreEntry(speedEntry);restoreEntry(hipEntry);restoreEntry(offsetEntry)
        speedEntry,hipEntry,offsetEntry=nil,nil,nil
    end

    function api.ResetFly()
        flyRoot,flyValue=nil,Vector3.zero
    end

    cancelTransient=function()
        peek=nil
        held.jump,held.crouch,held.peek=false,false,false
        bunnyGroundLatch=false
        restorePosture()
        api.ResetFly()
    end

    -- This closure is registered before UI creation for partial-initialization rollback.
    local function teardown()
        if not alive then return end
        cancelTransient()
        alive=false
        for _,connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        connections={}
    end
    if ctx.RegisterCleanup then ctx.RegisterCleanup(teardown) end

    local function connect(signal, callback)
        local connection=signal:Connect(function(...)
            if not alive or not ctx.Active() then return end
            local ok,err=pcall(callback,...)
            if not ok then
                cancelTransient()
                for key in pairs(flags) do flags[key]=false end
                if refresh then refresh() end
                notice("Funciones nuevas de movimiento pausadas: "..tostring(err),true)
            end
        end)
        connections[#connections+1]=connection
        ctx.Track(connection)
        return connection
    end

    local function disableLegacy(key)
        if ctx.SetLegacyMovement then ctx.SetLegacyMovement(key,false) end
    end

    local function toggleFlag(key)
        if not flags[key] and not allowedButton() then return end
        if ctx.BeforeV49Movement then ctx.BeforeV49Movement(key, not flags[key]) end
        flags[key]=not flags[key]
        if flags[key] then
            if key=="BunnyHop" then disableLegacy("DoubleJump");disableLegacy("InfiniteJumps")
            elseif key=="Crouch" then disableLegacy("Sprint");disableLegacy("Slide")
            elseif key=="AutoSprint" then disableLegacy("Sprint") end
        end
        if key=="Crouch" or key=="AutoSprint" then restorePosture() end
        if key=="BunnyHop" then held.jump=false;bunnyGroundLatch=false end
        if key=="PeekReturn" then peek=nil;held.peek=false end
        if key=="FlySmooth" then api.ResetFly() end
        refresh()
    end

    function api.SetEnabled(key, value)
        if flags[key] == nil then return false end
        value = value == true
        if flags[key] == value then return true end
        if value and not enabled() then return false end
        toggleFlag(key)
        return flags[key] == value
    end
    function api.GetEnabled(key) return flags[key] == true end

    function api.OnLegacyMovement(key, value)
        if not value then return end
        if key=="DoubleJump" or key=="InfiniteJumps" then
            flags.BunnyHop=false;held.jump=false;bunnyGroundLatch=false
        elseif key=="Sprint" or key=="Slide" then
            flags.Crouch,flags.AutoSprint=false,false
            held.crouch=false
            restorePosture()
        elseif key=="Fly" then cancelTransient() end
        if refresh then refresh() end
    end

    function api.BlockLegacyJump()
        return flags.BunnyHop and alive
    end

    function api.BlockLegacyMovement(key)
        return flags.Crouch and held.crouch and (key=="Slide" or key=="Sprint")
    end

    function api.CancelTransient()
        cancelTransient()
    end

    function api.BeginCamera()
        cancelTransient()
    end

    local function bodyBox(character, root)
        local ok,frame,size=pcall(function() return character:GetBoundingBox() end)
        if not ok or not finiteFrame(frame) or not finiteVector(size) or size.X<=0 or size.Y<=0 or size.Z<=0 then
            return nil,"No se puede comprobar el espacio del personaje."
        end
        -- Accessories can enlarge the box. A conservative query is preferable to clipping.
        return {relative=root.CFrame:ToObjectSpace(frame),size=size,
            feetOffset=root.Position.Y-(frame.Position.Y-size.Y/2)}
    end

    local function clearance(character, root, goal)
        local box,reason=bodyBox(character,root)
        if not box then return false,reason end
        local size=Vector3.new(math.max(0.5,box.size.X-0.15),math.max(0.5,box.size.Y-0.15),math.max(0.5,box.size.Z-0.15))
        local params=OverlapParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={character}
        params.RespectCanCollide=true
        params.MaxParts=100
        local ok,parts=pcall(function() return workspace:GetPartBoundsInBox(goal*box.relative,size,params) end)
        if not ok or type(parts)~="table" then return false,"La consulta de espacio no esta disponible." end
        for _,part in ipairs(parts) do
            if part:IsA("BasePart") and part.CanCollide and not part:IsDescendantOf(character) then
                return false,"Destino ocupado por una superficie con colision."
            end
        end
        return true
    end

    local function teleport(goal, description, expectedCharacter, rememberPrevious)
        if not allowedButton() then return false end
        local character,_,root=characterParts()
        if not root or (expectedCharacter and character~=expectedCharacter) then notice("El personaje cambio o no esta disponible.");return false end
        if not finiteFrame(goal) then notice("La posicion no es valida.");return false end
        if os.clock()-teleportAt<0.4 then notice("Espera un instante antes de otro traslado.");return false end
        local clear,reason=clearance(character,root,goal)
        if not clear then notice(reason);return false end
        local old=root.CFrame
        if ctx.BeforeV49PositionChange then ctx.BeforeV49PositionChange("waypoint/peek") end
        if ctx.StopFly then ctx.StopFly() end
        restorePosture()
        peek=nil;held.peek=false
        local ok,err=pcall(function()
            root.CFrame=goal
            root.AssemblyLinearVelocity=Vector3.zero
            root.AssemblyAngularVelocity=Vector3.zero
        end)
        if not ok then notice("No se pudo aplicar la posicion: "..tostring(err),true);return false end
        teleportAt=os.clock()
        if rememberPrevious~=false then previousPosition={cf=old,placeId=game.PlaceId} end
        notice(description..": posicion solicitada al cliente; el servidor puede corregirla.")
        if refresh then refresh() end
        return true
    end

    function api.OmegaGo(cf,title)
        return teleport(cf,title)
    end
    function api.OmegaWaypoints()
        local result = {}
        for i,point in pairs(waypoints) do
            if point.placeId == game.PlaceId then result[i]={name=point.name,cf=point.cf} end
        end
        return result
    end
    local function cleanName(value)
        local name=tostring(value or ""):gsub("[%c]"," "):match("^%s*(.-)%s*$") or ""
        name=name:sub(1,28)
        return name~="" and name or ("Punto "..tostring(waypointSlot))
    end

    local function saveWaypoint()
        if not allowedButton() then return end
        local _,_,root=characterParts()
        if not root or not finiteFrame(root.CFrame) then notice("Espera a que tu personaje este disponible.");return end
        if pointNameInput then waypointName=cleanName(pointNameInput.Text) else waypointName=cleanName(waypointName) end
        waypoints[waypointSlot]={name=waypointName,cf=root.CFrame,placeId=game.PlaceId}
        notice("Punto "..waypointSlot.." guardado: "..waypointName)
        refresh()
    end

    local function goWaypoint()
        local point=waypoints[waypointSlot]
        if not point then notice("Este espacio de punto esta vacio.");return end
        if point.placeId~=game.PlaceId then notice("El punto pertenece a otro lugar.");return end
        teleport(point.cf,"Ir a "..point.name)
    end

    local function returnPrevious()
        local point=previousPosition
        if not point or point.placeId~=game.PlaceId then notice("No hay una posicion anterior de este lugar.");return end
        teleport(point.cf,"Volver a la posicion anterior")
    end

    local function pointUnderMouse()
        if not flags.ClickTP or not motionAvailable() then return end
        local character,humanoid,root=characterParts()
        local camera=workspace.CurrentCamera
        if not root or not camera then return end
        local mouse=UIS:GetMouseLocation()
        local ray=camera:ScreenPointToRay(mouse.X,mouse.Y)
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={character,camera}
        params.IgnoreWater=true
        params.RespectCanCollide=true
        local hit=workspace:Raycast(ray.Origin,ray.Direction*2000,params)
        if not hit or not finiteVector(hit.Position) or not finiteVector(hit.Normal) then notice("No hay una superficie cargada bajo el cursor.");return end
        if hit.Normal.Y<0.5 then notice("Elige una superficie suficientemente horizontal.");return end
        local box,reason=bodyBox(character,root)
        if not box then notice(reason);return end
        local height=math.max(root.Size.Y/2+math.max(0,humanoid.HipHeight),box.feetOffset)+0.2
        local position=hit.Position+Vector3.new(0,height,0)
        local goal=CFrame.new(position)*(root.CFrame-root.Position)
        teleport(goal,"Punto indicado")
    end

    local function startPeek()
        if not flags.PeekReturn or not motionAvailable() then return end
        local character,_,root=characterParts()
        if not root then return end
        held.peek=true
        peek={character=character,root=root,cf=root.CFrame,generation=generation}
        if status then status.Text="PEEK RETURN: origen guardado; suelta LeftAlt para solicitar volver." end
    end

    local function finishPeek()
        local saved=peek
        peek=nil;held.peek=false
        if not saved or not flags.PeekReturn or not motionAvailable() then return end
        local character,_,root=characterParts()
        if saved.generation~=generation or saved.character~=character or saved.root~=root then return end
        teleport(saved.cf,"Peek Return",saved.character)
    end

    function api.TransformFly(direction, dt, root)
        if not alive or not enabled() or not finiteVector(direction) then api.ResetFly();return Vector3.zero end
        if not inputAvailable() then api.ResetFly();return Vector3.zero end
        local flySpeed=clamp(tonumber(settings.FlySpeed) or 80,0,500)
        if not flags.FlySmooth then
            api.ResetFly()
            return direction.Magnitude>0.001 and direction.Unit*flySpeed or Vector3.zero
        end
        if UIS:IsKeyDown(Enum.KeyCode.F) and not reserved(Enum.KeyCode.F) then
            flyRoot,flyValue=root,Vector3.zero
            return Vector3.zero
        end
        if root~=flyRoot then
            flyRoot=root
            local initial=root and root.AssemblyLinearVelocity
            flyValue=finiteVector(initial) and initial or Vector3.zero
            if flyValue.Magnitude>500 then flyValue=flyValue.Unit*500 end
        end
        local desired=Vector3.zero
        if direction.Magnitude>0.001 then
            local unit=direction.Unit
            local vertical=clamp(tonumber(settings.V49FlyVerticalSpeed) or 60,5,300)
            desired=Vector3.new(unit.X*flySpeed,unit.Y*vertical,unit.Z*flySpeed)
        end
        local delta=desired-flyValue
        local rate=desired.Magnitude<flyValue.Magnitude and settings.V49FlyDeceleration or settings.V49FlyAcceleration
        rate=clamp(tonumber(rate) or 300,25,2000)
        local time=finite(dt) and clamp(dt,0,0.1) or 0
        local step=rate*time
        if delta.Magnitude<=step then flyValue=desired
        elseif delta.Magnitude>0 then flyValue=flyValue+delta.Unit*step end
        return flyValue
    end

    refresh=function()
        for key,entry in pairs(controls) do
            if flags[key]~=nil then entry.button.Text=entry.label..(flags[key] and " : ON" or " : OFF") end
        end
        if controls.ForwardOnly then controls.ForwardOnly.Text="AUTO SPRINT FORWARD ONLY: "..(settings.V49SprintForwardOnly and "ON" or "OFF") end
        local point=waypoints[waypointSlot]
        if slotControl then slotControl.Text="WAYPOINT SLOT "..waypointSlot..": "..(point and point.name or "EMPTY") end
        if slotLabel then
            local out={}
            for index=1,5 do out[#out+1]=tostring(index)..". "..(waypoints[index] and waypoints[index].name or "vacio") end
            slotLabel.Text=table.concat(out,"\n")
        end
    end

    local function toggleControl(key,label)
        local button=ctx.Button(label.." : OFF",function() toggleFlag(key) end)
        controls[key]={button=button,label=label}
    end

    ctx.SetPage("Main")
    ctx.SetPage("MOVEMENT")
    ctx.Info("V4.9 MOVEMENT",28)
    status=ctx.Info("Mantener Space: Bunny Hop | LeftControl: crouch | LeftAlt: Peek Return | T: destino bajo el cursor | F: freno de Fly mejorado.",88)
    toggleControl("BunnyHop","BUNNY HOP [hold Space]")
    ctx.Info("Salta al aterrizar mientras mantienes Space. Activarlo desactiva los saltos extra V4.8; activar de nuevo esos saltos desactiva Bunny Hop.",76)
    toggleControl("Crouch","CROUCH [hold LeftControl]")
    ctx.Slider("V49CrouchSpeed","Crouch speed",2,16,1," studs/s")
    ctx.Slider("V49CrouchDrop","Crouch posture drop",0.25,2,0.25," studs")
    ctx.Info("Postura y velocidad locales. No se garantiza una hitbox menor reconocida por el servidor. Sprint/Slide antiguos se desactivan al activar crouch.",78)
    toggleControl("AutoSprint","CONTEXTUAL AUTO SPRINT")
    ctx.Slider("V49AutoSprintSpeed","Auto sprint speed",16,50,1," studs/s")
    controls.ForwardOnly=ctx.Button("AUTO SPRINT FORWARD ONLY: OFF",function()
        settings.V49SprintForwardOnly=not settings.V49SprintForwardOnly
        refresh()
    end)
    ctx.Info("Recupera la velocidad previa al parar. Crouch tiene prioridad sobre Auto Sprint mientras mantienes LeftControl.",65)
    toggleControl("FlySmooth","SMOOTH FLY (uses original Fly)")
    ctx.Slider("V49FlyVerticalSpeed","Fly vertical speed",5,300,5," studs/s")
    ctx.Slider("V49FlyAcceleration","Fly acceleration",25,1000,25," studs/s2")
    ctx.Slider("V49FlyDeceleration","Fly deceleration",25,1500,25," studs/s2")
    ctx.Info("Activa tambien Fly en los controles originales. F detiene el impulso del controlador; no se crea un segundo motor de vuelo.",70)
    ctx.SetPage("TELEPORTS")
    ctx.Info("WAYPOINTS / LOCAL POSITION REQUESTS",30)
    slotControl=ctx.Dropdown("WAYPOINT SLOT 1: EMPTY",function()
        local choices={}
        for index=1,5 do choices[#choices+1]={label=tostring(index)..". "..(waypoints[index] and waypoints[index].name or "EMPTY"),slot=index} end
        return choices
    end,function(choice)
        waypointSlot=clamp(math.floor(tonumber(choice.slot) or 1),1,5)
        waypointName=waypoints[waypointSlot] and waypoints[waypointSlot].name or ("Punto "..waypointSlot)
        if pointNameInput then pointNameInput.Text=waypointName end
        refresh()
    end)
    if ctx.TextInput then
        pointNameInput=ctx.TextInput("Waypoint name",waypointName,function(value) waypointName=cleanName(value) end)
    end
    ctx.Button("SAVE WAYPOINT",saveWaypoint)
    ctx.Button("GO TO WAYPOINT",goWaypoint)
    ctx.Button("DELETE WAYPOINT",function()
        waypoints[waypointSlot]=nil
        waypointName="Punto "..waypointSlot
        if pointNameInput then pointNameInput.Text=waypointName end
        refresh()
    end)
    ctx.Button("RETURN TO PREVIOUS POSITION",returnPrevious)
    slotLabel=ctx.Info("",108)
    toggleControl("ClickTP","POINT TELEPORT [T at mouse]")
    toggleControl("PeekReturn","PEEK RETURN [hold LeftAlt]")
    ctx.Info("Posiciones de esta sesion/lugar. Comprueba superficie y espacio antes de mover. El servidor puede corregir el traslado. Abrir menu, cambiar camara o personaje cancela Peek Return.",95)
    ctx.Button("STOP V4.9 MOVEMENT",function() api.Stop() end)

    function api.Stop()
        for key in pairs(flags) do flags[key]=false end
        generation=generation+1
        cancelTransient()
        refresh()
    end

    function api.Destroy()
        if not alive then return end
        api.Stop()
        teardown()
        waypoints,previousPosition={},nil
    end

    connect(UIS.InputBegan,function(input,processed)
        if processed or not inputAvailable() or reserved(input.KeyCode) then return end
        if input.KeyCode==Enum.KeyCode.Space and flags.BunnyHop then held.jump=true
        elseif input.KeyCode==Enum.KeyCode.LeftControl and flags.Crouch then held.crouch=true
        elseif input.KeyCode==Enum.KeyCode.LeftAlt and flags.PeekReturn then startPeek()
        elseif input.KeyCode==Enum.KeyCode.T then pointUnderMouse() end
    end)
    connect(UIS.InputEnded,function(input)
        if input.KeyCode==Enum.KeyCode.Space then held.jump=false;bunnyGroundLatch=false
        elseif input.KeyCode==Enum.KeyCode.LeftControl then held.crouch=false;restorePosture()
        elseif input.KeyCode==Enum.KeyCode.LeftAlt then finishPeek() end
    end)
    connect(UIS.WindowFocusReleased,function() localFocused=false;cancelTransient() end)
    connect(UIS.WindowFocused,function() localFocused=true end)
    connect(player.CharacterRemoving,function() generation=generation+1;cancelTransient() end)
    connect(player.CharacterAdded,function() generation=generation+1;cancelTransient() end)
    connect(RunService.Heartbeat,function()
        if not inputAvailable() then cancelTransient();return end
        if settings.Fly then
            -- The original Fly owns velocity; do not reset its smoothing every Heartbeat.
            peek=nil;held.jump,held.crouch,held.peek=false,false,false
            bunnyGroundLatch=false
            restorePosture()
            return
        end
        local _,humanoid,root=characterParts()
        if not root then cancelTransient();return end
        local crouching=flags.Crouch and held.crouch and UIS:IsKeyDown(Enum.KeyCode.LeftControl)
        local move=humanoid.MoveDirection
        local sprinting=flags.AutoSprint and finiteVector(move) and move.Magnitude>0.05
        if sprinting and settings.V49SprintForwardOnly then
            local camera=workspace.CurrentCamera
            local forward=camera and camera.CFrame.LookVector or root.CFrame.LookVector
            forward=Vector3.new(forward.X,0,forward.Z)
            sprinting=forward.Magnitude>0.001 and move.Unit:Dot(forward.Unit)>0.25
        end
        if crouching then
            local originalHip=hipEntry and hipEntry.object==humanoid and hipEntry.original or humanoid.HipHeight
            local drop=clamp(tonumber(settings.V49CrouchDrop) or 1,0.25,2)
            hipEntry=writeOwned(hipEntry,humanoid,"HipHeight",math.max(0,originalHip-drop))
            local originalOffset=offsetEntry and offsetEntry.object==humanoid and offsetEntry.original or humanoid.CameraOffset
            if finiteVector(originalOffset) then
                offsetEntry=writeOwned(offsetEntry,humanoid,"CameraOffset",originalOffset-Vector3.new(0,drop*0.5,0))
            end
            speedEntry=writeOwned(speedEntry,humanoid,"WalkSpeed",clamp(tonumber(settings.V49CrouchSpeed) or 8,2,16))
        else
            restoreEntry(hipEntry);restoreEntry(offsetEntry);hipEntry,offsetEntry=nil,nil
            if sprinting then
                speedEntry=writeOwned(speedEntry,humanoid,"WalkSpeed",clamp(tonumber(settings.V49AutoSprintSpeed) or 26,16,50))
            else restoreEntry(speedEntry);speedEntry=nil end
        end
        local grounded=humanoid.FloorMaterial~=Enum.Material.Air
        if not grounded then bunnyGroundLatch=false end
        local jumpHeld=held.jump and UIS:IsKeyDown(Enum.KeyCode.Space)
        if flags.BunnyHop and jumpHeld and grounded and not bunnyGroundLatch and not crouching
            and os.clock()-bunnyLastJump>=0.15 then
            bunnyGroundLatch=true;bunnyLastJump=os.clock()
            humanoid.Jump=true
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    refresh()
    return api
end

)(ctx)
-- END V49 motion_extension.lua

-- BEGIN V49 camera_extension.lua
v48.v49.camera = (
-- V4.9 camera additions: shoulder view and mouse-driven smooth Freecam.
-- Standard Lua syntax. Uses client camera APIs; no network or executor hooks.
function(ctx)
    local api = {}
    local UIS, RunService, player = ctx.UIS, ctx.RunService, ctx.Player
    local settings, clamp = ctx.Settings, ctx.Clamp
    local CAS = game:GetService("ContextActionService")
    local alive, mode, state = true, "Normal", nil
    local connections, controls, poses = {}, {}, {}
    local selectedSlot, side = 1, 1
    local position, velocity = Vector3.zero, Vector3.zero
    local yaw, pitch = 0, 0
    local mouseHeld, mouseDelta = false, Vector2.zero
    local inputState = nil
    local windowFocused = true
    local owner = {}
    local bindName = "PrivateHubV49Freecam_" .. tostring(math.floor(os.clock() * 1000000))
    local lookBindName = bindName .. "_MouseLook"
    local statusLabel, refresh, stopCamera
    local defaults = {
        V49ShoulderDistance = 8, V49ShoulderOffset = 2, V49ShoulderHeight = 1,
        V49FreecamSpeed = 26, V49FreecamResponse = 10,
        V49CameraSensitivity = 100
    }
    for key, value in pairs(defaults) do if settings[key] == nil then settings[key] = value end end

    local function enabled()
        return alive and ctx.Active() and ctx.Enabled()
    end

    local function notify(message, errorFlag)
        ctx.Record("V4.9 Camera: " .. tostring(message), errorFlag)
        if statusLabel and statusLabel.Parent then statusLabel.Text = tostring(message) end
        if ctx.Notify then ctx.Notify(tostring(message)) end
    end

    local function finite(number)
        return type(number) == "number" and number == number and math.abs(number) < math.huge
    end

    local function numberSetting(key, minimum, maximum, fallback)
        local value = settings[key]
        return finite(value) and clamp(value, minimum, maximum) or fallback
    end

    local function inputAllowed()
        return enabled() and windowFocused and (not ctx.WindowFocused or ctx.WindowFocused())
            and not UIS:GetFocusedTextBox() and not (ctx.MenuOpen and ctx.MenuOpen())
    end

    local function characterParts()
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local head = character and character:FindFirstChild("Head")
        if not character or not character.Parent or not humanoid or humanoid.Health <= 0
            or not root or not root:IsA("BasePart") then return nil end
        if head and not head:IsA("BasePart") then head = nil end
        return character, humanoid, root, head
    end

    local function writeProperty(object, property, value)
        if not state then return end
        local properties = state.properties[object]
        if not properties then properties = {}; state.properties[object] = properties end
        local entry = properties[property]
        if not entry then
            entry = {original = object[property], hasOriginal = true}
            properties[property] = entry
        end
        object[property] = value
        entry.last = object[property]
    end

    local function releaseMouse()
        local previous = inputState
        inputState = nil
        mouseDelta = Vector2.zero
        if not previous then return end
        for property, entry in pairs(previous) do
            pcall(function() if UIS[property] == entry.last then UIS[property] = entry.original end end)
        end
    end

    local function lockMouse()
        if not inputState then
            inputState = {
                MouseBehavior = {original = UIS.MouseBehavior},
                MouseIconEnabled = {original = UIS.MouseIconEnabled}
            }
        end
        for property, value in pairs({MouseBehavior = Enum.MouseBehavior.LockCurrentPosition, MouseIconEnabled = false}) do
            local entry = inputState[property]
            if entry.last ~= nil and UIS[property] ~= entry.last then entry.original = UIS[property] end
            UIS[property] = value
            entry.last = UIS[property]
        end
    end

    local function configureAngles(cf)
        local look = cf.LookVector
        yaw = math.atan2(-look.X, -look.Z)
        pitch = math.asin(clamp(look.Y, -1, 1))
    end

    local function restoreProperty(object, property, entry)
        pcall(function()
            if object[property] ~= entry.last then return end
            local original = entry.original
            if property == "CameraSubject" and original and not original.Parent then
                local _, humanoid = characterParts()
                original = humanoid
            end
            object[property] = original
        end)
    end

    stopCamera = function()
        local previous = state
        mode, state = "Normal", nil
        velocity, mouseDelta = Vector3.zero, Vector2.zero
        mouseHeld = false
        pcall(function() CAS:UnbindAction(bindName) end)
        pcall(function() CAS:UnbindAction(lookBindName) end)
        releaseMouse()
        if previous then
            for object, properties in pairs(previous.properties) do
                for property, entry in pairs(properties) do
                    if property ~= "CameraType" then restoreProperty(object, property, entry) end
                end
                if properties.CameraType then restoreProperty(object, "CameraType", properties.CameraType) end
            end
        end
        if ctx.ReleaseCamera then ctx.ReleaseCamera(owner) end
        if refresh then refresh() end
    end

    local function onError(message)
        stopCamera()
        notify("Modo de camara detenido: " .. tostring(message), true)
    end

    local function connect(signal, callback)
        local connection = signal:Connect(function(...)
            if not alive or not ctx.Active() then return end
            local ok, err = pcall(callback, ...)
            if not ok then onError(err) end
        end)
        connections[#connections + 1] = connection
        ctx.Track(connection)
        return connection
    end

    local function blockFreecamMovement()
        CAS:BindActionAtPriority(bindName, function()
            if mode == "Freecam" and not UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Sink end
            return Enum.ContextActionResult.Pass
        end, false, 3100, Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
            Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Space,
            Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right)
    end

    local function bindMouseLook()
        local function handleMouseLook(inputStateValue)
            -- End/Cancel always release our capture, including after a menu/focus change.
            if inputStateValue == Enum.UserInputState.End or inputStateValue == Enum.UserInputState.Cancel then
                mouseHeld = false
                releaseMouse()
            end
            if mode == "Normal" or not inputAllowed() then
                mouseHeld = false
                releaseMouse()
                return Enum.ContextActionResult.Pass
            end
            if inputStateValue == Enum.UserInputState.Begin then
                mouseHeld = true
                lockMouse()
            end
            return Enum.ContextActionResult.Sink
        end
        CAS:BindActionAtPriority(lookBindName, function(_, inputStateValue)
            local ok, result = pcall(handleMouseLook, inputStateValue)
            if not ok then onError(result); return Enum.ContextActionResult.Pass end
            return result
        end, false, 3101, Enum.UserInputType.MouseButton2)
    end

    local function beginMode(nextMode, pose)
        if not enabled() then notify("Sal de SAFE MODE y TEST MODE para activar la camara."); return false end
        local camera = workspace.CurrentCamera
        if not camera then notify("No hay una camara activa."); return false end
        if nextMode == "Shoulder" and not characterParts() then notify("Espera a que aparezca tu personaje."); return false end
        stopCamera()
        if ctx.ClaimCamera and ctx.ClaimCamera(owner) == false then
            notify("No se pudo obtener el control de la camara."); return false
        end
        if ctx.StopFly then ctx.StopFly() end
        state = {camera = camera, properties = {}}
        mode = nextMode
        position = (pose and pose.cf or camera.CFrame).Position
        velocity = Vector3.zero
        configureAngles(pose and pose.cf or camera.CFrame)
        writeProperty(camera, "CameraType", Enum.CameraType.Scriptable)
        writeProperty(camera, "CFrame", pose and pose.cf or camera.CFrame)
        if pose then writeProperty(camera, "FieldOfView", pose.fov) end
        local _, humanoid = characterParts()
        if humanoid then writeProperty(camera, "CameraSubject", humanoid) end
        if nextMode == "Shoulder" then
            writeProperty(player, "CameraMode", Enum.CameraMode.Classic)
        else blockFreecamMovement() end
        bindMouseLook()
        if refresh then refresh() end
        return true
    end

    function api.StartFreecam()
        if mode == "Freecam" then stopCamera(); return true end
        local ok, result = pcall(beginMode, "Freecam")
        if not ok then onError(result); return false end
        return result
    end

    function api.StartShoulder()
        if mode == "Shoulder" then stopCamera(); return true end
        local ok, result = pcall(beginMode, "Shoulder")
        if not ok then onError(result); return false end
        return result
    end

    function api.StopCamera() stopCamera() end
    function api.IsFreecam() return mode=="Freecam" end
    function api.CameraBusy() return mode ~= "Normal" end
    function api.GetMode() return mode end
    function api.GetPoses()
        local result = {}
        for i = 1, 3 do
            local pose = poses[i]
            if pose then result[#result + 1] = {cf = pose.cf, fov = pose.fov, place = pose.place} end
        end
        return result
    end
    function api.Stop() stopCamera() end

    function api.Destroy()
        if not alive then return end
        stopCamera()
        alive = false
        for _, connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        connections, poses = {}, {}
    end
    if ctx.RegisterCleanup then ctx.RegisterCleanup(api.Destroy) end

    local function switchShoulder()
        side = -side
        if refresh then refresh() end
    end

    local function savePose()
        if not enabled() then notify("Sal de SAFE MODE antes de guardar una vista."); return end
        local camera = workspace.CurrentCamera
        if not camera then return end
        poses[selectedSlot] = {cf = camera.CFrame, fov = camera.FieldOfView, place = game.PlaceId}
        notify("Vista " .. selectedSlot .. " guardada para esta sesion.")
        refresh()
    end

    local function loadPose()
        local pose = poses[selectedSlot]
        if not pose then notify("Ese espacio de camara esta vacio."); return end
        if pose.place ~= game.PlaceId then notify("Esa vista pertenece a otro lugar."); return end
        if mode == "Freecam" and state and state.camera == workspace.CurrentCamera then
            position, velocity = pose.cf.Position, Vector3.zero
            configureAngles(pose.cf)
            writeProperty(state.camera, "CFrame", pose.cf)
            writeProperty(state.camera, "FieldOfView", pose.fov)
        else
            local ok, result = pcall(beginMode, "Freecam", pose)
            if not ok then onError(result) end
        end
        refresh()
    end

    local function updateRotation(dt)
        local delta = mouseDelta
        mouseDelta = Vector2.zero
        if not inputAllowed() then mouseHeld = false; releaseMouse(); return end
        if mouseHeld then
            lockMouse()
            local sensitivity = numberSetting("V49CameraSensitivity", 25, 300, 100) / 100 * 0.0025
            yaw = yaw - delta.X * sensitivity
            pitch = clamp(pitch - delta.Y * sensitivity, -1.5, 1.5)
        else releaseMouse() end
        local horizontal, vertical = 0, 0
        if UIS:IsKeyDown(Enum.KeyCode.Left) then horizontal = horizontal + 1 end
        if UIS:IsKeyDown(Enum.KeyCode.Right) then horizontal = horizontal - 1 end
        if UIS:IsKeyDown(Enum.KeyCode.Up) then vertical = vertical + 1 end
        if UIS:IsKeyDown(Enum.KeyCode.Down) then vertical = vertical - 1 end
        yaw = yaw + horizontal * dt * 1.5
        pitch = clamp(pitch + vertical * dt * 1.2, -1.5, 1.5)
    end

    local function shoulderStep(camera, rotation)
        local character, humanoid, root, head = characterParts()
        if not character then stopCamera(); return end
        if camera.CameraSubject ~= humanoid then writeProperty(camera, "CameraSubject", humanoid) end
        local height = numberSetting("V49ShoulderHeight", -1, 4, 1)
        local focus = (head and head.Position or root.Position + Vector3.new(0, 2, 0)) + Vector3.new(0, height, 0)
        local distance = numberSetting("V49ShoulderDistance", 2, 20, 8)
        local lateral = numberSetting("V49ShoulderOffset", 0, 5, 2) * side
        local desired = focus - rotation.LookVector * distance + rotation.RightVector * lateral
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {character, camera}
        params.RespectCanCollide = true
        params.IgnoreWater = true
        local ray = desired - focus
        if ray.Magnitude > 0.01 then
            local hit = workspace:Raycast(focus, ray, params)
            if hit then desired = hit.Position - ray.Unit * math.min(0.35, ray.Magnitude * 0.25) end
        end
        local target = focus + rotation.LookVector * 25
        if (target - desired).Magnitude < 0.01 then target = desired + rotation.LookVector end
        writeProperty(camera, "CFrame", CFrame.lookAt(desired, target))
        writeProperty(camera, "Focus", CFrame.new(focus))
    end

    local function freecamStep(camera, rotation, dt)
        local targetVelocity = Vector3.zero
        if inputAllowed() then
            local x, y, z = 0, 0, 0
            if UIS:IsKeyDown(Enum.KeyCode.W) then z = z - 1 end
            if UIS:IsKeyDown(Enum.KeyCode.S) then z = z + 1 end
            if UIS:IsKeyDown(Enum.KeyCode.A) then x = x - 1 end
            if UIS:IsKeyDown(Enum.KeyCode.D) then x = x + 1 end
            if UIS:IsKeyDown(Enum.KeyCode.Q) then y = y - 1 end
            if UIS:IsKeyDown(Enum.KeyCode.E) then y = y + 1 end
            local direction = rotation:VectorToWorldSpace(Vector3.new(x, 0, z)) + Vector3.new(0, y, 0)
            if direction.Magnitude > 0.001 then
                targetVelocity = direction.Unit * numberSetting("V49FreecamSpeed", 1, 150, 26)
            end
            local response = numberSetting("V49FreecamResponse", 2, 30, 10)
            velocity = velocity:Lerp(targetVelocity, 1 - math.exp(-response * dt))
        else velocity = Vector3.zero end
        position = position + velocity * dt
        writeProperty(camera, "CFrame", CFrame.new(position) * rotation)
        writeProperty(camera, "Focus", CFrame.new(position + rotation.LookVector * 20))
        local _, humanoid = characterParts()
        if humanoid then humanoid:Move(Vector3.zero, false) end
    end

    local function cameraStep(dt)
        if mode == "Normal" then return end
        if not enabled() or not windowFocused or (ctx.WindowFocused and not ctx.WindowFocused()) then stopCamera(); return end
        local camera = workspace.CurrentCamera
        if not camera or not state or state.camera ~= camera or camera.CameraType ~= Enum.CameraType.Scriptable then stopCamera(); return end
        if not finite(dt) then return end
        local step = clamp(dt, 0, 0.1)
        updateRotation(step)
        local rotation = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
        if mode == "Shoulder" then shoulderStep(camera, rotation)
        else freecamStep(camera, rotation, step) end
    end

    refresh = function()
        if controls.shoulder then controls.shoulder.Text = "SHOULDER CAMERA: " .. (mode == "Shoulder" and "ON" or "OFF") end
        if controls.side then controls.side.Text = "CAMERA SHOULDER: " .. (side > 0 and "RIGHT" or "LEFT") .. " (V)" end
        if controls.freecam then controls.freecam.Text = "FREECAM V2: " .. (mode == "Freecam" and "ON" or "OFF") end
        if controls.slot then controls.slot.Text = "CAMERA POSE SLOT: " .. selectedSlot .. (poses[selectedSlot] and " (saved)" or " (empty)") end
    end

    ctx.SetPage("Visuals")
    ctx.SetPage("LEGIT")
    ctx.Info("V4.9 SHOULDER CAMERA / FREECAM V2", 32)
    statusLabel = ctx.Info("Camara local. RMB para girar, flechas como alternativa. Los modos de camara del hub son excluyentes.", 65)
    controls.shoulder = ctx.Button("SHOULDER CAMERA: OFF", function() api.StartShoulder() end)
    controls.side = ctx.Button("CAMERA SHOULDER: RIGHT (V)", switchShoulder)
    ctx.Slider("V49ShoulderDistance", "Shoulder distance", 2, 20, 1, " studs")
    ctx.Slider("V49ShoulderOffset", "Shoulder side offset", 0, 5, 0.25, " studs")
    ctx.Slider("V49ShoulderHeight", "Shoulder height offset", -1, 4, 0.25, " studs")
    ctx.Info("V cambia de hombro cuando esta camara esta activa. Si V ya es una tecla del menu/ragebot/cierre, usa el boton. Un raycast acorta la distancia ante paredes detectables.", 86)
    controls.freecam = ctx.Button("FREECAM V2: OFF", function() api.StartFreecam() end)
    ctx.Slider("V49FreecamSpeed", "Freecam V2 speed", 1, 150, 1, " studs/s")
    ctx.Slider("V49FreecamResponse", "Freecam V2 response", 2, 30, 1, "")
    ctx.Slider("V49CameraSensitivity", "Camera mouse sensitivity", 25, 300, 5, "%")
    ctx.Info("FREECAM V2: WASD, Q/E para altura y RMB para girar; flechas alternativas. Oculta el menu para moverte. Una respuesta mayor acelera y frena mas rapido.", 80)
    controls.slot = ctx.Button("CAMERA POSE SLOT: 1 (empty)", function() selectedSlot = selectedSlot % 3 + 1; refresh() end)
    ctx.Button("SAVE CAMERA POSE", savePose)
    ctx.Button("LOAD CAMERA POSE", loadPose)
    ctx.Button("CLEAR CAMERA POSE", function() poses[selectedSlot] = nil; refresh() end)
    ctx.Info("Tres vistas guardadas por sesion: posicion, orientacion y FOV. Cargar una vista activa Freecam V2 y no mueve al personaje.", 65)
    ctx.Button("RESTORE V4.9 CAMERA", stopCamera)

    connect(RunService.RenderStepped, cameraStep)
    connect(UIS.InputBegan, function(input, processed)
        if processed or mode == "Normal" or not inputAllowed() then return end
        if input.UserInputType == Enum.UserInputType.MouseButton2 then mouseHeld = true; return end
        if mode == "Shoulder" and input.KeyCode == Enum.KeyCode.V then
            if settings.MenuKey == "V" or settings.ManualKey == "V" or settings.CloseKey == "V" then return end
            switchShoulder()
        end
    end)
    connect(UIS.InputChanged, function(input)
        if mode ~= "Normal" and mouseHeld and inputAllowed() and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Delta
            if delta and finite(delta.X) and finite(delta.Y) then mouseDelta = mouseDelta + Vector2.new(delta.X, delta.Y) end
        end
    end)
    connect(UIS.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then mouseHeld = false; releaseMouse() end
    end)
    connect(UIS.WindowFocusReleased, function() windowFocused = false; stopCamera() end)
    connect(UIS.WindowFocused, function() windowFocused = true end)
    connect(player.CharacterRemoving, stopCamera)
    connect(player.CharacterAdded, stopCamera)
    connect(workspace:GetPropertyChangedSignal("CurrentCamera"), stopCamera)
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    refresh()
    return api
end

)(ctx)
-- END V49 camera_extension.lua

    if v48.v49.aim then
        local previousAllows = v48.extras.AllowsTarget
        v48.extras.AllowsTarget = function(player, part)
            return not v48.v49.aim.IsIgnored(player) and previousAllows(player, part)
        end
    end
    v48.context.TriggerCandidate = function(player, part, dt)
        return not v48.v49.aim or v48.v49.aim.TriggerCandidate(player, part, dt)
    end
    v48.context.ResetTrigger = function() if v48.v49.aim then v48.v49.aim.ResetTrigger() end end
    v48.context.BeforeLegacyMovement = function(key, value)
        if v48.v5.motion then v48.v5.motion.OnLegacyMovement(key, value) end
        if v48.v49.motion then v48.v49.motion.OnLegacyMovement(key, value) end
    end
    v48.context.BlockLegacyJump = function()
        return (v48.v5.motion and v48.v5.motion.BlockLegacyJump()) or (v48.v49.motion and v48.v49.motion.BlockLegacyJump()) or false
    end
    v48.context.BeforeLegacyCamera = function()
        v48.v51.stopReplay()
        if v48.v5.camera then v48.v5.camera.StopCamera() end
        if v48.v5.motion then v48.v5.motion.BeginCamera() end
        if v48.v49.camera then v48.v49.camera.StopCamera() end
        if v48.v49.motion then v48.v49.motion.BeginCamera() end
    end
    v48.context.BeforePositionChange = function(reason)
        if v48.v5.motion then v48.v5.motion.CancelTransient(reason) end
        if v48.v49.motion then v48.v49.motion.CancelTransient(reason) end
    end
    container = pages.Main
    info("V4.9: 15 mejoras de cliente integradas. Las funciones anteriores siguen disponibles; las opciones del servidor mantienen sus limites de compatibilidad.", 75)
end


-- V5 additions use the existing lifecycle and return independent controllers.
do
    local ctx = copyTable(v48.context)
    ctx.Enabled = function() return active and not v45.safe and not testMode and not v48.v5.stopping and not v48.v5.destroyed end
    ctx.WindowFocused = function() return v48.windowFocused end
    ctx.GetSelectedTarget = function() return selectedTarget end
    ctx.SetOriginalTarget = setOriginalTarget
    ctx.GetRageTarget = function() return selectedRageTarget, rageTargetMode end
    ctx.SetRageTarget = setRageTarget
    ctx.GetExtras = function() return v48.extras end
    ctx.GetV49Aim = function() return v48.v49.aim end
    ctx.GetV49Motion = function() return v48.v49.motion end
    ctx.GetCameraPoses = function() return v48.v49.camera and v48.v49.camera.GetPoses() or {} end
    ctx.ValidTarget = validTarget
    ctx.ResetRagebot = function() if resetRagebot then resetRagebot() end end
    ctx.SyntheticMouseActive = v48.syntheticMouseActive
    ctx.ReleaseInput = v48.releaseInput
    ctx.HttpService = HttpService
    ctx.GetPlaceId = function() return game.PlaceId end
    ctx.KeyReserved = function(name, ownSetting)
        if not name or name == "None" then return false end
        for _, key in ipairs({"MenuKey", "ManualKey", "CloseKey", "V5VaultKey", "V5WallRunKey",
            "V5PickTargetKey", "V5NextTargetKey", "V5PrevTargetKey",
            "V5PickRageKey", "V5NextRageKey", "V5PrevRageKey"}) do
            if key ~= ownSetting and settings[key] == name then return true end
        end
        if ownSetting ~= "V49AimBinding" and settings.V49AimMode == "Hold" and settings.V49AimBinding == name then return true end
        if ownSetting ~= "V5TriggerBinding" and settings.V5TriggerMode == "Hold" and settings.V5TriggerBinding == name then return true end
        return false
    end
    ctx.ReadText = function(name)
        local reader = v48.resolve("readfile")
        if not reader then return nil, "readfile no disponible" end
        local ok, result = pcall(reader, name)
        if not ok or type(result) ~= "string" then return nil, tostring(result) end
        return result
    end
    ctx.WriteText = function(name, value)
        local writer = v48.resolve("writefile")
        if not writer then return false, "writefile no disponible" end
        local ok, result = pcall(writer, name, value)
        if not ok then
    return false, tostring(result)
end

if result == false then
    return false, "Guardado rechazado"
end

return true, nil
    end
    ctx.RegisterCleanup = function(callback)
        assert(type(callback) == "function", "cleanup must be a function")
        v48.v5.cleanups[#v48.v5.cleanups + 1] = callback
    end
    ctx.SetLegacyMovement = function(key, value)
        return v48.gameplay and v48.gameplay.SetMovementEnabled(key, value) or false
    end
    ctx.GetLegacyMovement = function(key)
        return v48.gameplay and v48.gameplay.GetMovementEnabled(key) or false
    end
    ctx.BeginMotion = function(owner)
        if not ctx.Enabled() or v48.automationBusy() then return false end
        if v48.v5.motionOwner and v48.v5.motionOwner ~= owner then return false end
        if v48.v49.motion then v48.v49.motion.CancelTransient("V5 maneuver") end
        ctx.StopFly()
        v48.v5.motionOwner = owner
        return true
    end
    ctx.ReleaseMotion = function(owner)
        if v48.v5.motionOwner == owner then v48.v5.motionOwner = nil end
    end
    ctx.IsMotionOwner = function(owner) return v48.v5.motionOwner == owner end
    ctx.ClaimCamera = function(owner)
        if not ctx.Enabled() then return false end
        v48.v51.stopReplay()
        if v48.v5.cameraOwner and v48.v5.cameraOwner ~= owner then return false end
        if v48.v49.camera then v48.v49.camera.StopCamera() end
        if v48.gameplay then v48.gameplay.StopCamera() end
        if v47.stopScene then v47.stopScene() end
        if v48.v5.motion then v48.v5.motion.BeginCamera() end
        if v48.v49.motion then v48.v49.motion.BeginCamera() end
        ctx.StopFly()
        v48.releaseInput()
        v48.v5.cameraOwner = owner
        return true
    end
    ctx.ReleaseCamera = function(owner)
        if v48.v5.cameraOwner == owner then v48.v5.cameraOwner = nil end
    end
    ctx.TextInput = function(label, initial, callback)
        return v48.v5.textInput(label, initial, callback, 1024)
    end

-- BEGIN V5 aim_extension.lua
v48.v5.aim = (
-- V5 assistant profiles, visible parts, independent selectors and input options.
-- Standard Lua syntax. All observations and actions remain on the client.
function(ctx)
    local api = {}
    local Players, UIS, RunService = ctx.Players, ctx.UIS, ctx.RunService
    local me, settings, clamp = ctx.Player, ctx.Settings, ctx.Clamp
    local alive, focused = true, true
    local connections, controls = {}, {}
    local profiles, profileOwner, selectedProfile = {}, nil, nil
    local profileRevision, rageRevision, uiElapsed = 0, 0, 0
    local toolNames, toolSet = {}, {}
    local visibleCache, frameNumber = {}, 0
    local refresh, profileLabel, toolBox, rageSignature
    local defaults = {
        V5ToolProfiles = false, V5TargetHotkeys = false,
        V5PickTargetKey = "None", V5NextTargetKey = "None", V5PrevTargetKey = "None",
        V5PickRageKey = "None", V5NextRageKey = "None", V5PrevRageKey = "None",
        V5TriggerMode = "Toggle", V5TriggerBinding = "MouseButton2",
        V5RageConfig = false, V5RageDistance = 2.5,
        V5RageClickDelay = 45, V5RageStartWindow = 3, V5RageToolFilter = false
    }
    for key, value in pairs(defaults) do if settings[key] == nil then settings[key] = value end end

    local profileFields = {
        FOV = {"number", 50, 700}, AimSmoothness = {"number", 1, 100},
        AimV2Smoothness = {"number", 1, 100}, HitChance = {"number", 0, 100},
        HitPart = {"choice", Head = true, Body = true, Random = true, Visible = true},
        TeamCheck = {"boolean"}, WallCheck = {"boolean"},
        TriggerInterval = {"number", 50, 500},
        V49PredictionMs = {"number", 0, 250}, V49PredictionMaxLead = {"number", 0, 40},
        V49PredictVertical = {"boolean"}, V49TriggerConfirmMs = {"number", 0, 1000}
    }
    local targetKeys = {
        {key = "V5PickTargetKey", label = "PICK ORIGINAL TARGET", rage = false, direction = 0},
        {key = "V5NextTargetKey", label = "NEXT ORIGINAL TARGET", rage = false, direction = 1},
        {key = "V5PrevTargetKey", label = "PREVIOUS ORIGINAL TARGET", rage = false, direction = -1},
        {key = "V5PickRageKey", label = "PICK RAGE TARGET", rage = true, direction = 0},
        {key = "V5NextRageKey", label = "NEXT RAGE TARGET", rage = true, direction = 1},
        {key = "V5PrevRageKey", label = "PREVIOUS RAGE TARGET", rage = true, direction = -1}
    }
    local triggerBindings = {
        {name = "MouseButton2", label = "Right mouse", mouse = true},
        {name = "MouseButton1", label = "Left mouse", mouse = true},
        {name = "RightControl", label = "Right Control"},
        {name = "RightAlt", label = "Right Alt"},
        {name = "F1", label = "F1"}, {name = "F2", label = "F2"},
        {name = "F3", label = "F3"}, {name = "F4", label = "F4"},
        {name = "F5", label = "F5"}, {name = "F6", label = "F6"}, {name = "F7", label = "F7"}
    }

    local function enabled()
        return alive and ctx.Active() and ctx.Enabled()
    end

    local function finite(value)
        return type(value) == "number" and value == value and math.abs(value) ~= math.huge
    end

    local function number(value, fallback, low, high)
        return clamp(finite(value) and value or fallback, low, high)
    end

    local function notice(message)
        ctx.Record("V5 aim: " .. message)
        if ctx.Notify then ctx.Notify(message) end
    end

    local function redraw()
        if ctx.Refresh then ctx.Refresh() end
        if refresh then refresh() end
    end

    local function resetTrigger()
        local assistant = ctx.GetV49Aim and ctx.GetV49Aim()
        if assistant and assistant.ResetTrigger then assistant.ResetTrigger() end
    end

    local function releaseInput()
        if ctx.ReleaseInput then ctx.ReleaseInput() end
    end

    local function cleanToolName(value)
        if type(value) ~= "string" or #value < 1 or #value > 64 or value:find("[%c]") then return nil end
        if value:match("^%s*$") then return nil end
        return value
    end

    local function equippedTool()
        local character = me.Character
        return character and character:FindFirstChildOfClass("Tool") or nil
    end

    local function restoreProfile()
        local owner = profileOwner
        profileOwner = nil
        if not owner then return end
        for key, value in pairs(owner.applied) do
            -- A later manual or other-feature edit belongs to its author.
            if settings[key] == value then settings[key] = owner.previous[key] end
        end
        resetTrigger()
        redraw()
    end

    function api.Stop()
        settings.V5ToolProfiles, settings.V5TargetHotkeys = false, false
        restoreProfile()
        visibleCache = {}
        resetTrigger()
        releaseInput()
        if refresh then refresh() end
    end

    function api.Destroy()
        if not alive then return end
        api.Stop()
        alive = false
        for _, connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        connections, profiles, toolNames, toolSet = {}, {}, {}, {}
    end

    -- Initialize cleanup before UI constructors or event subscriptions can fail.
    if ctx.RegisterCleanup then ctx.RegisterCleanup(api.Destroy) end

    local function connect(signal, callback)
        local connection = signal:Connect(function(...)
            if not alive or not ctx.Active() then return end
            local ok, err = pcall(callback, ...)
            if not ok then api.Stop(); ctx.Record("V5 aim: " .. tostring(err), true) end
        end)
        connections[#connections + 1] = connection
        ctx.Track(connection)
        return connection
    end

    local function sanitizeValues(values)
        if type(values) ~= "table" then return nil, "profile values must be an object" end
        local result, count = {}, 0
        for key, rule in pairs(profileFields) do
            local value = values[key]
            if value ~= nil then
                if rule[1] == "number" then
                    if not finite(value) or value < rule[2] or value > rule[3] then return nil, "invalid " .. key end
                elseif rule[1] == "boolean" then
                    if type(value) ~= "boolean" then return nil, "invalid " .. key end
                elseif type(value) ~= "string" or not rule[value] then return nil, "invalid " .. key end
                result[key], count = value, count + 1
            end
        end
        if count == 0 then return nil, "no supported assistant parameters" end
        -- Unknown fields, including all combat switches, are deliberately omitted.
        return result
    end

    local function profileCount()
        local count = 0
        for _ in pairs(profiles) do count = count + 1 end
        return count
    end

    local function applyEquippedProfile()
        local tool = equippedTool()
        local name = tool and cleanToolName(tool.Name)
        local values = name and profiles[name]
        if not enabled() or not settings.V5ToolProfiles or not values then restoreProfile(); return end
        if profileOwner and profileOwner.tool == tool and profileOwner.character == me.Character
            and profileOwner.name == name and profileOwner.revision == profileRevision then return end
        restoreProfile()
        local previous, applied = {}, {}
        for key, value in pairs(values) do previous[key], applied[key], settings[key] = settings[key], value, value end
        profileOwner = {tool = tool, character = me.Character, name = name,
            revision = profileRevision, previous = previous, applied = applied}
        resetTrigger()
        redraw()
    end

    local function saveEquippedProfile()
        local tool = equippedTool()
        local name = tool and cleanToolName(tool.Name)
        if not name then notice("Equipa un Tool con un nombre valido (1-64 caracteres)."); return end
        if not profiles[name] and profileCount() >= 32 then notice("Limite: 32 perfiles de Tool."); return end
        local values, err = sanitizeValues(settings)
        if not values then notice("No se guardo el perfil: " .. err); return end
        profiles[name], selectedProfile = values, name
        profileRevision = profileRevision + 1
        applyEquippedProfile()
        redraw()
        notice("Perfil de parametros guardado: " .. name)
    end

    local function deleteProfile()
        local tool = equippedTool()
        local name = selectedProfile or (tool and tool.Name)
        if not name or not profiles[name] then notice("Selecciona un perfil guardado."); return end
        profiles[name], selectedProfile = nil, nil
        profileRevision = profileRevision + 1
        applyEquippedProfile()
        redraw()
        notice("Perfil eliminado: " .. name)
    end

    local function placeId()
        local value = ctx.GetPlaceId and ctx.GetPlaceId() or 0
        return tostring(finite(value) and math.max(0, math.floor(value)) or 0)
    end

    local function profilesFile()
        return "PrivateHub_V5_ToolProfiles_" .. placeId() .. ".json"
    end

    local function writeProfiles()
        if type(ctx.WriteText) ~= "function" or not ctx.HttpService then notice("Guardado JSON no disponible en este ejecutor."); return end
        local names, entries = {}, {}
        for name in pairs(profiles) do names[#names + 1] = name end
        table.sort(names)
        for _, name in ipairs(names) do entries[#entries + 1] = {tool = name, values = profiles[name]} end
        local ok, text = pcall(ctx.HttpService.JSONEncode, ctx.HttpService,
            {format = "PrivateHubToolAssist", version = 1, place = placeId(), profiles = entries})
        if not ok or type(text) ~= "string" or #text > 65536 then notice("No se pudo preparar el JSON de perfiles."); return end
        local written, result = pcall(ctx.WriteText, profilesFile(), text)
        if not written or result == false then notice("No se pudo escribir el JSON de perfiles."); return end
        notice("Perfiles guardados en " .. profilesFile())
    end

    local function readProfiles()
        if type(ctx.ReadText) ~= "function" or not ctx.HttpService then notice("Lectura JSON no disponible en este ejecutor."); return end
        local ok, text = pcall(ctx.ReadText, profilesFile())
        if not ok or type(text) ~= "string" or #text > 65536 then notice("JSON ausente, ilegible o mayor de 64 KiB."); return end
        local decoded, data = pcall(ctx.HttpService.JSONDecode, ctx.HttpService, text)
        if not decoded or type(data) ~= "table" or data.format ~= "PrivateHubToolAssist" or data.version ~= 1
            or data.place ~= placeId() or type(data.profiles) ~= "table" then
            notice("Formato, version o juego del JSON no validos."); return
        end
        local count = 0
        for key in pairs(data.profiles) do
            count = count + 1
            if count > 32 or not finite(key) or key % 1 ~= 0 or key < 1 or key > 32 then
                notice("El JSON admite hasta 32 perfiles en una lista."); return
            end
        end
        local loaded = {}
        for index = 1, count do
            local entry = data.profiles[index]
            local name = type(entry) == "table" and cleanToolName(entry.tool)
            local values, err
            if name then values, err = sanitizeValues(entry.values) end
            if not name or loaded[name] or not values then
                notice("Perfil JSON no valido: " .. tostring(err or "nombre/lista duplicada")); return
            end
            loaded[name] = values
        end
        settings.V5ToolProfiles = false
        restoreProfile()
        profiles, selectedProfile = loaded, nil
        profileRevision = profileRevision + 1
        redraw()
        notice("Perfiles cargados. USE TOOL PROFILES sigue desactivado; no se activa combate.")
    end

    local function liveCharacter(player)
        if not player or player == me or player.Parent ~= Players then return nil end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not character or not character.Parent or not humanoid or humanoid.Health <= 0 then return nil end
        return character
    end

    function api.SelectVisiblePart(player)
        if not enabled() then return nil end
        local character = liveCharacter(player)
        local camera = workspace.CurrentCamera
        if not character or not camera then return nil end
        local origin = camera.CFrame.Position
        local cached = visibleCache[player]
        if cached and cached.frame == frameNumber and cached.character == character and cached.camera == camera
            and cached.origin == origin and cached.part and cached.part.Parent
            and cached.position == cached.part.Position then return cached.part end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = me.Character and {camera, me.Character} or {camera}
        params.IgnoreWater = true
        -- Four named body parts at most; no recursive per-descendant scan.
        for _, name in ipairs({"Head", "UpperTorso", "Torso", "HumanoidRootPart"}) do
            local part = character:FindFirstChild(name)
            if part and part:IsA("BasePart") then
                local direction = part.Position - origin
                local ok, result = true, nil
                if direction.Magnitude > 0.01 then ok, result = pcall(workspace.Raycast, workspace, origin, direction, params) end
                if ok and (result == nil or (result.Instance and result.Instance:IsDescendantOf(character))) then
                    visibleCache[player] = {frame = frameNumber, character = character, camera = camera,
                        origin = origin, part = part, position = part.Position}
                    return part
                end
            end
        end
        visibleCache[player] = nil
        return nil
    end

    local function canUseInput()
        return enabled() and focused and (not ctx.WindowFocused or ctx.WindowFocused())
            and not UIS:GetFocusedTextBox() and (not ctx.MenuOpen or not ctx.MenuOpen())
            and (not ctx.CameraBusy or not ctx.CameraBusy())
            and (not ctx.InputAllowed or ctx.InputAllowed())
    end

    local function keyConflict(name, ownKey)
        if name == "None" then return false end
        if name == settings.MenuKey or name == settings.ManualKey or name == settings.CloseKey then return true end
        if settings.V49AimMode == "Hold" and name == settings.V49AimBinding then return true end
        if ctx.KeyReserved and ctx.KeyReserved(name, ownKey) then return true end
        for _, item in ipairs(targetKeys) do
            if item.key ~= ownKey and settings[item.key] == name then return true end
        end
        return ownKey ~= "V5TriggerBinding" and settings.V5TriggerBinding == name
    end

    local function triggerBinding()
        for _, item in ipairs(triggerBindings) do if item.name == settings.V5TriggerBinding then return item end end
        return nil
    end

    function api.CanTrigger()
        if not canUseInput() then return false end
        if settings.V5TriggerMode == "Toggle" then return true end
        if settings.V5TriggerMode ~= "Hold" then return false end
        local item = triggerBinding()
        if not item or keyConflict(item.name, "V5TriggerBinding") then return false end
        if item.mouse then
            if ctx.SyntheticMouseActive and ctx.SyntheticMouseActive(item.name) then return false end
            return UIS:IsMouseButtonPressed(Enum.UserInputType[item.name])
        end
        return UIS:IsKeyDown(Enum.KeyCode[item.name])
    end

    local function selectable(player, rage)
        local character = liveCharacter(player)
        if not character then return false end
        if rage then return true end
        if ctx.ValidTarget and not ctx.ValidTarget(player) then return false end
        local assistant = ctx.GetV49Aim and ctx.GetV49Aim()
        if assistant and assistant.IsIgnored and assistant.IsIgnored(player) then return false end
        local extras = ctx.GetExtras and ctx.GetExtras()
        if extras then
            local part = extras.AimPart(player)
            if not part or not extras.AllowsTarget(player, part) then return false end
        end
        return true
    end

    local function cursorTarget(rage)
        local camera = workspace.CurrentCamera
        if not camera then return nil end
        local point = UIS:GetMouseLocation()
        -- ScreenPointToRay uses the screen coordinates returned by UIS.
        local ray = camera:ScreenPointToRay(point.X, point.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = me.Character and {camera, me.Character} or {camera}
        params.IgnoreWater = true
        local result = workspace:Raycast(ray.Origin, ray.Direction * 5000, params)
        local object = result and result.Instance
        -- Bound ancestor work for accessory and nested-model hits.
        for _ = 1, 16 do
            if not object or object == workspace then return nil end
            if object:IsA("Model") then
                local player = Players:GetPlayerFromCharacter(object)
                if player then return selectable(player, rage) and player or nil end
            end
            object = object.Parent
        end
        return nil
    end

    local function cycleTarget(rage, direction)
        local list = {}
        for _, player in ipairs(Players:GetPlayers()) do
            if selectable(player, rage) then list[#list + 1] = player end
        end
        table.sort(list, function(a, b)
            local left, right = a.Name:lower(), b.Name:lower()
            if left == right then return a.UserId < b.UserId end
            return left < right
        end)
        if #list == 0 then return nil end
        local current
        if rage then current = ctx.GetRageTarget() else current = ctx.GetSelectedTarget() end
        local index
        for position, player in ipairs(list) do if player == current then index = position; break end end
        if not index then return direction > 0 and list[1] or list[#list] end
        return list[(index - 1 + direction) % #list + 1]
    end

    local function selectTarget(item)
        local player
        if item.direction == 0 then player = cursorTarget(item.rage)
        else player = cycleTarget(item.rage, item.direction) end
        if not player then notice("No hay un jugador valido para ese selector."); return end
        if item.rage then ctx.SetRageTarget(player, "PLAYER") else ctx.SetOriginalTarget(player) end
        resetTrigger()
    end

    function api.RageParameters()
        if not settings.V5RageConfig then return {distance = 2.5, clickDelay = 0.045, startWindow = 3} end
        return {
            distance = number(settings.V5RageDistance, 2.5, 1, 6),
            clickDelay = number(settings.V5RageClickDelay, 45, 0, 500) / 1000,
            startWindow = number(settings.V5RageStartWindow, 3, 0.5, 5)
        }
    end

    local function configurationSignature()
        local parameters = api.RageParameters()
        return table.concat({settings.V5RageConfig and "1" or "0", tostring(parameters.distance),
            tostring(parameters.clickDelay), tostring(parameters.startWindow),
            settings.V5RageToolFilter and "1" or "0", table.concat(toolNames, "\n")}, "|")
    end

    function api.RageRevision()
        local signature = configurationSignature()
        if signature ~= rageSignature then rageSignature, rageRevision = signature, rageRevision + 1 end
        return rageRevision
    end

    function api.RageToolAllowed()
        local tool = equippedTool()
        if not alive then return false, "modulo cerrado", tool end
        if not settings.V5RageToolFilter then return true, nil, tool end
        if not tool then return false, "equipa un Tool de la lista permitida", nil end
        if tool.Enabled == false then return false, "Tool equipado deshabilitado", tool end
        if not toolSet[tool.Name] then return false, "Tool no permitido: " .. tostring(tool.Name), tool end
        return true, nil, tool
    end

    local function changedRage()
        api.RageRevision()
        if ctx.ResetRagebot then ctx.ResetRagebot() end
        releaseInput()
        if refresh then refresh() end
    end

    local function setToolList(value)
        if type(value) ~= "string" or #value > 1024 then notice("Lista de Tool demasiado larga (max. 1024 caracteres)."); return false end
        local names, set = {}, {}
        for token in value:gmatch("[^,]+") do
            local name = token:match("^%s*(.-)%s*$")
            if name ~= "" then
                if not cleanToolName(name) or #names >= 16 then notice("Usa hasta 16 nombres exactos, de 1-64 caracteres."); return false end
                if not set[name] then set[name], names[#names + 1] = true, name end
            end
        end
        table.sort(names)
        toolNames, toolSet = names, set
        if toolBox then toolBox.Text = table.concat(toolNames, ", ") end
        changedRage()
        return true
    end

    local function toggle(key, label, onChange, activeFeature)
        controls[key] = ctx.Button(label, function()
            if activeFeature and not settings[key] and not enabled() then notice("Sal del modo seguro para activar " .. label); return end
            settings[key] = not settings[key]
            if onChange then onChange() end
            redraw()
        end)
    end

    refresh = function()
        if not alive then return end
        for key, label in pairs({V5ToolProfiles = "USE TOOL PROFILES", V5TargetHotkeys = "TARGET HOTKEYS",
            V5RageConfig = "CUSTOM RAGE PARAMETERS", V5RageToolFilter = "RAGE TOOL ALLOWLIST"}) do
            if controls[key] then controls[key].Text = label .. (settings[key] and " : ON" or " : OFF") end
        end
        if controls.profile then controls.profile.Text = "SAVED TOOL PROFILE: " .. (selectedProfile or "NONE") end
        if profileLabel then
            local tool = equippedTool()
            profileLabel.Text = "Equipped: " .. (tool and tool.Name or "NONE") .. " | Saved: " .. profileCount()
                .. "\nApplied: " .. (profileOwner and profileOwner.name or "NONE")
        end
        for _, item in ipairs(targetKeys) do
            local button = controls[item.key]
            if button then button.Text = item.label .. ": " .. tostring(settings[item.key])
                .. (keyConflict(settings[item.key], item.key) and " (CONFLICT)" or "") end
        end
        if controls.triggerMode then controls.triggerMode.Text = "TRIGGER ACTIVATION: " .. tostring(settings.V5TriggerMode):upper() end
        if controls.triggerBinding then
            local binding = triggerBinding()
            controls.triggerBinding.Text = "TRIGGER HOLD KEY: " .. (binding and binding.label or "INVALID")
                .. (binding and keyConflict(binding.name, "V5TriggerBinding") and " (CONFLICT)" or "")
        end
    end

    ctx.SetPage("Main")
    ctx.SetPage("AIM")
    ctx.Info("V5 TOOL ASSISTANT PROFILES", 28)
    toggle("V5ToolProfiles", "USE TOOL PROFILES", applyEquippedProfile, true)
    ctx.Button("SAVE EQUIPPED TOOL PROFILE", saveEquippedProfile)
    controls.profile = ctx.Dropdown("SAVED TOOL PROFILE", function()
        local choices = {}
        for name in pairs(profiles) do choices[#choices + 1] = {label = name, name = name} end
        table.sort(choices, function(a, b) return a.name < b.name end)
        if #choices == 0 then choices[1] = {label = "No saved profiles"} end
        return choices
    end, function(option) if option.name and profiles[option.name] then selectedProfile = option.name; refresh() end end)
    ctx.Button("DELETE SELECTED TOOL PROFILE", deleteProfile)
    ctx.Button("WRITE TOOL PROFILES JSON", writeProfiles)
    ctx.Button("LOAD TOOL PROFILES JSON", readProfiles)
    profileLabel = ctx.Info("", 52)
    ctx.Info("Saves aim FOV, response, Hit Part/Chance, Team/Wall checks and prediction/trigger parameters by exact Tool name. It never saves combat ON/OFF switches. Unequipping or stopping restores values still owned by the profile; later manual edits are preserved. JSON loading leaves profile use OFF.", 112)
    ctx.Info("HIT PART: Visible is available in the existing selector. It checks Head, UpperTorso, Torso and root in that order; if none is visible, aim has no part.", 68)

    ctx.Info("V5 INDEPENDENT TARGET HOTKEYS", 28)
    toggle("V5TargetHotkeys", "TARGET HOTKEYS", nil, true)
    for _, item in ipairs(targetKeys) do
        local definition = item
        controls[item.key] = ctx.Dropdown(item.label, function()
            local choices = {{label = "Unassigned", name = "None"}}
            for index = 1, 7 do choices[#choices + 1] = {label = "F" .. index, name = "F" .. index} end
            return choices
        end, function(option)
            local name = option.name
            if type(name) ~= "string" or (name ~= "None" and not name:match("^F[1-7]$")) then return end
            if keyConflict(name, definition.key) then notice("Esa tecla ya pertenece a otro control. Elige otra o desasigna la anterior."); return end
            settings[definition.key] = name
            refresh()
        end)
    end
    ctx.Info("Pick uses the player under the mouse cursor. Next/previous cycles live players by name. Original selection respects aim filters/ignores; Rage selection keeps its own rules. These keys do not turn on Aimbot or Ragebot.", 92)

    ctx.SetPage("LEGIT")
    ctx.Info("V5 TRIGGER ACTIVATION", 28)
    controls.triggerMode = ctx.Button("TRIGGER ACTIVATION", function()
        settings.V5TriggerMode = settings.V5TriggerMode == "Hold" and "Toggle" or "Hold"
        resetTrigger(); releaseInput(); refresh()
    end)
    controls.triggerBinding = ctx.Dropdown("TRIGGER HOLD KEY", function()
        local choices = {}
        for _, item in ipairs(triggerBindings) do choices[#choices + 1] = {label = item.label, name = item.name} end
        return choices
    end, function(option)
        local valid
        for _, item in ipairs(triggerBindings) do if item.name == option.name then valid = item; break end end
        if not valid then return end
        if keyConflict(valid.name, "V5TriggerBinding") then notice("Esa tecla ya pertenece a otro control."); return end
        settings.V5TriggerBinding = valid.name
        resetTrigger(); releaseInput(); refresh()
    end)
    ctx.Info("The existing Triggerbot switch remains the master switch. Hold adds a physical input requirement; release, typing or loss of focus restarts confirmation. Known mouse events sent by this hub cannot satisfy Hold.", 88)

    ctx.SetPage("RAGE")
    ctx.Info("V5 RAGE PARAMETERS", 28)
    toggle("V5RageConfig", "CUSTOM RAGE PARAMETERS", changedRage, false)
    ctx.Slider("V5RageDistance", "Distance behind target", 1, 6, 0.25, " studs")
    ctx.Slider("V5RageClickDelay", "Delay between position and click", 0, 500, 5, " ms")
    ctx.Slider("V5RageStartWindow", "Wait for a valid start", 0.5, 5, 0.25, " s")
    toggle("V5RageToolFilter", "RAGE TOOL ALLOWLIST", changedRage, false)
    if ctx.TextInput then
        toolBox = ctx.TextInput("Exact allowed Tool names, separated by commas", "", function(value)
            if not setToolList(value) and toolBox then toolBox.Text = table.concat(toolNames, ", ") end
        end)
    end
    ctx.Button("ADD EQUIPPED TOOL TO RAGE LIST", function()
        local tool = equippedTool()
        if not tool or not cleanToolName(tool.Name) or tool.Name:find(",", 1, true) then
            notice("Equipa un Tool con nombre valido, sin comas."); return
        end
        if toolSet[tool.Name] then return end
        local names = {}
        for _, name in ipairs(toolNames) do names[#names + 1] = name end
        names[#names + 1] = tool.Name
        setToolList(table.concat(names, ", "))
    end)
    ctx.Button("CLEAR RAGE TOOL LIST", function() setToolList("") end)
    ctx.Info("Custom OFF uses the original 2.5 studs, 45 ms and 3 s. An enabled empty allowlist blocks Ragebot. Matching is exact and case-sensitive. Config/target/tool changes cancel an in-flight attempt; equip the weapon yourself.", 92)

    connect(UIS.InputBegan, function(input, processed)
        if processed or not settings.V5TargetHotkeys or not canUseInput() then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local name = input.KeyCode.Name
        for _, item in ipairs(targetKeys) do
            if settings[item.key] == name and not keyConflict(name, item.key) then selectTarget(item); return end
        end
    end)
    connect(UIS.WindowFocusReleased, function() focused = false; resetTrigger(); releaseInput() end)
    connect(UIS.WindowFocused, function() focused = true end)
    connect(me.CharacterRemoving, function() restoreProfile(); visibleCache = {}; resetTrigger(); releaseInput() end)
    connect(Players.PlayerRemoving, function(player) visibleCache[player] = nil end)
    connect(RunService.Heartbeat, function(dt)
        frameNumber = frameNumber + 1
        visibleCache = {}
        applyEquippedProfile()
        local previousRevision = rageRevision
        api.RageRevision()
        if previousRevision ~= rageRevision and ctx.ResetRagebot then ctx.ResetRagebot() end
        uiElapsed = uiElapsed + number(dt, 0, 0, 1)
        if uiElapsed >= 0.25 then uiElapsed = 0; refresh() end
    end)
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    api.RageRevision()
    refresh()
    return api
end

)(ctx)
-- END V5 aim_extension.lua

-- BEGIN V5 motion_extension.lua
v48.v5.motion = (
-- V5 client movement. Conservative geometry checks; no remotes or extra actuator.
function(ctx)
    local api = {}
    local UIS, RunService, player, settings = ctx.UIS, ctx.RunService, ctx.Player, ctx.Settings
    local alive, focused, generation = true, true, 0
    local flags = {Vault=false, WallRun=false, JumpAssist=false}
    local controls, connections = {}, {}
    local action, status, refresh, vaultKeyInput, wallKeyInput
    local held = {vault=false, wall=false, space=false}
    local jump = {spent=true, wasGround=nil, sawAir=false}
    local wallAirUsed, lastVault, lastWall = false, -10, -10
    local defaults = {
        V5VaultKey="R", V5VaultMaxHeight=3, V5VaultReach=7, V5VaultSpeed=20,
        V5WallRunKey="G", V5WallRunSpeed=32, V5WallRunDuration=0.85,
        V5WallRunDistance=3.25, V5WallRunFallSpeed=4,
        V5WallRunSide="Auto", V5WallRunDirection="Forward",
        V5JumpBuffer=0.14, V5CoyoteTime=0.10
    }
    for key,value in pairs(defaults) do if settings[key]==nil then settings[key]=value end end
    local legacyConflicts = {Dash=true,Slide=true,WallJump=true,AutoStrafe=true,Sprint=true,
        LowGravity=true,DoubleJump=true,InfiniteJumps=true,Fly=true}
    local jumpConflicts = {DoubleJump=true,InfiniteJumps=true,WallJump=true}
    local oldKeys = {Q=true,E=true,C=true,T=true,F=true,V=true,W=true,A=true,S=true,D=true,
        Space=true,LeftControl=true,RightControl=true,LeftAlt=true,RightAlt=true,
        LeftShift=true,RightShift=true,Escape=true,Tab=true,Return=true,Unknown=true}

    local function finite(value)
        return type(value)=="number" and value==value and math.abs(value)<math.huge
    end
    local function finiteVector(value)
        return typeof(value)=="Vector3" and finite(value.X) and finite(value.Y) and finite(value.Z)
    end
    local function number(key, low, high)
        local value=tonumber(settings[key])
        if not finite(value) then value=defaults[key] end
        return math.max(low,math.min(high,value))
    end
    local function enabled()
        return alive and ctx.Active() and ctx.Enabled()
    end
    local function inputAvailable()
        return enabled() and focused and (not ctx.WindowFocused or ctx.WindowFocused())
            and not UIS:GetFocusedTextBox() and not (ctx.MenuOpen and ctx.MenuOpen())
            and not (ctx.CameraBusy and ctx.CameraBusy()) and not settings.Fly
            and (not ctx.InputAllowed or ctx.InputAllowed())
    end
    local function notice(message, isError)
        if status and status.Parent then status.Text=tostring(message) end
        ctx.Record("V5 movimiento: "..tostring(message),isError)
        if ctx.Notify then ctx.Notify(tostring(message)) end
    end
    local function characterParts()
        local character=player.Character
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if not character or not character.Parent or not humanoid or humanoid.Health<=0
            or not root or not root:IsA("BasePart") or root.Anchored or humanoid.Sit
            or humanoid.PlatformStand or not finiteVector(root.Position)
            or not finiteVector(root.AssemblyLinearVelocity) then return nil end
        return character,humanoid,root
    end
    local function hubReserved(name, ownSetting)
        return name==settings.MenuKey or name==settings.ManualKey or name==settings.CloseKey
            or (ctx.KeyReserved and ctx.KeyReserved(name,ownSetting))
    end
    local function reserved(name, ownSetting)
        return oldKeys[name] or hubReserved(name,ownSetting)
    end
    local function validKey(value, other, ownSetting)
        local name=tostring(value or ""):gsub("%s+",""):upper()
        local functionNumber=tonumber(name:match("^F(%d+)$"))
        if not name:match("^[A-Z]$") and not (functionNumber and functionNumber>=1 and functionNumber<=12) then
            return nil,"Usa una letra libre o F1-F12."
        end
        if reserved(name,ownSetting) or name==other then return nil,"La tecla ya pertenece a otro control del hub." end
        local ok,key=pcall(function() return Enum.KeyCode[name] end)
        if not ok or not key or key==Enum.KeyCode.Unknown then return nil,"Tecla no disponible." end
        return name
    end
    local function own(entry, object, property, value)
        if not entry then entry={object=object,property=property,original=object[property]}
        elseif object[property]~=entry.last then entry.original=object[property] end
        object[property]=value
        entry.last=object[property]
        return entry
    end
    local function restore(entry)
        if not entry then return end
        pcall(function()
            if entry.object.Parent and entry.object[entry.property]==entry.last then
                entry.object[entry.property]=entry.original
            end
        end)
    end
    local function resetJump()
        jump={spent=true,wasGround=nil,sawAir=false}
    end
    local function stopAction(reason, report)
        local current=action
        action=nil
        if not current then return end
        restore(current.speedEntry)
        restore(current.rotateEntry)
        -- Never restore a stale CFrame or velocity over a later game/server update.
        if ctx.ReleaseMotion then ctx.ReleaseMotion(current.owner) end
        resetJump()
        if report then notice(current.kind..": "..tostring(reason or "terminado")..".") end
    end
    local function cancelTransient(reason)
        stopAction(reason,false)
        held.vault,held.wall,held.space=false,false,false
        resetJump()
    end
    local function teardown()
        if not alive then return end
        cancelTransient("cleanup")
        alive=false
        for _,connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        connections={}
    end
    -- Register before building controls, including rollback for partial initialization.
    if ctx.RegisterCleanup then ctx.RegisterCleanup(teardown) end
    local function connect(signal, callback)
        local connection=signal:Connect(function(...)
            if not alive or not ctx.Active() then return end
            local ok,err=pcall(callback,...)
            if not ok then
                cancelTransient("error")
                for key in pairs(flags) do flags[key]=false end
                if refresh then refresh() end
                notice("Las maniobras V5 se han detenido: "..tostring(err),true)
            end
        end)
        connections[#connections+1]=connection
        ctx.Track(connection)
    end
    local function disableV49(key)
        local previous=ctx.GetV49Motion and ctx.GetV49Motion()
        if previous and previous.SetEnabled then previous.SetEnabled(key,false) end
    end
    local function disableConflicts(key)
        if key=="JumpAssist" then
            for name in pairs(jumpConflicts) do if ctx.SetLegacyMovement then ctx.SetLegacyMovement(name,false) end end
            disableV49("BunnyHop")
        else
            for name in pairs(legacyConflicts) do
                if name~="Fly" and ctx.SetLegacyMovement then ctx.SetLegacyMovement(name,false) end
            end
            if ctx.StopFly then ctx.StopFly() end
            disableV49("BunnyHop");disableV49("Crouch");disableV49("AutoSprint")
        end
    end
    function api.SetEnabled(key, value)
        if flags[key]==nil or not alive then return false end
        value=value==true
        if flags[key]==value then return true end
        if value then
            if not enabled() then notice("Desactiva SAFE MODE y TEST MODE primero.");return false end
            if ctx.CameraBusy and ctx.CameraBusy() then notice("Restaura la camara antes de activar movimiento.");return false end
            if key=="Vault" or key=="WallRun" then
                local setting=key=="Vault" and "V5VaultKey" or "V5WallRunKey"
                local other=key=="Vault" and settings.V5WallRunKey or settings.V5VaultKey
                local name,reason=validKey(settings[setting],other,setting)
                if not name then notice(reason);return false end
                settings[setting]=name
            elseif hubReserved("Space") then
                notice("Space esta asignado a otro control del hub.");return false
            end
            disableConflicts(key)
        end
        cancelTransient("cambio de modo")
        flags[key]=value
        if refresh then refresh() end
        return true
    end
    function api.GetEnabled(key) return flags[key]==true end
    function api.GetActive() return action and action.kind or "Idle" end
    function api.BlockLegacyJump() return alive and flags.JumpAssist end
    function api.OnLegacyMovement(key, value)
        if not value then return end
        if legacyConflicts[key] then
            cancelTransient("control antiguo")
            flags.Vault,flags.WallRun=false,false
        end
        if jumpConflicts[key] then flags.JumpAssist=false;resetJump() end
        if refresh then refresh() end
    end
    function api.OnV49Movement(key, value)
        if not value then return end
        if key=="BunnyHop" or key=="Crouch" or key=="AutoSprint" then
            cancelTransient("control V4.9")
            flags.Vault,flags.WallRun=false,false
        end
        if key=="BunnyHop" then flags.JumpAssist=false;resetJump() end
        if refresh then refresh() end
    end
    function api.CancelTransient(reason) cancelTransient(reason) end
    function api.BeginCamera() cancelTransient("camara") end

    local function rayParams(character, root)
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={character}
        if workspace.CurrentCamera then params.FilterDescendantsInstances={character,workspace.CurrentCamera} end
        params.RespectCanCollide=true
        if type(root.CollisionGroup)=="string" then params.CollisionGroup=root.CollisionGroup end
        return params
    end
    local function ray(origin, direction, params)
        local ok,hit=pcall(function() return workspace:Raycast(origin,direction,params) end)
        if not ok then return nil,false end
        if hit and (not finiteVector(hit.Position) or not finiteVector(hit.Normal)) then return nil,false end
        return hit,true
    end
    local function bodyBox(character, root)
        local ok,frame,size=pcall(function() return character:GetBoundingBox() end)
        if not ok or typeof(frame)~="CFrame" or not finiteVector(frame.Position) or not finiteVector(size)
            or size.X<=0 or size.Y<=0 or size.Z<=0 or size.X>12 or size.Y>16 or size.Z>12 then return nil end
        local params=OverlapParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={character}
        params.RespectCanCollide=true
        params.MaxParts=100
        if type(root.CollisionGroup)=="string" then params.CollisionGroup=root.CollisionGroup end
        return {relative=root.CFrame:ToObjectSpace(frame),rayParams=rayParams(character,root),
            size=Vector3.new(math.max(0.5,size.X-0.1),math.max(0.5,size.Y-0.1),math.max(0.5,size.Z-0.1)),
            feetOffset=root.Position.Y-(frame.Position.Y-size.Y/2),params=params}
    end
    local function clearBox(character, box, frame)
        local ok,parts=pcall(function() return workspace:GetPartBoundsInBox(frame*box.relative,box.size,box.params) end)
        if not ok or type(parts)~="table" then return false end
        for _,part in ipairs(parts) do
            if part:IsA("BasePart") and part.CanCollide and not part:IsDescendantOf(character) then return false end
        end
        return true
    end
    local function clearSegment(character, box, start, finish)
        local distance=(finish.Position-start.Position).Magnitude
        if not finite(distance) or distance>15 then return false end
        if distance>0.0001 then
            -- A swept box also queries Terrain and narrow geometry between samples.
            -- Bounds checks below cover initial overlaps, which Blockcast omits.
            local ok,hit=pcall(function()
                return workspace:Blockcast(start*box.relative,box.size,finish.Position-start.Position,box.rayParams)
            end)
            if not ok or hit then return false end
        end
        if not clearBox(character,box,start) then return false end
        local steps=math.max(1,math.ceil(distance/0.3))
        for index=1,steps do
            if not clearBox(character,box,start:Lerp(finish,index/steps)) then return false end
        end
        return true
    end
    local function forward(humanoid, root)
        local move=humanoid.MoveDirection
        if not finiteVector(move) or move.Magnitude<0.05 then
            local camera=workspace.CurrentCamera
            move=camera and camera.CFrame.LookVector or root.CFrame.LookVector
        end
        move=Vector3.new(move.X,0,move.Z)
        if move.Magnitude<0.01 then return nil end
        return move.Unit
    end
    local function supported(position, direction, height, params)
        local right=Vector3.new(-direction.Z,0,direction.X)
        for _,offset in ipairs({Vector3.zero,direction*0.65,-direction*0.65,right*0.65,-right*0.65}) do
            local hit=ray(position+offset+Vector3.new(0,0.5,0),Vector3.new(0,-1.2,0),params)
            if not hit or hit.Normal.Y<0.7 or math.abs(hit.Position.Y-height)>0.3 then return false end
        end
        return true
    end
    local function planVault(character, humanoid, root)
        if humanoid.FloorMaterial==Enum.Material.Air or root.AssemblyLinearVelocity.Y>3 then
            return nil,"Vault requiere estar en el suelo."
        end
        local direction=forward(humanoid,root)
        local box=bodyBox(character,root)
        if not direction or not box or box.feetOffset<0.5 or box.feetOffset>9 then
            return nil,"No se puede comprobar el volumen del personaje."
        end
        local params=rayParams(character,root)
        local feet=root.Position-Vector3.new(0,box.feetOffset,0)
        local reach=number("V5VaultReach",4,9)
        local maxHeight=number("V5VaultMaxHeight",1,4)
        local front,queried=ray(feet+Vector3.new(0,0.65,0),direction*math.min(reach-1,5),params)
        if not queried then return nil,"La consulta de superficies no esta disponible." end
        if not front or math.abs(front.Normal.Y)>0.35 then return nil,"No hay un obstaculo bajo delante." end
        local frontDistance=(front.Position-feet):Dot(direction)
        if frontDistance<0.25 then return nil,"Deja algo de espacio frente al obstaculo." end
        local topOrigin=feet+direction*(frontDistance+0.25)+Vector3.new(0,maxHeight+0.6,0)
        local top=ray(topOrigin,Vector3.new(0,-maxHeight-1.2,0),params)
        if not top or top.Normal.Y<0.7 or top.Instance~=front.Instance then
            return nil,"No se ha encontrado una parte superior estable."
        end
        local height=top.Position.Y-feet.Y
        if height<0.45 or height>maxHeight then return nil,"El obstaculo supera el rango de altura de Vault." end
        local rotation=root.CFrame.Rotation
        local highY=top.Position.Y+box.feetOffset+0.25
        local lift=CFrame.new(Vector3.new(root.Position.X,highY,root.Position.Z))*rotation
        local destination
        local distance=frontDistance+0.75
        while distance<=reach do
            local horizontal=feet+direction*distance
            local floor=ray(Vector3.new(horizontal.X,top.Position.Y+0.6,horizontal.Z),
                Vector3.new(0,-height-4,0),params)
            if floor and floor.Normal.Y>=0.7 and floor.Instance~=front.Instance
                and floor.Position.Y<=feet.Y+0.75 and floor.Position.Y>=feet.Y-2.5
                and supported(floor.Position,direction,floor.Position.Y,params) then
                local frame=CFrame.new(floor.Position+Vector3.new(0,box.feetOffset+0.1,0))*rotation
                if clearBox(character,box,frame) then destination=frame;break end
            end
            distance=distance+0.4
        end
        if not destination then return nil,"No hay una zona de aterrizaje libre dentro del alcance." end
        local across=CFrame.new(Vector3.new(destination.Position.X,highY,destination.Position.Z))*rotation
        local points={root.CFrame,lift,across,destination}
        local total=0
        for index=2,#points do
            if not clearSegment(character,box,points[index-1],points[index]) then
                return nil,"La ruta tiene poco espacio o no se puede comprobar."
            end
            total=total+(points[index].Position-points[index-1].Position).Magnitude
        end
        if total>22 then return nil,"La ruta excede el limite de Vault." end
        return {points=points,box=box,total=total,params=params}
    end
    local function claim(kind, character, humanoid, root)
        if action then return nil end
        local owner="V5:"..kind
        if not ctx.BeginMotion or not ctx.BeginMotion(owner) then return nil end
        local current={kind=kind,owner=owner,character=character,humanoid=humanoid,root=root,
            generation=generation,start=os.clock(),lastPosition=root.Position}
        action=current
        resetJump()
        return current
    end
    local function startVault()
        if not flags.Vault or not inputAvailable() or action or os.clock()-lastVault<0.65 then return end
        local character,humanoid,root=characterParts()
        if not root then return end
        lastVault=os.clock()
        local plan,reason=planVault(character,humanoid,root)
        if not plan then notice(reason);return end
        local current=claim("Vault",character,humanoid,root)
        if not current then notice("Otro controlador esta utilizando el movimiento.");return end
        current.plan,current.segment,current.progress=plan,2,0
        current.speed=number("V5VaultSpeed",10,40)
        current.timeout=math.min(2.5,plan.total/current.speed+0.5)
        current.speedEntry=own(nil,humanoid,"WalkSpeed",0)
        current.rotateEntry=own(nil,humanoid,"AutoRotate",false)
    end
    local function stepVault(current, dt)
        if os.clock()-current.start>current.timeout then stopAction("tiempo agotado",true);return end
        if (current.root.Position-current.lastPosition).Magnitude>1.5 then
            stopAction("posicion corregida por otro controlador",true);return
        end
        local remaining=current.speed*math.min(dt,0.1)
        local target=current.root.CFrame
        while remaining>0.0001 and current.segment<=#current.plan.points do
            local first=current.plan.points[current.segment-1]
            local last=current.plan.points[current.segment]
            local length=(last.Position-first.Position).Magnitude
            local advance=math.min(remaining,math.max(0,length-current.progress))
            current.progress=current.progress+advance
            remaining=remaining-advance
            target=length>0.001 and first:Lerp(last,current.progress/length) or last
            if current.progress>=length-0.0001 then current.segment=current.segment+1;current.progress=0
            else break end
        end
        if not clearSegment(current.character,current.plan.box,current.root.CFrame,target) then
            stopAction("ruta bloqueada durante el movimiento",true);return
        end
        current.root.CFrame=target
        current.root.AssemblyLinearVelocity=Vector3.zero
        current.root.AssemblyAngularVelocity=Vector3.zero
        current.lastPosition=current.root.Position
        if current.segment>#current.plan.points then stopAction("recorrido local completado; el servidor puede corregirlo",true) end
    end

    local function findWall(character, humanoid, root)
        local direction=forward(humanoid,root)
        if not direction then return nil end
        local right=Vector3.new(-direction.Z,0,direction.X)
        local params=rayParams(character,root)
        local selected
        for _,side in ipairs({-1,1}) do
            local sideName=side<0 and "Left" or "Right"
            if settings.V5WallRunSide=="Auto" or settings.V5WallRunSide==sideName then
                local hit=ray(root.Position,right*side*number("V5WallRunDistance",2,4.5),params)
                if hit and math.abs(hit.Normal.Y)<0.2 then
                    local normal=Vector3.new(hit.Normal.X,0,hit.Normal.Z)
                    local distance=(hit.Position-root.Position).Magnitude
                    if normal.Magnitude>0.9 and distance>=0.25 and (not selected or distance<selected.distance) then
                        local tangent=Vector3.new(-normal.Z,0,normal.X).Unit
                        if tangent:Dot(direction)<0 then tangent=-tangent end
                        if settings.V5WallRunDirection=="Backward" then tangent=-tangent end
                        selected={normal=normal.Unit,tangent=tangent,distance=distance,params=params}
                    end
                end
            end
        end
        return selected
    end
    local function startWallRun()
        if not flags.WallRun or not inputAvailable() or action or wallAirUsed or os.clock()-lastWall<0.5 then return end
        local character,humanoid,root=characterParts()
        if not root then return end
        if humanoid.FloorMaterial~=Enum.Material.Air then notice("Salta junto a una pared lateral antes de mantener Wall Run.");return end
        local wall=findWall(character,humanoid,root)
        if not wall then notice("No hay una pared lateral valida dentro del alcance.");return end
        local current=claim("WallRun",character,humanoid,root)
        if not current then return end
        current.wall=wall
        current.speed=number("V5WallRunSpeed",16,60)
        current.duration=number("V5WallRunDuration",0.2,1.5)
        current.fall=number("V5WallRunFallSpeed",0,14)
        current.travel=0
        wallAirUsed,lastWall=true,os.clock()
    end
    local function stepWallRun(current, dt)
        local key=settings.V5WallRunKey
        if not held.wall or reserved(key,"V5WallRunKey") or not UIS:IsKeyDown(Enum.KeyCode[key]) then stopAction("tecla liberada",false);return end
        if current.humanoid.FloorMaterial~=Enum.Material.Air then stopAction("suelo alcanzado",false);return end
        if os.clock()-current.start>=current.duration then stopAction("duracion maxima alcanzada",true);return end
        local displacement=(current.root.Position-current.lastPosition).Magnitude
        if displacement>math.max(5,current.speed*dt*2+1) then stopAction("posicion modificada",true);return end
        current.travel=current.travel+displacement
        if current.travel>current.speed*current.duration+3 then stopAction("distancia maxima alcanzada",true);return end
        local wall=current.wall
        local hit=ray(current.root.Position,-wall.normal*number("V5WallRunDistance",2,4.5),wall.params)
        if not hit or math.abs(hit.Normal.Y)>=0.2 or hit.Normal:Dot(wall.normal)<0.8 then
            stopAction("pared perdida",false);return
        end
        local normal=Vector3.new(hit.Normal.X,0,hit.Normal.Z).Unit
        local tangent=Vector3.new(-normal.Z,0,normal.X).Unit
        if tangent:Dot(wall.tangent)<0 then tangent=-tangent end
        -- Probe the front at torso and head height before maintaining lateral speed.
        local probe=tangent*math.max(1.5,current.speed*math.min(dt,0.1)+0.75)
        for _,height in ipairs({-1,0,1.5}) do
            local block,queried=ray(current.root.Position+Vector3.new(0,height,0),probe,wall.params)
            if not queried or block then stopAction("obstaculo frontal",false);return end
        end
        wall.normal,wall.tangent=normal,tangent
        current.root.AssemblyLinearVelocity=tangent*current.speed-normal*1.5-Vector3.new(0,current.fall,0)
        current.lastPosition=current.root.Position
    end

    local function updateJump(humanoid, root, now)
        local physicalGround=humanoid.FloorMaterial~=Enum.Material.Air
        local state=humanoid:GetState()
        local rising=root.AssemblyLinearVelocity.Y>2
        local stable=physicalGround and state~=Enum.HumanoidStateType.Jumping and not rising
        if jump.wasGround==nil then
            jump.wasGround=stable
            jump.spent=not stable
            jump.sawAir=not physicalGround
        end
        if not physicalGround then
            jump.wasGround=false
            jump.sawAir=true
            if state==Enum.HumanoidStateType.Jumping or rising then jump.spent=true end
        elseif stable then
            if not jump.wasGround and jump.sawAir then jump.spent=false;jump.sawAir=false end
            jump.wasGround=true
            if not jump.spent then jump.lastGroundAt=now end
        elseif state==Enum.HumanoidStateType.Jumping or rising then
            jump.spent=true
        end
        return stable,physicalGround
    end
    local function requestJump(humanoid, root, coyote)
        local permitted=true
        pcall(function() permitted=humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping) end)
        local speed
        if humanoid.UseJumpPower then speed=tonumber(humanoid.JumpPower)
        else
            local height,gravity=tonumber(humanoid.JumpHeight),tonumber(workspace.Gravity)
            if finite(height) and finite(gravity) and height>=0 and gravity>=0 then speed=math.sqrt(2*gravity*height) end
        end
        jump.pendingAt=nil
        jump.spent=true
        if not permitted or not finite(speed) or speed<=0 or speed>120 then return false end
        -- A coyote impulse consumes the same ground credit. It is never additive.
        if coyote then
            local velocity=root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity=Vector3.new(velocity.X,speed,velocity.Z)
        end
        humanoid.Jump=true
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        return true
    end
    local function onSpace()
        if not flags.JumpAssist or action or held.space or not inputAvailable() or hubReserved("Space") then return end
        held.space=true
        local _,humanoid,root=characterParts()
        if not root then return end
        local now=os.clock()
        local stable,physicalGround=updateJump(humanoid,root,now)
        if stable then
            -- The normal character controller handles a ground press. Reserve it
            -- immediately so leaving the floor cannot grant a second coyote jump.
            jump.spent=true;jump.pendingAt=nil
            return
        end
        if not physicalGround and not jump.spent and jump.lastGroundAt
            and now-jump.lastGroundAt<=number("V5CoyoteTime",0,0.25) then
            requestJump(humanoid,root,true)
        else jump.pendingAt=now end
    end
    local function stepJump(humanoid, root)
        if not flags.JumpAssist or action or hubReserved("Space") then resetJump();return end
        local now=os.clock()
        local stable=updateJump(humanoid,root,now)
        if jump.pendingAt then
            if now-jump.pendingAt>number("V5JumpBuffer",0,0.25) then jump.pendingAt=nil
            elseif stable and not jump.spent then requestJump(humanoid,root,false) end
        end
    end

    refresh=function()
        if controls.Vault then controls.Vault.Text="VAULT ["..tostring(settings.V5VaultKey).."] : "..(flags.Vault and "ON" or "OFF") end
        if controls.WallRun then controls.WallRun.Text="WALL RUN [hold "..tostring(settings.V5WallRunKey).."] : "..(flags.WallRun and "ON" or "OFF") end
        if controls.JumpAssist then controls.JumpAssist.Text="JUMP BUFFER + COYOTE [Space] : "..(flags.JumpAssist and "ON" or "OFF") end
        if controls.Side then controls.Side.Text="WALL RUN SIDE: "..tostring(settings.V5WallRunSide) end
        if controls.Direction then controls.Direction.Text="WALL RUN DIRECTION: "..tostring(settings.V5WallRunDirection) end
    end
    local function setKey(setting, value, input)
        local other=setting=="V5VaultKey" and settings.V5WallRunKey or settings.V5VaultKey
        local name,reason=validKey(value,other,setting)
        if name then cancelTransient("tecla cambiada");settings[setting]=name
        else notice(reason) end
        if input then input.Text=settings[setting] end
        refresh()
    end
    if settings.V5WallRunSide~="Auto" and settings.V5WallRunSide~="Left" and settings.V5WallRunSide~="Right" then settings.V5WallRunSide="Auto" end
    if settings.V5WallRunDirection~="Forward" and settings.V5WallRunDirection~="Backward" then settings.V5WallRunDirection="Forward" end
    ctx.SetPage("Main")
    ctx.SetPage("MOVEMENT")
    ctx.Info("V5 MOVEMENT",28)
    status=ctx.Info("Vault: pulsa R ante un obstaculo bajo. Wall Run: salta junto a una pared y mantén G. Jump Buffer/Coyote usa pulsaciones nuevas de Space.",100)
    controls.Vault=ctx.Button("VAULT [R] : OFF",function() api.SetEnabled("Vault",not flags.Vault) end)
    if ctx.TextInput then vaultKeyInput=ctx.TextInput("Vault key (letter or F1-F12)",settings.V5VaultKey,function(value) setKey("V5VaultKey",value,vaultKeyInput) end) end
    ctx.Slider("V5VaultMaxHeight","Vault maximum obstacle height",1,4,0.25," studs")
    ctx.Slider("V5VaultReach","Vault maximum reach",4,9,0.5," studs")
    ctx.Slider("V5VaultSpeed","Vault path speed",10,40,2," studs/s")
    ctx.Info("Comprueba altura, superficie superior, apoyo y volumen libre. Ruta local breve sin anclar; rechaza techos, destinos ocupados y obstaculos demasiado altos o anchos. El servidor puede corregirla.",110)
    controls.WallRun=ctx.Button("WALL RUN [hold G] : OFF",function() api.SetEnabled("WallRun",not flags.WallRun) end)
    if ctx.TextInput then wallKeyInput=ctx.TextInput("Wall Run key (letter or F1-F12)",settings.V5WallRunKey,function(value) setKey("V5WallRunKey",value,wallKeyInput) end) end
    ctx.Slider("V5WallRunSpeed","Wall Run lateral speed",16,60,2," studs/s")
    ctx.Slider("V5WallRunDuration","Wall Run maximum duration",0.2,1.5,0.05," s")
    ctx.Slider("V5WallRunDistance","Wall Run wall detection distance",2,4.5,0.25," studs")
    ctx.Slider("V5WallRunFallSpeed","Wall Run downward speed",0,14,1," studs/s")
    controls.Side=ctx.Dropdown("WALL RUN SIDE: Auto",function()
        return {{label="Auto",value="Auto"},{label="Left",value="Left"},{label="Right",value="Right"}}
    end,function(choice) cancelTransient("lado cambiado");settings.V5WallRunSide=choice.value;refresh() end)
    controls.Direction=ctx.Dropdown("WALL RUN DIRECTION: Forward",function()
        return {{label="Forward",value="Forward"},{label="Backward",value="Backward"}}
    end,function(choice) cancelTransient("direccion cambiada");settings.V5WallRunDirection=choice.value;refresh() end)
    ctx.Info("Un recorrido por tramo aereo; se rearma al tocar suelo. Termina al soltar la tecla, perder la pared, detectar un obstaculo o agotar el tiempo. No crea otro motor de Fly.",95)
    controls.JumpAssist=ctx.Button("JUMP BUFFER + COYOTE [Space] : OFF",function() api.SetEnabled("JumpAssist",not flags.JumpAssist) end)
    ctx.Slider("V5JumpBuffer","Jump press buffer",0,0.25,0.01," s")
    ctx.Slider("V5CoyoteTime","Coyote time after walking off",0,0.25,0.01," s")
    ctx.Info("Buffer conserva una pulsacion breve hasta aterrizar. Coyote permite gastar el salto normal al salir andando de un borde; no concede otro salto tras despegar. Desactiva Bunny Hop y saltos extra mientras este activo.",112)
    ctx.Info("Los modos de movimiento incompatibles se desactivan al activar estas maniobras. Escribir, abrir menu, perder foco, cambiar camara o personaje cancela la accion. Puedes cambiar R/G si el juego ya las utiliza.",100)
    ctx.Button("STOP V5 MOVEMENT",function() api.Stop() end)

    function api.Stop()
        for key in pairs(flags) do flags[key]=false end
        cancelTransient("stop")
        if refresh then refresh() end
    end
    function api.Destroy()
        if not alive then return end
        api.Stop()
        teardown()
    end
    connect(UIS.InputBegan,function(input,processed)
        if processed or not inputAvailable() then return end
        local key=input.KeyCode and input.KeyCode.Name
        if not key then return end
        if key=="Space" then onSpace()
        elseif key==settings.V5VaultKey and not reserved(key,"V5VaultKey") and not held.vault then
            held.vault=true;startVault()
        elseif key==settings.V5WallRunKey and not reserved(key,"V5WallRunKey") and not held.wall then
            held.wall=true;startWallRun()
        end
    end)
    connect(UIS.InputEnded,function(input)
        local key=input.KeyCode and input.KeyCode.Name
        if key=="Space" then held.space=false end
        if key==settings.V5VaultKey then held.vault=false end
        if key==settings.V5WallRunKey then
            held.wall=false
            if action and action.kind=="WallRun" then stopAction("tecla liberada",false) end
        end
    end)
    connect(UIS.WindowFocusReleased,function() focused=false;cancelTransient("foco") end)
    connect(UIS.WindowFocused,function() focused=true end)
    connect(player.CharacterRemoving,function() generation=generation+1;wallAirUsed=false;cancelTransient("personaje") end)
    connect(player.CharacterAdded,function() generation=generation+1;wallAirUsed=false;cancelTransient("personaje") end)
    connect(RunService.PreSimulation,function(dt)
        if not finite(dt) or dt<=0 then return end
        if not inputAvailable() then cancelTransient("entrada suspendida");return end
        local character,humanoid,root=characterParts()
        if not root then cancelTransient("personaje no disponible");return end
        if humanoid.FloorMaterial~=Enum.Material.Air and humanoid:GetState()~=Enum.HumanoidStateType.Jumping
            and root.AssemblyLinearVelocity.Y<=2 then wallAirUsed=false end
        if action then
            local current=action
            if current.character~=character or current.root~=root or current.generation~=generation
                or not ctx.IsMotionOwner or not ctx.IsMotionOwner(current.owner) then
                cancelTransient("propiedad de movimiento perdida");return
            end
            if current.kind=="Vault" then stepVault(current,dt) else stepWallRun(current,dt) end
        else stepJump(humanoid,root) end
    end)
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    refresh()
    return api
end

)(ctx)
-- END V5 motion_extension.lua

-- BEGIN V5 camera_extension.lua
v48.v5.camera = (
-- V5 camera tools: orbital player view and paths through saved V4.9 camera poses.
-- Client-only visual state. No synthetic input, remotes or character teleports.
function(ctx)
    local api = {}
    local Players, RunService, UIS = ctx.Players, ctx.RunService, ctx.UIS
    local player, settings, clamp = ctx.Player, ctx.Settings, ctx.Clamp
    local CAS = game:GetService("ContextActionService")
    local owner = {}
    local alive, mode, state = true, "Normal", nil
    local connections, controls = {}, {}
    local selectedTarget = nil
    local orbitDirection, orbitAngle = 1, 0
    local pathLoop, windowFocused = false, true
    local statusLabel, refresh, stopCamera
    local bindName = "PrivateHubV5CameraPath_" .. tostring(math.floor(os.clock() * 1000000))
    local defaults = {
        V5OrbitRadius = 12, V5OrbitHeight = 3, V5OrbitSpeed = 25,
        V5OrbitResponse = 10, V5PathSegment1 = 2, V5PathSegment2 = 2,
        V5PathReturnSeconds = 2
    }
    for key, value in pairs(defaults) do if settings[key] == nil then settings[key] = value end end

    local function enabled()
        return alive and ctx.Active() and ctx.Enabled()
    end

    local function finite(value)
        return type(value) == "number" and value == value and math.abs(value) < math.huge
    end

    local function numeric(key, minimum, maximum, fallback)
        local value = settings[key]
        return finite(value) and clamp(value, minimum, maximum) or fallback
    end

    local function finiteCFrame(value)
        if typeof(value) ~= "CFrame" then return false end
        local parts = {value:GetComponents()}
        if #parts ~= 12 then return false end
        for _, part in ipairs(parts) do if not finite(part) then return false end end
        return true
    end

    local function notify(message, errorFlag)
        ctx.Record("V5 Camera: " .. tostring(message), errorFlag)
        if statusLabel and statusLabel.Parent then statusLabel.Text = tostring(message) end
        if ctx.Notify then ctx.Notify(tostring(message)) end
    end

    local function liveTarget(target)
        if not target or target == player or target.Parent ~= Players then return nil end
        local character = target.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)
        if not character or not character.Parent or not humanoid or humanoid.Health <= 0
            or not root or not root:IsA("BasePart") then return nil end
        return character, humanoid, root
    end

    local function writeProperty(object, property, value)
        if not state then return end
        local entries = state.properties[object]
        if not entries then entries = {}; state.properties[object] = entries end
        local entry = entries[property]
        if not entry then entry = {original = object[property]}; entries[property] = entry end
        object[property] = value
        entry.last = object[property]
    end

    local function restoreProperty(object, property, entry)
        pcall(function()
            if object[property] ~= entry.last then return end
            local original = entry.original
            if property == "CameraSubject" and original and not original.Parent then
                original = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            end
            object[property] = original
        end)
    end

    stopCamera = function()
        local previous = state
        mode, state = "Normal", nil
        pcall(function() CAS:UnbindAction(bindName) end)
        if previous then
            for object, entries in pairs(previous.properties) do
                for property, entry in pairs(entries) do
                    if property ~= "CameraType" then restoreProperty(object, property, entry) end
                end
                if entries.CameraType then restoreProperty(object, "CameraType", entries.CameraType) end
            end
        end
        if ctx.ReleaseCamera then ctx.ReleaseCamera(owner) end
        if refresh then refresh() end
    end

    local function onError(message)
        stopCamera()
        notify("Camara detenida: " .. tostring(message), true)
    end

    local function connect(signal, callback)
        local connection = signal:Connect(function(...)
            if not alive or not ctx.Active() then return end
            local ok, err = pcall(callback, ...)
            if not ok then onError(err) end
        end)
        connections[#connections + 1] = connection
        ctx.Track(connection)
        return connection
    end

    local function snapshots()
        local poses = {}
        if not ctx.GetCameraPoses then return poses end
        local source = ctx.GetCameraPoses()
        if type(source) ~= "table" then return poses end
        -- Bounded and copied even if the provider already promises a fresh array.
        for i = 1, 3 do
            local pose = source[i]
            if type(pose) == "table" and pose.place == game.PlaceId
                and finiteCFrame(pose.cf) and finite(pose.fov) and pose.fov > 0 and pose.fov < 180 then
                poses[#poses + 1] = {cf = pose.cf, fov = pose.fov, place = pose.place}
            end
        end
        return poses
    end

    local function claim(nextMode)
        if not enabled() then notify("Sal de SAFE MODE y TEST MODE para activar esta camara."); return nil end
        local camera = workspace.CurrentCamera
        if not camera then notify("No hay una camara activa."); return nil end
        stopCamera()
        if ctx.ClaimCamera and ctx.ClaimCamera(owner) == false then
            notify("No se pudo obtener el control de la camara."); return nil
        end
        state = {camera = camera, properties = {}}
        mode = nextMode
        writeProperty(camera, "CameraType", Enum.CameraType.Scriptable)
        writeProperty(camera, "CFrame", camera.CFrame)
        return camera
    end

    local function beginOrbit()
        local character, humanoid, root = liveTarget(selectedTarget)
        if not character then notify("Selecciona un jugador vivo en ORBIT TARGET."); return false end
        local camera = claim("Orbit")
        if not camera then return false end
        state.target, state.character = selectedTarget, character
        local offset = camera.CFrame.Position - root.Position
        orbitAngle = math.atan2(offset.X, offset.Z)
        state.orbitPosition = camera.CFrame.Position
        writeProperty(camera, "CameraSubject", humanoid)
        writeProperty(player, "CameraMode", Enum.CameraMode.Classic)
        refresh()
        return true
    end

    local function beginPath()
        local poses = snapshots()
        if #poses < 2 then notify("Guarda al menos dos vistas validas del mismo lugar en CAMERA POSE antes de reproducir."); return false end
        local camera = claim("Path")
        if not camera then return false end
        state.path = {
            poses = poses, index = 1, elapsed = 0,
            durations = {numeric("V5PathSegment1", 0.2, 10, 2), numeric("V5PathSegment2", 0.2, 10, 2)},
            returnSeconds = numeric("V5PathReturnSeconds", 0.2, 10, 2)
        }
        writeProperty(camera, "CFrame", poses[1].cf)
        writeProperty(camera, "FieldOfView", poses[1].fov)
        CAS:BindActionAtPriority(bindName, function()
            if mode == "Path" and not (ctx.MenuOpen and ctx.MenuOpen()) and not UIS:GetFocusedTextBox() then
                return Enum.ContextActionResult.Sink
            end
            return Enum.ContextActionResult.Pass
        end, false, 3100, Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
            Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Space,
            Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right)
        refresh()
        return true
    end

    function api.StartOrbit()
        if mode == "Orbit" then stopCamera(); return true end
        local ok, value = pcall(beginOrbit)
        if not ok then onError(value); return false end
        return value
    end

    function api.PlayPath()
        if mode == "Path" then stopCamera(); return true end
        local ok, value = pcall(beginPath)
        if not ok then onError(value); return false end
        return value
    end

    function api.StopCamera() stopCamera() end
    function api.GetMode() return mode end
    function api.CameraBusy() return mode ~= "Normal" end
    function api.Stop() stopCamera() end
    function api.Destroy()
        if not alive then return end
        stopCamera()
        alive = false
        selectedTarget = nil
        for _, connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        connections = {}
    end
    if ctx.RegisterCleanup then ctx.RegisterCleanup(api.Destroy) end

    local function orbitStep(camera, dt)
        local character, humanoid, root = liveTarget(state.target)
        if not character or character ~= state.character then
            stopCamera(); notify("El objetivo orbital ya no esta disponible."); return
        end
        local center = root.Position + Vector3.new(0, 1.5, 0)
        orbitAngle = (orbitAngle + math.rad(numeric("V5OrbitSpeed", 0, 180, 25)) * orbitDirection * dt) % (2 * math.pi)
        local radius = numeric("V5OrbitRadius", 2, 60, 12)
        local height = numeric("V5OrbitHeight", -5, 30, 3)
        local desired = center + Vector3.new(math.sin(orbitAngle) * radius, height, math.cos(orbitAngle) * radius)
        local response = numeric("V5OrbitResponse", 2, 30, 10)
        local nextPosition = state.orbitPosition:Lerp(desired, 1 - math.exp(-response * dt))
        local ray = nextPosition - center
        if ray.Magnitude > 0.001 then
            local exclude = {character, camera}
            if player.Character then exclude[#exclude + 1] = player.Character end
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = exclude
            params.RespectCanCollide = true
            params.IgnoreWater = true
            local hit = workspace:Raycast(center, ray, params)
            if hit then nextPosition = hit.Position - ray.Unit * math.min(0.35, ray.Magnitude * 0.25) end
        end
        if (center - nextPosition).Magnitude < 0.01 then nextPosition = center + Vector3.new(0, 0, 0.05) end
        state.orbitPosition = nextPosition
        writeProperty(camera, "CFrame", CFrame.lookAt(nextPosition, center))
        writeProperty(camera, "Focus", CFrame.new(center))
        if camera.CameraSubject ~= humanoid then writeProperty(camera, "CameraSubject", humanoid) end
    end

    local function pathStep(camera, dt)
        if (ctx.MenuOpen and ctx.MenuOpen()) or UIS:GetFocusedTextBox() then return end
        local path = state.path
        if not path then stopCamera(); return end
        path.elapsed = path.elapsed + dt
        local count = #path.poses
        local function segmentDuration()
            return path.index == count and path.returnSeconds or path.durations[path.index]
        end
        local duration = segmentDuration()
        while path.elapsed >= duration do
            path.elapsed = path.elapsed - duration
            if path.index == count then
                if not pathLoop then stopCamera(); return end
                path.index = 1
            elseif path.index == count - 1 then
                if not pathLoop then stopCamera(); return end
                path.index = count
            else path.index = path.index + 1 end
            duration = segmentDuration()
        end
        local a = path.poses[path.index]
        local b = path.poses[path.index == count and 1 or path.index + 1]
        local alpha = clamp(path.elapsed / duration, 0, 1)
        local cf = a.cf:Lerp(b.cf, alpha)
        writeProperty(camera, "CFrame", cf)
        writeProperty(camera, "FieldOfView", a.fov + (b.fov - a.fov) * alpha)
        writeProperty(camera, "Focus", CFrame.new(cf.Position + cf.LookVector * 20))
    end

    local function cameraStep(dt)
        if mode == "Normal" then return end
        if not enabled() or not windowFocused or (ctx.WindowFocused and not ctx.WindowFocused()) then stopCamera(); return end
        local camera = workspace.CurrentCamera
        if not state or not camera or state.camera ~= camera or camera.CameraType ~= Enum.CameraType.Scriptable then stopCamera(); return end
        if not finite(dt) then return end
        local step = clamp(dt, 0, 0.1)
        if mode == "Orbit" then orbitStep(camera, step) else pathStep(camera, step) end
    end

    refresh = function()
        if controls.target then controls.target.Text = "ORBIT TARGET: " .. (selectedTarget and selectedTarget.Name or "NONE") end
        if controls.orbit then controls.orbit.Text = "ORBIT CAMERA: " .. (mode == "Orbit" and "ON" or "OFF") end
        if controls.direction then controls.direction.Text = "ORBIT DIRECTION: " .. (orbitDirection > 0 and "CLOCKWISE" or "COUNTERCLOCKWISE") end
        if controls.path then controls.path.Text = "CAMERA PATH: " .. (mode == "Path" and "PLAYING" or "STOPPED") end
        if controls.loop then controls.loop.Text = "CAMERA PATH LOOP: " .. (pathLoop and "ON" or "OFF") end
    end

    ctx.SetPage("Visuals")
    ctx.SetPage("RAGE")
    ctx.Info("V5 ORBIT CAMERA", 28)
    statusLabel = ctx.Info("Camara orbital con selector propio. Conserva los objetivos de aimbot, ragebot y espectador anteriores.", 65)
    controls.target = ctx.Dropdown("ORBIT TARGET: NONE", function()
        local choices = {{label = "NONE"}}
        local list = Players:GetPlayers()
        table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
        for _, target in ipairs(list) do
            if target ~= player then choices[#choices + 1] = {label = target.DisplayName .. " (@" .. target.Name .. ")", player = target} end
        end
        return choices
    end, function(choice)
        local wasOrbit = mode == "Orbit"
        if wasOrbit then stopCamera() end
        selectedTarget = choice.player and choice.player ~= player and choice.player.Parent == Players and choice.player or nil
        if wasOrbit and selectedTarget then api.StartOrbit() end
        refresh()
    end)
    ctx.Button("CLEAR ORBIT TARGET", function()
        if mode == "Orbit" then stopCamera() end
        selectedTarget = nil
        refresh()
    end)
    controls.orbit = ctx.Button("ORBIT CAMERA: OFF", function() api.StartOrbit() end)
    ctx.Slider("V5OrbitRadius", "Orbit radius", 2, 60, 1, " studs")
    ctx.Slider("V5OrbitHeight", "Orbit height", -5, 30, 1, " studs")
    ctx.Slider("V5OrbitSpeed", "Orbit angular speed", 0, 180, 5, " deg/s")
    ctx.Slider("V5OrbitResponse", "Orbit follow response", 2, 30, 1, "")
    controls.direction = ctx.Button("ORBIT DIRECTION: CLOCKWISE", function() orbitDirection = -orbitDirection; refresh() end)
    ctx.Info("Orbit sigue al jugador con el menu abierto. Acorta la distancia ante paredes colisionables detectadas. No mueve personajes ni envia clics.", 78)
    ctx.SetPage("LEGIT")
    ctx.Info("V5 CAMERA PATH / V4.9 SAVED POSES", 30)
    ctx.Info("Guarda al menos dos de las tres vistas CAMERA POSE de V4.9. Se copian al iniciar en orden de slots; editar despues las vistas no cambia la trayectoria en curso.", 86)
    controls.path = ctx.Button("CAMERA PATH: STOPPED", function() api.PlayPath() end)
    ctx.Slider("V5PathSegment1", "Camera path segment 1", 0.2, 10, 0.2, " s")
    ctx.Slider("V5PathSegment2", "Camera path segment 2", 0.2, 10, 0.2, " s")
    ctx.Slider("V5PathReturnSeconds", "Camera path loop return", 0.2, 10, 0.2, " s")
    controls.loop = ctx.Button("CAMERA PATH LOOP: OFF", function() pathLoop = not pathLoop; refresh() end)
    ctx.Info("Path interpola posicion, orientacion y FOV. El reloj se pausa con menu abierto o al escribir. Los tiempos se toman al iniciar; al terminar/restaurar vuelve la camara anterior. El personaje no se teletransporta.", 108)
    ctx.Button("STOP V5 CAMERA / RESTORE", stopCamera)

    connect(RunService.RenderStepped, cameraStep)
    connect(UIS.WindowFocusReleased, function() windowFocused = false; stopCamera() end)
    connect(UIS.WindowFocused, function() windowFocused = true end)
    connect(player.CharacterRemoving, stopCamera)
    connect(player.CharacterAdded, stopCamera)
    connect(workspace:GetPropertyChangedSignal("CurrentCamera"), stopCamera)
    connect(Players.PlayerRemoving, function(target)
        if target == selectedTarget then
            if mode == "Orbit" then stopCamera() end
            selectedTarget = nil
            refresh()
        end
    end)
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    refresh()
    return api
end

)(ctx)
-- END V5 camera_extension.lua

    v48.context.SelectVisiblePart = function(player)
        return v48.v5.aim and v48.v5.aim.SelectVisiblePart(player) or nil
    end
    v48.context.CanTrigger = function()
        return not v48.v5.aim or v48.v5.aim.CanTrigger()
    end
    container = pages.Main
    info("V5: perfiles por herramienta, nuevos controles de objetivos, maniobras y camaras. Se conserva la base V4.9 completa.", 65)
end

-- V5.1 additions: local presentation and observed-scene replay; no server adapter.
do
    local ctx = copyTable(v48.context)
    ctx.Enabled = function() return active and not v45.safe and not testMode and not v48.v51.stopping and not v48.v51.destroyed end
    ctx.WindowFocused = function() return v48.windowFocused end
    ctx.GetCamera = function() return workspace.CurrentCamera end
    ctx.RegisterCleanup = function(callback)
        assert(type(callback) == "function", "cleanup must be a function")
        v48.v51.cleanups[#v48.v51.cleanups + 1] = callback
    end
    ctx.TextInput = function(label, initial, callback, maxLength)
        return v48.v5.textInput(label, initial, callback, maxLength or 256)
    end
    ctx.HttpService = HttpService
    ctx.ReplicatedStorage = game:GetService("ReplicatedStorage")
    ctx.ContentProvider = game:GetService("ContentProvider")
    ctx.BeforeEmotePreview = function()
        if not ctx.Enabled() then return false end
        v48.v51.stopReplay()
        return true
 end
    ctx.InputReport = v48.inputReport
    ctx.GetPlaceId = function() return game.PlaceId end
    ctx.GetGameId = function() return game.GameId end
    ctx.WriteText = function(name, value)
        local writer = v48.resolve("writefile")
        if not writer then return false, "writefile no disponible" end
        local ok, result = pcall(writer, name, value)
        if not ok then
    return false, tostring(result)
end

if result == false then
    return false, "Guardado rechazado"
end

return true, nil
    end
    ctx.BeginReplay = function()
        if not ctx.Enabled() then return false end
        if v48.v51.emotes then v48.v51.emotes.Stop() end
        if v48.v5.camera then v48.v5.camera.StopCamera() end
        if v48.v49.camera then v48.v49.camera.StopCamera() end
        if v48.gameplay then v48.gameplay.StopCamera() end
        if v47.stopScene then v47.stopScene() end
        if v48.v5.motion then v48.v5.motion.BeginCamera() end
        if v48.v49.motion then v48.v49.motion.BeginCamera() end
        ctx.StopFly()
        if resetRagebot then resetRagebot() end
        v48.releaseInput()
        v48.v51.replayOwner = true
        return true
    end
    ctx.EndReplay = function() v48.v51.replayOwner = false end

-- BEGIN V51 stabilization_extension.lua
v48.v51.stabilization = (
-- V5.1 local camera jitter attenuation and explicit viewmodel pivot stabilization.
-- Neither feature disables a private game's shake/viewmodel module. No remotes.
function(ctx)
    local api = {}
    local RunService, UIS, Players = ctx.RunService, ctx.UIS, ctx.Players
    local player, settings = ctx.Player, ctx.Settings
    local alive, focused, shakeEnabled, viewmodelEnabled = true, true, false, false
    local connections, controls = {}, {}
    local selectedModel, vmState, cameraState, filteredRelative = nil, nil, nil, nil
    local previousRoot, previousCharacter, lastManual = nil, nil, -math.huge
    local statusLabel, refresh, bindInstalled = nil, nil, false
    local statusText = "OFF. Select a camera-child model explicitly; camera filtering is local."
    local prefix = "PrivateHubV51Stabilize_" .. tostring({}):gsub("[^%w]", "")
    local bindNames = {prefix .. "_pre", prefix .. "_camera", prefix .. "_viewmodel"}
    local defaults = {V51ShakeStrength = 45, V51ShakeSnapDistance = 0.75, V51ShakeSnapAngle = 8}
    for key, value in pairs(defaults) do if settings[key] == nil then settings[key] = value end end

    local function finite(value)
        return type(value) == "number" and value == value and math.abs(value) < math.huge
    end

    local function clamp(value, minimum, maximum)
        return math.max(minimum, math.min(maximum, value))
    end

    local function numeric(key, minimum, maximum, fallback)
        local value = settings[key]
        return finite(value) and clamp(value, minimum, maximum) or fallback
    end

    local function finiteCFrame(value)
        if typeof(value) ~= "CFrame" then return false end
        local values = {value:GetComponents()}
        if #values ~= 12 then return false end
        for _, n in ipairs(values) do if not finite(n) then return false end end
        return true
    end

    local function currentCamera()
        return ctx.GetCamera and ctx.GetCamera() or workspace.CurrentCamera
    end

    local function setStatus(message, report)
        statusText = tostring(message)
        if statusLabel and statusLabel.Parent and statusLabel.Text ~= statusText then statusLabel.Text = statusText end
        if report and ctx.Record then ctx.Record("V5.1 stabilization: " .. statusText, report == "error") end
    end

    local function releaseCamera()
        local saved = cameraState
        cameraState = nil
        if saved then
            pcall(function()
                if saved.camera.Parent and saved.camera.CFrame == saved.last then saved.camera.CFrame = saved.raw end
            end)
        end
    end

    local function releaseViewmodel()
        local saved = vmState
        vmState = nil
        if saved then
            pcall(function()
                if saved.model.Parent and saved.model:GetPivot() == saved.last then saved.model:PivotTo(saved.raw) end
            end)
        end
    end

    local function resetFilter()
        filteredRelative, previousRoot, previousCharacter = nil, nil, nil
    end

    local function unbind()
        for _, name in ipairs(bindNames) do pcall(function() RunService:UnbindFromRenderStep(name) end) end
        bindInstalled = false
    end

    local function characterParts()
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not character or not character.Parent or not humanoid or humanoid.Health <= 0
            or not root or not root:IsA("BasePart") or not finiteCFrame(root.CFrame) then return nil end
        return character, humanoid, root
    end

    local function validModel(model, camera)
        if not model or not camera or not camera.Parent or model.Parent ~= camera or not model:IsA("Model") then
            return false, "Select a direct Model child of the current camera."
        end
        for _, other in ipairs(Players:GetPlayers()) do
            if other.Character and (model == other.Character or model:IsDescendantOf(other.Character)) then
                return false, "A player character cannot be a viewmodel selection."
            end
        end
        local descendants = model:GetDescendants()
        if #descendants > 512 then return false, "Selected model exceeds the 512-object limit." end
        local parts = 0
        for _, object in ipairs(descendants) do
            if object:IsA("BasePart") then parts = parts + 1 end
            if parts > 128 then return false, "Selected model exceeds the 128-part limit." end
        end
        if parts == 0 then return false, "The selected model contains no BaseParts." end
        local ok, pivot = pcall(function() return model:GetPivot() end)
        if not ok or not finiteCFrame(pivot) then return false, "Selected model has no finite pivot." end
        return true
    end

    local function allowed()
        if not alive or not ctx.Active() or not ctx.Enabled() then return false, "Paused: Safe Mode or module inactive." end
        if not focused or (ctx.WindowFocused and not ctx.WindowFocused()) then return false, "Paused: window lost focus." end
        if UIS:GetFocusedTextBox() then return false, "Paused: writing text." end
        if ctx.MenuOpen and ctx.MenuOpen() then return false, "Paused: close the menu." end
        if ctx.CameraBusy and ctx.CameraBusy() then return false, "Paused: another hub camera owns the view." end
        if ctx.InputAllowed then
            local permitted, reason = ctx.InputAllowed()
            if not permitted then return false, "Paused: " .. tostring(reason or "input context unavailable") end
        end
        if settings.Aimbot or settings["Aimbot V2"] or settings.Ragebot then return false, "Paused: aim or rage assistance enabled." end
        local character, humanoid, root = characterParts()
        if not character then return false, "Paused: local character is not alive." end
        local camera = currentCamera()
        if not camera or not camera.Parent or not finiteCFrame(camera.CFrame) then return false, "Paused: camera unavailable." end
        if camera.CameraType ~= Enum.CameraType.Custom then return false, "Paused: only the normal Custom camera is supported." end
        if camera.CameraSubject ~= humanoid and camera.CameraSubject ~= root then return false, "Paused: camera follows another subject." end
        return true, camera, character, root
    end

    local function hasManualLook()
        if os.clock() - lastManual <= 0.12 then return true end
        local ok, delta = pcall(function() return UIS:GetMouseDelta() end)
        if ok and delta and finite(delta.X) and finite(delta.Y) and math.abs(delta.X) + math.abs(delta.Y) > 0.1 then return true end
        for _, key in ipairs({Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Up, Enum.KeyCode.Down}) do
            local downOk, down = pcall(function() return UIS:IsKeyDown(key) end)
            if downOk and down then return true end
        end
        return false
    end

    function api.Stop()
        shakeEnabled, viewmodelEnabled = false, false
        unbind()
        releaseViewmodel()
        releaseCamera()
        resetFilter()
        api.viewmodelBase, api.viewmodelCamera, api.viewmodelCharacter = nil, nil, nil
        setStatus("OFF. Local changes restored where still owned.")
        if refresh then refresh() end
    end

    function api.Destroy()
        if not alive then return end
        api.Stop()
        alive = false
        for _, connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        connections = {}
        selectedModel = nil
    end
    if ctx.RegisterCleanup then ctx.RegisterCleanup(api.Destroy) end

    local function beforeCamera()
        -- Restore only our own last output before the default camera update. This
        -- prevents a camera script that reads yesterday's CFrame from integrating
        -- our low-pass output repeatedly. A later external write always wins.
        releaseViewmodel()
        releaseCamera()
        local ok, reason = allowed()
        if not ok then resetFilter(); setStatus(reason) end
    end

    local function filterCamera(dt)
        if not shakeEnabled then return end
        local ok, camera, character, root = allowed()
        if not ok then resetFilter(); setStatus(camera); return end
        if not finite(dt) or dt <= 0 or dt > 0.25 then resetFilter(); return end
        local raw = camera.CFrame
        local anchor = CFrame.new(root.Position)
        local relative = anchor:ToObjectSpace(raw)
        local discontinuity = previousCharacter ~= character or not previousRoot
            or (root.Position - previousRoot).Magnitude > 20
        if cameraState and cameraState.camera ~= camera then discontinuity = true end
        previousCharacter, previousRoot = character, root.Position
        local manual = hasManualLook()
        if filteredRelative and not discontinuity and not manual then
            local distance = (relative.Position - filteredRelative.Position).Magnitude
            local dot = clamp(relative.LookVector:Dot(filteredRelative.LookVector), -1, 1)
            local upDot = clamp(relative.UpVector:Dot(filteredRelative.UpVector), -1, 1)
            local angle = math.max(math.acos(dot), math.acos(upDot)) * 180 / math.pi
            discontinuity = distance > numeric("V51ShakeSnapDistance", 0.1, 3, 0.75)
                or angle > numeric("V51ShakeSnapAngle", 1, 30, 8)
        end
        if not filteredRelative or discontinuity or manual then
            filteredRelative = relative
            setStatus(manual and "Camera filter: manual look passes through." or "Camera filter: tracking a fresh normal-camera pose.")
            return
        end
        local strength = numeric("V51ShakeStrength", 0, 90, 45)
        if strength <= 0 then filteredRelative = relative; return end
        local alpha = 1 - math.exp(-dt / (0.015 + strength * 0.0018))
        filteredRelative = filteredRelative:Lerp(relative, clamp(alpha, 0, 1))
        local output = anchor * filteredRelative
        if finiteCFrame(output) then
            camera.CFrame = output
            cameraState = {camera = camera, raw = raw, last = camera.CFrame}
            setStatus("Camera filter active: attenuates small jitter; inner game shake may remain.")
        end
    end

    local function stabilizeViewmodel()
        if not viewmodelEnabled then return end
        local ok, camera, character = allowed()
        if not ok then setStatus(camera); return end
        if camera ~= api.viewmodelCamera or character ~= api.viewmodelCharacter then
            viewmodelEnabled = false
            api.viewmodelBase, api.viewmodelCamera, api.viewmodelCharacter = nil, nil, nil
            setStatus("Viewmodel stopped: camera or character changed. Select and capture again.", true)
            if not shakeEnabled then unbind() end
            if refresh then refresh() end
            return
        end
        if not selectedModel or selectedModel.Parent ~= camera then
            viewmodelEnabled = false
            api.viewmodelBase, api.viewmodelCamera, api.viewmodelCharacter = nil, nil, nil
            setStatus("Viewmodel stopped: selected model left the current camera.", true)
            if not shakeEnabled then unbind() end
            if refresh then refresh() end
            return
        end
        local raw = selectedModel:GetPivot()
        if not finiteCFrame(raw) then error("Viewmodel pivot became non-finite") end
        local target = camera.CFrame * api.viewmodelBase
        if not finiteCFrame(target) then error("Viewmodel target became non-finite") end
        selectedModel:PivotTo(target)
        vmState = {model = selectedModel, raw = raw, last = selectedModel:GetPivot()}
        if not shakeEnabled then setStatus("Viewmodel pivot fixed relative to camera; inner joint animation can remain.") end
    end

    local function guarded(fn)
        return function(...)
            if not alive then return end
            local ok, reason = pcall(fn, ...)
            if not ok then
                api.Stop()
                setStatus("Stopped after render error: " .. tostring(reason):sub(1, 160), "error")
            end
        end
    end

    local function bind()
        if bindInstalled then return true end
        local ok, err = pcall(function()
            local priority = Enum.RenderPriority.Camera.Value
            RunService:BindToRenderStep(bindNames[1], priority - 1, guarded(beforeCamera))
            RunService:BindToRenderStep(bindNames[2], priority + 1, guarded(filterCamera))
            RunService:BindToRenderStep(bindNames[3], priority + 2, guarded(stabilizeViewmodel))
        end)
        if not ok then
            api.Stop()
            setStatus("Render bindings unavailable: " .. tostring(err):sub(1, 140), "error")
            return false
        end
        bindInstalled = true
        return true
    end

    function api.ScanModels()
        local out, camera = {}, currentCamera()
        if not camera then return out end
        for index, object in ipairs(camera:GetChildren()) do
            if index > 256 then break end
            if #out < 32 and object:IsA("Model") then
                local ok = validModel(object, camera)
                if ok then out[#out + 1] = object end
            end
        end
        table.sort(out, function(a, b) return a.Name < b.Name end)
        return out
    end

    function api.SelectModel(model)
        if not alive then return false end
        releaseViewmodel()
        viewmodelEnabled = false
        api.viewmodelBase, api.viewmodelCamera, api.viewmodelCharacter = nil, nil, nil
        if not shakeEnabled then unbind() end
        if model then
            local ok, reason = validModel(model, currentCamera())
            if not ok then selectedModel = nil; setStatus(reason, true); if refresh then refresh() end; return false end
        end
        selectedModel = model
        setStatus(model and ("Selected: " .. model.Name .. ". Capture from the desired resting pose.") or "Viewmodel selection cleared.")
        if refresh then refresh() end
        return true
    end

    function api.CaptureViewmodel()
        if not alive or not ctx.Active() or not ctx.Enabled() then setStatus("Exit Safe Mode before capturing.", true); return false end
        local camera = currentCamera()
        local ok, reason = validModel(selectedModel, camera)
        if not ok then setStatus(reason, true); return false end
        local character = characterParts()
        if not character or not finiteCFrame(camera.CFrame) then setStatus("Local character and camera are required.", true); return false end
        releaseViewmodel()
        local pivot = selectedModel:GetPivot()
        api.viewmodelBase = camera.CFrame:ToObjectSpace(pivot)
        api.viewmodelCamera, api.viewmodelCharacter = camera, character
        setStatus("Viewmodel resting pivot captured: " .. selectedModel.Name, true)
        return true
    end

    function api.SetEnabled(feature, value)
        if not alive then return false end
        value = value == true
        if feature ~= "Shake" and feature ~= "Viewmodel" then return false end
        if value and (not ctx.Active() or not ctx.Enabled()) then setStatus("Exit Safe Mode before enabling stabilization.", true); return false end
        if feature == "Shake" then
            releaseCamera(); resetFilter()
            shakeEnabled = value
        else
            releaseViewmodel()
            if value and not api.CaptureViewmodel() then return false end
            viewmodelEnabled = value
            if not value then api.viewmodelBase, api.viewmodelCamera, api.viewmodelCharacter = nil, nil, nil end
        end
        if shakeEnabled or viewmodelEnabled then
            if not bind() then return false end
        else unbind() end
        setStatus((feature == "Shake" and "Camera filter" or "Viewmodel pivot stabilizer") .. (value and " enabled; close menu to apply." or " disabled."), true)
        if refresh then refresh() end
        return true
    end

    function api.GetStatus()
        return {alive = alive, shake = shakeEnabled, viewmodel = viewmodelEnabled,
            bound = bindInstalled, selectedModel = selectedModel, message = statusText}
    end

    local function connect(signal, callback)
        local connection = signal:Connect(guarded(callback))
        connections[#connections + 1] = connection
        if ctx.Track then ctx.Track(connection) end
    end

    ctx.SetPage("Visuals")
    ctx.SetPage("LEGIT")
    ctx.Info("V5.1 LOCAL STABILIZATION", 28)
    ctx.Info("Camera filter attenuates small jitter around the normal local camera. It pauses for menu, input focus, other cameras and aim/rage. It does not disable a game's private shake module.", 100)
    controls.shake = ctx.Button("CAMERA SHAKE FILTER: OFF", function() api.SetEnabled("Shake", not shakeEnabled) end)
    ctx.Slider("V51ShakeStrength", "Camera filter strength", 0, 90, 5, "%")
    ctx.Slider("V51ShakeSnapDistance", "Camera movement passthrough distance", 0.1, 3, 0.1, " studs")
    ctx.Slider("V51ShakeSnapAngle", "Camera turn passthrough angle", 1, 30, 1, " deg")
    controls.model = ctx.Dropdown("VIEWMODEL MODEL: NONE", function()
        local options = {{label = "NONE"}}
        for _, model in ipairs(api.ScanModels()) do options[#options + 1] = {label = model.Name, model = model} end
        return options
    end, function(option) api.SelectModel(option.model) end)
    ctx.Button("RESCAN CAMERA MODELS", function()
        if selectedModel and not validModel(selectedModel, currentCamera()) then api.SelectModel(nil) end
        setStatus(tostring(#api.ScanModels()) .. " compatible camera-child model(s); open the selector to choose one.", true)
    end)
    controls.viewmodel = ctx.Button("VIEWMODEL PIVOT STABILIZER: OFF", function() api.SetEnabled("Viewmodel", not viewmodelEnabled) end)
    ctx.Button("RECAPTURE VIEWMODEL REST POSE", function() api.CaptureViewmodel() end)
    ctx.Button("CLEAR VIEWMODEL MODEL", function() api.SelectModel(nil) end)
    ctx.Info("Explicit model selection only. Fixes its pivot relative to camera; joint/weapon animation and later game writes may remain. No model is downloaded or cloned.", 88)
    ctx.Button("STOP V5.1 STABILIZATION / RESTORE", api.Stop)
    statusLabel = ctx.Info(statusText, 95)
    refresh = function()
        controls.shake.Text = "CAMERA SHAKE FILTER: " .. (shakeEnabled and "ON" or "OFF")
        controls.viewmodel.Text = "VIEWMODEL PIVOT STABILIZER: " .. (viewmodelEnabled and "ON" or "OFF")
        controls.model.Text = "VIEWMODEL MODEL: " .. (selectedModel and selectedModel.Name or "NONE")
        if statusLabel and statusLabel.Parent then statusLabel.Text = statusText end
    end
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    connect(UIS.WindowFocusReleased, function() focused = false; releaseViewmodel(); releaseCamera(); resetFilter() end)
    connect(UIS.WindowFocused, function() focused = true; lastManual = os.clock(); resetFilter() end)
    connect(UIS.InputChanged, function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
            or input.KeyCode == Enum.KeyCode.Thumbstick2 then lastManual = os.clock() end
    end)
    connect(player.CharacterRemoving, api.Stop)
    connect(player.CharacterAdded, api.Stop)
    connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
        releaseViewmodel(); releaseCamera(); resetFilter()
        viewmodelEnabled = false
        selectedModel = nil
        api.viewmodelBase, api.viewmodelCamera, api.viewmodelCharacter = nil, nil, nil
        if not shakeEnabled then unbind() end
        setStatus("Camera changed; filter reset and viewmodel selection cleared.")
        refresh()
    end)
    refresh()
    return api
end
)(ctx)
-- END V51 stabilization_extension.lua

-- BEGIN V51 identity_extension.lua
v48.v51.identity = (
-- V5.1 local presentation overrides. No identity, statistics or device protocol writes.
function(ctx)
    local api = {}
    local alive = true
    local states, controls, globalConnections = {}, {}, {}
    local candidates, candidateSet = {}, {}
    local filter, scanCount, truncated = "", 0, false
    local elapsed = 0
    local statusLabel
    local refresh
    local MAX_NODES, MAX_CANDIDATES, MAX_SOURCE_TEXT = 2048, 96, 4096
    local definitions = {
        {key="Name", label="NAME", initial="Private Player"},
        {key="Level", label="LEVEL", initial="1"},
        {key="WinStreak", label="WIN STREAK", initial="0"},
        {key="Device", label="DEVICE", initial="Desktop"},
        {key="Rank",label="RANK",initial="Gold"},
        {key="Elo",label="ELO",initial="1000"},
        {key="Glory",label="GLORY",initial="0"},
        {key="Key",label="KEY",initial="0"},
        {key="Ticket",label="SKIN TICKET",initial="0"},
        {key="PremiumBadge",label="PREMIUM BADGE",initial="[Premium]"},
        {key="VerifiedBadge",label="VERIFIED BADGE",initial="[Verified]"},
        {key="InfluencerBadge",label="INFLUENCER BADGE",initial="[Influencer]"},
        {key="AdminBadge",label="ADMIN BADGE",initial="[Admin]"}
    }
    local devices = {Desktop=true, Mobile=true, Console=true, VR=true}

    local function notice(message)
        if ctx.Notify then ctx.Notify(message) elseif ctx.Record then ctx.Record(message) end
    end
    local function enabled()
        return alive and ctx.Active() and ctx.Enabled()
    end
    local function read(object, property)
        local ok, value = pcall(function() return object[property] end)
        if ok then return value end
        return nil
    end
    local function isA(object, class)
        local ok, value = pcall(function() return object:IsA(class) end)
        return ok and value == true
    end
    local function inside(object, ancestor)
        if not object or not ancestor then return false end
        local ok, value = pcall(function() return object:IsDescendantOf(ancestor) end)
        return ok and value == true
    end
    local function playerGui()
        local ok, value = pcall(function() return ctx.Player:FindFirstChildOfClass("PlayerGui") end)
        return ok and value or nil
    end
    local function path(object)
        local ok, value = pcall(function() return object:GetFullName() end)
        return ok and type(value) == "string" and value or "NONE"
    end
    local function eligible(object, visible)
        local root = playerGui()
        if not root or not object or not (isA(object, "TextLabel") or isA(object, "TextButton")) then
            return false, "Selecciona un TextLabel o TextButton del PlayerGui."
        end
        if not inside(object, root) or object == ctx.Gui or inside(object, ctx.Gui) then
            return false, "El destino ya no pertenece a la interfaz del juego."
        end
        local value = read(object, "Text")
        if type(value) ~= "string" or #value > MAX_SOURCE_TEXT then
            return false, "El texto del destino no es compatible o supera el limite."
        end
        if visible then
            local current, depth = object, 0
            while current and current ~= root and depth < 64 do
                if (isA(current, "GuiObject") and read(current, "Visible") == false)
                    or (isA(current, "ScreenGui") and read(current, "Enabled") == false) then
                    return false, "El destino esta oculto; vuelve a mostrarlo antes de activar."
                end
                current, depth = read(current, "Parent"), depth + 1
            end
            if current ~= root then return false, "Jerarquia de interfaz no compatible." end
        end
        return true
    end
    local function short(value, limit)
        value = tostring(value):gsub("[%c]", " ")
        if #value <= limit then return value end
        local cut = limit
        if utf8 and utf8.offset then
            local ok, offset = pcall(utf8.offset, value, 0, limit + 1)
            if ok and offset then cut = offset - 1 end
        end
        return value:sub(1, math.max(0, cut)) .. "..."
    end
    local function disconnect(list)
        for i = #list, 1, -1 do
            pcall(function() list[i]:Disconnect() end)
            list[i] = nil
        end
    end
    local function connect(signal, callback, list)
        local connection = signal:Connect(callback)
        list[#list + 1] = connection
        return connection
    end
    local function renderValue(state)
        local value = state.value
        if state.target and read(state.target, "RichText") == true then
            value = value:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
        end
        return value
    end
    local function release(state, clearTarget, reason)
        state.enabled = false
        disconnect(state.connections)
        local target, last, original = state.target, state.lastApplied, state.original
        state.writing, state.pending, state.dirty = false, nil, false
        state.lastApplied, state.original, state.failures = nil, nil, 0
        -- Restore only the text we still own, using the latest observed game text.
        if target and last ~= nil and original ~= nil and read(target, "Text") == last then
            pcall(function() target.Text = original end)
        end
        if clearTarget then state.target = nil end
        state.reason = reason or "OFF"
    end
    local function apply(state)
        local valid, reason = eligible(state.target, true)
        if not valid then return false, reason end
        local value = renderValue(state)
        local current = read(state.target, "Text")
        if state.lastApplied == nil or current ~= state.lastApplied then state.original = current end
        state.writing, state.pending = true, value
        local ok = pcall(function() state.target.Text = value end)
        state.writing, state.pending = false, nil
        local actual = read(state.target, "Text")
        if ok and actual == value then
            state.lastApplied, state.dirty, state.failures = value, false, 0
            state.reason = "APPLIED LOCALLY"
            return true
        end
        if type(actual) == "string" and #actual <= MAX_SOURCE_TEXT then state.original = actual end
        state.dirty, state.failures = true, state.failures + 1
        state.reason = "El juego reescribe o rechaza este texto."
        return false, state.reason
    end

    for _, definition in ipairs(definitions) do
        states[definition.key] = {key=definition.key, label=definition.label, value=definition.initial,
            enabled=false, target=nil, connections={}, reason="OFF", failures=0}
    end

    function api.Stop()
        for _, definition in ipairs(definitions) do release(states[definition.key], true, "OFF / RESTORED") end
        if refresh then refresh() end
    end
    function api.Destroy()
        if not alive then return end
        api.Stop()
        alive = false
        disconnect(globalConnections)
        candidates, candidateSet = {}, {}
    end
    ctx.RegisterCleanup(api.Destroy)

    function api.SetValue(key, value)
        local state = states[key]
        if not alive or not state then return false, "Campo desconocido." end
        if key == "Name" or key=="Rank" or key:match("Badge$") then
            if type(value) ~= "string" then return false, "El nombre debe ser texto." end
            value = value:gsub("[%c]", " "):match("^%s*(.-)%s*$")
            if value == "" or #value > 64 then return false, "Usa un nombre de 1 a 64 bytes." end
            if utf8 and utf8.len then
                local ok, length = pcall(utf8.len, value)
                if not ok or not length then return false, "Texto UTF-8 no valido." end
            end
        elseif key == "Device" then
            if not devices[value] then return false, "Elige Desktop, Mobile, Console o VR." end
        else
            local number = tonumber(value)
            if not number or number ~= number or number == math.huge or number == -math.huge
                or number < 0 or number > 1000000 or number % 1 ~= 0 then
                return false, "Usa un numero entero entre 0 y 1000000." end
            value = string.format("%.0f", number)
        end
        state.value, state.dirty = value, state.enabled
        if state.enabled then
            local ok, reason = apply(state)
            if not ok then release(state, false, reason) end
        end
        if refresh then refresh() end
        return true
    end

    function api.Bind(key, object)
        local state = states[key]
        if not alive or not state then return false, "Campo desconocido." end
        if object then
            local valid, reason = eligible(object, true)
            if not valid then return false, reason end
            for otherKey, other in pairs(states) do
                if otherKey ~= key and other.target == object then return false, "Ese texto ya esta asignado a " .. other.label .. "." end
            end
        end
        release(state, true, object and "SELECTED / OFF" or "NONE")
        state.target = object
        if refresh then refresh() end
        return true
    end

    function api.SetEnabled(key, value)
        local state = states[key]
        if not alive or not state or type(value) ~= "boolean" then return false, "Campo o estado no valido." end
        if not value then
            release(state, false, "OFF / RESTORED")
            if refresh then refresh() end
            return true
        end
        if state.enabled then return true end
        if not enabled() then return false, "Sal de Safe Mode / Test Mode para aplicar." end
        local valid, reason = eligible(state.target, true)
        if not valid then return false, reason end
        state.original, state.enabled = read(state.target, "Text"), true
        state.lastApplied, state.failures = nil, 0
        connect(state.target:GetPropertyChangedSignal("Text"), function()
            if not alive or not state.enabled then return end
            local current = read(state.target, "Text")
            if type(current) ~= "string" or #current > MAX_SOURCE_TEXT then
                release(state, true, "Texto del juego fuera de limites.")
                return
            end
            if state.writing then
                -- A game listener may synchronously overwrite our write. Remember it,
                -- but never recursively compete with that listener.
                if current ~= state.pending then state.original, state.dirty = current, true end
            elseif current ~= state.lastApplied then state.original, state.dirty = current, true end
        end, state.connections)
        connect(state.target.AncestryChanged, function()
            if alive and state.enabled and not eligible(state.target, false) then
                release(state, true, "Destino retirado; selecciona otro texto.")
                if refresh then refresh() end
            end
        end, state.connections)
        local ok, failure = apply(state)
        if not ok then release(state, false, failure) end
        if refresh then refresh() end
        return ok, failure
    end

    function api.Rescan(query)
        if not alive then return {} end
        if query ~= nil then
            if type(query) ~= "string" or #query > 128 then return {}, "Filtro demasiado largo." end
            filter = query:gsub("[%c]", " "):lower()
        end
        candidates, candidateSet, scanCount, truncated = {}, {}, 0, false
        local root = playerGui()
        if root then
            local queue, index = {root}, 1
            while index <= #queue and scanCount < MAX_NODES do
                local object = queue[index]
                index, scanCount = index + 1, scanCount + 1
                if object ~= ctx.Gui and not inside(object, ctx.Gui) then
                    if eligible(object, true) then
                        local fullPath = path(object)
                        local text = read(object, "Text") or ""
                        if #fullPath <= 512 and (filter == "" or (fullPath .. " " .. text):lower():find(filter, 1, true)) then
                            if #candidates >= MAX_CANDIDATES then truncated = true; break end
                            candidates[#candidates + 1] = {object=object, path=fullPath, text=short(text, 64)}
                            candidateSet[object] = true
                        end
                    end
                    local ok, children = pcall(function() return object:GetChildren() end)
                    if ok then
                        for _, child in ipairs(children) do
                            if #queue >= MAX_NODES then truncated = true; break end
                            queue[#queue + 1] = child
                        end
                    end
                end
            end
            if index <= #queue then truncated = true end
        end
        table.sort(candidates, function(a, b) return a.path < b.path end)
        if refresh then refresh() end
        return api.GetCandidates()
    end
    function api.GetCandidates()
        local result = {}
        for index, item in ipairs(candidates) do
            result[index] = {object=item.object, path=item.path, text=item.text}
        end
        return result
    end
    function api.GetStatus()
        local out = {alive=alive, applied=0, selected=0, candidates=#candidates,
            scanned=scanCount, truncated=truncated, filter=filter, fields={}}
        for _, definition in ipairs(definitions) do
            local state = states[definition.key]
            local applied = state.enabled and state.target ~= nil
                and read(state.target, "Text") == state.lastApplied and state.lastApplied ~= nil
            if applied then out.applied = out.applied + 1 end
            if state.target then out.selected = out.selected + 1 end
            out.fields[definition.key] = {enabled=state.enabled, applied=applied,
                value=state.value, targetPath=state.target and path(state.target) or nil, reason=state.reason}
        end
        return out
    end
    refresh = function()
        if not alive then return end
        local status = api.GetStatus()
        for _, definition in ipairs(definitions) do
            local state, control = states[definition.key], controls[definition.key]
            if control then
                if control.toggle then control.toggle.Text = definition.label .. " SPOOF (LOCAL DISPLAY): " .. (state.enabled and "ON" or "OFF") end
                if control.target then control.target.Text = definition.label .. " DISPLAY TARGET: " .. (state.target and short(path(state.target), 100) or "NONE") end
                if control.value and (not control.value.IsFocused or not control.value:IsFocused()) then control.value.Text = state.value end
                if control.device then control.device.Text = "SPOOFED DEVICE (DISPLAY): " .. state.value end
            end
        end
        if statusLabel then
            local lines = {"Local text overrides: " .. status.applied .. "/" .. #definitions .. " applied | Selected: " .. status.selected,
                "Scan: " .. status.candidates .. " labels / " .. status.scanned .. " nodes" .. (status.truncated and " (LIMIT; refine filter)" or "")}
            for _, definition in ipairs(definitions) do
                local state = states[definition.key]
                lines[#lines + 1] = state.label .. ": " .. state.reason
            end
            statusLabel.Text = table.concat(lines, "\n")
        end
    end

    ctx.SetPage("Visuals")
    ctx.SetPage("SPOOF")
    ctx.Info("V5.1 LOCAL DISPLAY SPOOFS", 28)
    ctx.Info("Changes only an explicitly selected text in your PlayerGui. Other players, account identity, real level/streak and device protocol stay unchanged. Choose the visible HUD label for each field; nothing is selected or enabled automatically.", 106)
    if ctx.TextInput then
        ctx.TextInput("Label path / text filter (then RESCAN)", "", function(value)
            local _, reason = api.Rescan(value)
            if reason then notice(reason) end
        end, 128)
    end
    ctx.Button("RESCAN LOCAL DISPLAY LABELS", function() api.Rescan() end)
    for _, definition in ipairs(definitions) do
        local field = definition
        local control = {}
        controls[field.key] = control
        control.target = ctx.Dropdown(field.label .. " DISPLAY TARGET", function()
            local options = {{label="NONE", object=nil}}
            for index, item in ipairs(candidates) do
                if eligible(item.object, true) then
                    options[#options + 1] = {label=string.format("%02d | %s | %s", index, item.path, short(read(item.object, "Text") or "", 64)), object=item.object}
                end
            end
            return options
        end, function(option)
            if option.object ~= nil and not candidateSet[option.object] then notice("Reescanea y selecciona un texto de la lista."); return end
            local ok, reason = api.Bind(field.key, option.object)
            if not ok then notice(reason) end
        end)
        if field.key == "Device" then
            control.device = ctx.Dropdown("SPOOFED DEVICE (DISPLAY)", function()
                return {{label="Desktop", value="Desktop"}, {label="Mobile", value="Mobile"},
                    {label="Console", value="Console"}, {label="VR", value="VR"}}
            end, function(option)
                local ok, reason = api.SetValue(field.key, option.value)
                if not ok then notice(reason) end
            end)
        elseif ctx.TextInput then
            control.value = ctx.TextInput("SPOOFED " .. field.label .. " (DISPLAY)", states[field.key].value, function(value)
                local ok, reason = api.SetValue(field.key, value)
                if not ok then notice(reason); refresh() end
            end, field.key == "Name" and 64 or 16)
        end
        control.toggle = ctx.Button(field.label .. " SPOOF (LOCAL DISPLAY)", function()
            local ok, reason = api.SetEnabled(field.key, not states[field.key].enabled)
            if not ok then notice(reason) end
        end)
        ctx.Button("CLEAR " .. field.label .. " DISPLAY TARGET", function() api.Bind(field.key, nil) end)
    end
    ctx.Button("FORCE REFRESH BADGES",function()
        local count=0
        for key,state in pairs(states) do
            if key:match("Badge$") and state.enabled and enabled() then
                state.dirty=true
                if apply(state) then count=count+1 end
            end
        end
        refresh()
        notice("Insignias de texto locales actualizadas: "..count)
    end)
    statusLabel = ctx.Info("", 252)
    ctx.Button("STOP LOCAL DISPLAY SPOOFS / RESTORE", api.Stop)
    ctx.Info("Targets and values are session-only. Latest observed game text is restored on OFF. Missing/hidden/replaced labels, respawn or Safe Mode disable the override. It never writes Player properties, leaderstats or network requests.", 98)
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    connect(ctx.RunService.Heartbeat, function(dt)
        if not alive then return end
        if not enabled() then
            local any = false
            for _, state in pairs(states) do if state.enabled then any = true; break end end
            if any then api.Stop() end
            return
        end
        elapsed = elapsed + math.max(0, tonumber(dt) or 0)
        if elapsed < 0.1 then return end
        elapsed = 0
        local changed = false
        for _, definition in ipairs(definitions) do
            local state = states[definition.key]
            if state.target and not eligible(state.target, false) then
                release(state, true, "Destino retirado; selecciona otro texto."); changed = true
            elseif state.enabled then
                local visible, reason = eligible(state.target, true)
                if not visible then release(state, false, reason); changed = true
                else
                    local current = read(state.target, "Text")
                    if current ~= state.lastApplied then state.original, state.dirty = current, true end
                    if state.dirty or current ~= renderValue(state) then
                        local ok, failure = apply(state)
                        if not ok and state.failures >= 3 then release(state, false, failure) end
                        changed = true
                    end
                end
            end
        end
        if changed then refresh() end
    end, globalConnections)
    connect(ctx.Player.CharacterRemoving, api.Stop, globalConnections)
    connect(ctx.Player.CharacterAdded, api.Stop, globalConnections)
    api.Rescan()
    refresh()
    return api
end
)(ctx)
-- END V51 identity_extension.lua

-- BEGIN V51 replay_extension.lua
v48.v51.replay = (
-- V5.1 observed-scene replay. Render-only reconstruction, never a server killcam.
-- Uses bounded local observations and an isolated ViewportFrame/WorldModel.
function(ctx)
    local api = {}
    local player, players, run, input = ctx.Player, ctx.Players, ctx.RunService, ctx.UIS
    local settings, gui = ctx.Settings, ctx.Gui
    local CAS = game:GetService("ContextActionService")
    local alive, recording, autoDeath, focused = true, false, false, true
    local history, descriptors, sourceIds, staticMap = {}, {}, {}, {}
    local connections, overlayConnections, controls = {}, {}, {}
    local nextId, sampleAccumulator, statusAccumulator = 0, 0, 0
    local playback, deathConnection, characterChildConnection, status, refresh, stopPlayback
    local lastCamera, lastSampleTime, observationRadius = nil, nil, nil
    local session = 0
    local leaseName = "PrivateHubV51SceneReplay_" .. tostring(math.floor(os.clock() * 1000000))
    local LIMIT = {seconds = 6, samples = 61, hz = 10, actors = 8, actorParts = 32,
        descriptors = 512, mapParts = 240, scanParts = 480}
    if settings.V51ReplayRadius == nil then settings.V51ReplayRadius = 150 end
    if settings.V51ReplaySpeed == nil then settings.V51ReplaySpeed = 1 end

    local function finite(value)
        return type(value) == "number" and value == value and math.abs(value) < math.huge
    end
    local function clamp(value, lower, upper) return math.max(lower, math.min(upper, value)) end
    local function number(key, lower, upper, fallback)
        local value = settings[key]
        return finite(value) and clamp(value, lower, upper) or fallback
    end
    local function validFrame(value)
        if typeof(value) ~= "CFrame" then return false end
        for _, component in ipairs({value:GetComponents()}) do if not finite(component) then return false end end
        return true
    end
    local function validVector(value)
        return typeof(value) == "Vector3" and finite(value.X) and finite(value.Y) and finite(value.Z)
    end
    local function permitted()
        return alive and ctx.Active() and ctx.Enabled() and focused
            and (not ctx.WindowFocused or ctx.WindowFocused())
    end
    local function tell(message, isError)
        if ctx.Record then ctx.Record("V5.1 Replay: " .. tostring(message), isError) end
        if ctx.Notify then ctx.Notify(tostring(message)) end
    end
    local function disconnect(list)
        for _, connection in ipairs(list) do pcall(function() connection:Disconnect() end) end
        for i = #list, 1, -1 do list[i] = nil end
    end
    local function disposeDescription(description)
        if description.prototype then pcall(function() description.prototype:Destroy() end); description.prototype = nil end
    end
    local function clearBuffer()
        for _, description in pairs(descriptors) do disposeDescription(description) end
        for _, description in ipairs(staticMap) do disposeDescription(description) end
        history, descriptors, sourceIds, staticMap = {}, {}, {}, {}
        sampleAccumulator, lastSampleTime, lastCamera, observationRadius = 0, nil, nil, nil
    end
    local function count(tableValue)
        local n = 0
        for _ in pairs(tableValue) do n = n + 1 end
        return n
    end
    local function bufferedSeconds()
        return #history > 1 and math.max(0, history[#history].time - history[1].time) or 0
    end
    local function connect(signal, callback, temporary)
        local connection = signal:Connect(function(...)
            if not alive or not ctx.Active() then return end
            local ok, err = pcall(callback, ...)
            if not ok then
                recording = false
                if stopPlayback then stopPlayback(false) end
                clearBuffer()
                tell("Reproduccion detenida: " .. tostring(err), true)
                if refresh then refresh() end
            end
        end)
        local list = temporary and overlayConnections or connections
        list[#list + 1] = connection
        if not temporary and ctx.Track then ctx.Track(connection) end
        return connection
    end

    -- Instance.fromExisting copies the object's properties WITHOUT descendants.
    -- Retain a capture-time, unparented BasePart template when supported. The
    -- fallback uses whitelisted primitive/SpecialMesh properties only.
    local function childlessCopy(part)
        if type(Instance.fromExisting) ~= "function" then return nil end
        local ok, copy = pcall(Instance.fromExisting, part)
        if not ok or not copy then return nil end
        if not copy:IsA("BasePart") or #copy:GetChildren() ~= 0 then
            pcall(function() copy:Destroy() end); return nil
        end
        copy.Parent = nil
        return copy
    end
    local function describe(part, preserveGeometry)
        if not part or not part:IsA("BasePart") or part:IsA("Terrain") or not part.Parent
            or not validFrame(part.CFrame) or not validVector(part.Size) then return nil end
        if part.Size.X <= 0 or part.Size.Y <= 0 or part.Size.Z <= 0 then return nil end
        local transparency = tonumber(part.Transparency) or 0
        local localTransparency = tonumber(part.LocalTransparencyModifier) or 0
        if not finite(localTransparency) then return nil end
        transparency = 1 - (1 - transparency) * (1 - clamp(localTransparency, 0, 1))
        if not finite(transparency) or transparency >= 0.99 then return nil end
        local out = {size = part.Size, color = part.Color, material = part.Material,
            transparency = clamp(transparency, 0, 1), frame = part.CFrame, shape = nil, mesh = nil}
        if part:IsA("Part") then out.shape = part.Shape end
        local mesh = part:FindFirstChildOfClass("SpecialMesh")
        if mesh then
            out.mesh = {MeshType = mesh.MeshType, MeshId = mesh.MeshId, TextureId = mesh.TextureId,
                Scale = mesh.Scale, Offset = mesh.Offset, VertexColor = mesh.VertexColor}
        end
        if preserveGeometry then out.prototype = childlessCopy(part) end
        return out
    end

    local function createRenderPart(description, parent, name)
        local part = description.prototype and childlessCopy(description.prototype) or Instance.new("Part")
        part.Name = name
        part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
        part.CastShadow = false
        part.Size, part.CFrame = description.size, description.frame
        part.Transparency = description.transparency
        part.LocalTransparencyModifier = 0
        if description.color then part.Color = description.color end
        if description.material then part.Material = description.material end
        if description.shape then part.Shape = description.shape end
        if description.mesh then
            local mesh = Instance.new("SpecialMesh")
            for key, value in pairs(description.mesh) do
                if value ~= nil then pcall(function() mesh[key] = value end) end
            end
            mesh.Parent = part
        end
        part.Parent = parent
        return part
    end

    local function rootOf(character)
        return character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)
    end
    local function snapshotMap(center, radius)
        for _, description in ipairs(staticMap) do disposeDescription(description) end
        staticMap = {}
        local exclude = {}
        for _, candidate in ipairs(players:GetPlayers()) do
            if candidate.Character then exclude[#exclude + 1] = candidate.Character end
        end
        if workspace.CurrentCamera then exclude[#exclude + 1] = workspace.CurrentCamera end
        local params = OverlapParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = exclude
        params.MaxParts = LIMIT.scanParts
        local ok, parts = pcall(function()
            return workspace:GetPartBoundsInRadius(center, radius, params)
        end)
        if not ok or type(parts) ~= "table" then return end
        local candidates = {}
        for index = 1, math.min(#parts, LIMIT.scanParts) do
            local part = parts[index]
            if part:IsA("BasePart") and part.Anchored and part.CanCollide
                and validVector(part.Position) then
                local ignored = false
                for _, object in ipairs(exclude) do if part:IsDescendantOf(object) then ignored = true; break end end
                if not ignored then candidates[#candidates + 1] = part end
            end
        end
        table.sort(candidates, function(a, b) return (a.Position - center).Magnitude < (b.Position - center).Magnitude end)
        for _, part in ipairs(candidates) do
            local description = describe(part, true)
            if description then staticMap[#staticMap + 1] = description end
            if #staticMap >= LIMIT.mapParts then break end
        end
    end

    local function pruneDescriptors()
        local used = {}
        for _, sample in ipairs(history) do for id in pairs(sample.parts) do used[id] = true end end
        for id, description in pairs(descriptors) do
            if not used[id] then disposeDescription(description); descriptors[id] = nil end
        end
        for source, id in pairs(sourceIds) do
            if not used[id] or not source.Parent then sourceIds[source] = nil end
        end
    end

    local function capture()
        local camera = workspace.CurrentCamera
        if not camera or not validFrame(camera.CFrame) or not finite(camera.FieldOfView) then return false end
        local now = os.clock()
        if not finite(now) then return false end
        -- No interpolation across unobserved pauses or a changed live camera.
        if lastSampleTime and (now <= lastSampleTime or now - lastSampleTime > 0.5 or camera ~= lastCamera) then
            clearBuffer()
        end
        lastSampleTime, lastCamera = now, camera
        local center = camera.CFrame.Position
        local ownRoot = rootOf(player.Character)
        if ownRoot and ownRoot:IsA("BasePart") and validVector(ownRoot.Position) then center = ownRoot.Position end
        if #history == 0 then
            observationRadius = number("V51ReplayRadius", 50, 400, 150)
            snapshotMap(center, observationRadius)
        end
        local candidates = {}
        for _, candidate in ipairs(players:GetPlayers()) do
            local character = candidate.Character
            local root = rootOf(character)
            if character and character.Parent and root and root:IsA("BasePart") and validVector(root.Position) then
                local distance = (root.Position - center).Magnitude
                if candidate == player or distance <= observationRadius then
                    candidates[#candidates + 1] = {player = candidate, character = character,
                        distance = candidate == player and -1 or distance}
                end
            end
        end
        table.sort(candidates, function(a, b)
            if a.distance == b.distance then return a.player.UserId < b.player.UserId end
            return a.distance < b.distance
        end)
        local sample = {time = now, camera = camera.CFrame, fov = camera.FieldOfView,
            parts = {}, actors = 0}
        local usedSources, descriptorCount = {}, count(descriptors)
        for actorIndex = 1, math.min(#candidates, LIMIT.actors) do
            local actor, captured = candidates[actorIndex], 0
            local descendants = actor.character:GetDescendants()
            for index = 1, math.min(#descendants, 256) do
                local part = descendants[index]
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                    local id = sourceIds[part]
                    local description = describe(part, not id and descriptorCount < LIMIT.descriptors)
                    if description then
                        if not id and descriptorCount < LIMIT.descriptors then
                            nextId = nextId + 1; id = nextId
                            sourceIds[part], descriptors[id] = id, description
                            descriptorCount = descriptorCount + 1
                        end
                        if id and descriptors[id] then
                            usedSources[part] = true
                            sample.parts[id] = {frame = part.CFrame, transparency = description.transparency}
                            captured = captured + 1
                        end
                    end
                end
                if captured >= LIMIT.actorParts then break end
            end
            if captured > 0 then sample.actors = sample.actors + 1 end
        end
        for source in pairs(sourceIds) do if not usedSources[source] then sourceIds[source] = nil end end
        history[#history + 1] = sample
        while #history > LIMIT.samples or (#history > 1 and now - history[1].time > LIMIT.seconds + 0.00001) do
            table.remove(history, 1)
        end
        pruneDescriptors()
        return true
    end

    local function button(parent, text, x, width, callback)
        local control = Instance.new("TextButton")
        control.Size = UDim2.new(0, width, 0, 32)
        control.Position = UDim2.new(0, x, 0, 10)
        control.Text, control.TextColor3 = text, Color3.new(1, 1, 1)
        control.TextSize, control.Font = 13, Enum.Font.GothamBold
        control.BackgroundColor3, control.BorderSizePixel = Color3.fromRGB(40, 45, 59), 0
        control.ZIndex, control.Parent = 204, parent
        connect(control.Activated, callback, true)
        return control
    end

    local function renderTime()
        if not playback then return end
        local clip, time = playback.clip, playback.time
        local targetTime = clip[1].time + time
        local low = 1
        while low < #clip and clip[low + 1].time <= targetTime do low = low + 1 end
        local a, b = clip[low], clip[math.min(#clip, low + 1)]
        local interval = b.time - a.time
        local alpha = interval > 0 and clamp((targetTime - a.time) / interval, 0, 1) or 0
        if (b.camera.Position - a.camera.Position).Magnitude > 60 then alpha = 0 end
        playback.camera.CFrame = a.camera:Lerp(b.camera, alpha)
        playback.camera.FieldOfView = clamp(a.fov + (b.fov - a.fov) * alpha, 1, 120)
        for id, part in pairs(playback.parts) do
            local first, second = a.parts[id], b.parts[id]
            if first then
                local blend = second and (second.frame.Position - first.frame.Position).Magnitude <= 60
                part.CFrame = blend and first.frame:Lerp(second.frame, alpha) or first.frame
                part.Transparency = blend and (first.transparency + (second.transparency - first.transparency) * alpha)
                    or first.transparency
            else part.Transparency = 1 end
        end
        playback.progress.Size = UDim2.new(playback.duration > 0 and time / playback.duration or 0, 0, 1, 0)
        playback.timeLabel.Text = string.format("%.1f / %.1f s | %.2gx | %s", time, playback.duration,
            number("V51ReplaySpeed", 0.25, 2, 1), playback.paused and "PAUSED" or "PLAYING")
        playback.pauseButton.Text = playback.paused and "PLAY" or "PAUSE"
    end

    stopPlayback = function(resume)
        local old = playback
        playback = nil
        disconnect(overlayConnections)
        pcall(function() CAS:UnbindAction(leaseName) end)
        if old then
            pcall(function() old.overlay:Destroy() end)
            if old.claimed and ctx.EndReplay then pcall(ctx.EndReplay) end
            if recording and resume ~= false then clearBuffer() end
        end
        if refresh then refresh() end
    end

    function api.StopPlayback() session = session + 1; stopPlayback(true) end
    function api.StartRecording(value)
        value = value == true
        if value and not permitted() then tell("Sal de SAFE MODE / TEST MODE para grabar."); return false end
        if value ~= recording then
            session = session + 1
            if playback then stopPlayback(false) end
            recording = value
            if value then
                clearBuffer()
                local ok, result = pcall(capture)
                if not ok then recording = false; clearBuffer(); tell(result, true); return false end
            end
        end
        if refresh then refresh() end
        return true
    end

    function api.Seek(seconds)
        if not playback or not finite(seconds) then return false end
        playback.time, playback.paused = clamp(seconds, 0, playback.duration), true
        renderTime()
        return true
    end
    function api.TogglePause()
        if not playback then return false end
        if playback.paused and playback.time >= playback.duration then playback.time = 0 end
        playback.paused = not playback.paused
        renderTime()
        return true
    end
    function api.SetSpeed(value)
        if not finite(value) then return false end
        settings.V51ReplaySpeed = clamp(value, 0.25, 2)
        if playback then renderTime() end
        if refresh then refresh() end
        return true
    end

    local function beginPlayback()
        if not permitted() then tell("Sal de SAFE MODE / TEST MODE para reproducir."); return false end
        if #history < 2 or bufferedSeconds() <= 0 then tell("Activa RECORD y espera al menos dos muestras."); return false end
        if playback then stopPlayback(false) end
        local claimed = false
        if ctx.BeginReplay then
            local ok, accepted = pcall(ctx.BeginReplay)
            if not ok then
                if ctx.EndReplay then pcall(ctx.EndReplay) end
                tell("No se pudo reservar la reproduccion: " .. tostring(accepted), true); return false
            end
            if accepted == false then tell("No se pudo reservar la reproduccion."); return false end
            claimed = true
        end
        playback = {claimed = claimed, clip = {}, parts = {}, time = 0, paused = false}
        for index, sample in ipairs(history) do playback.clip[index] = sample end
        playback.duration = bufferedSeconds()
        local overlay = Instance.new("Frame")
        playback.overlay = overlay
        overlay.Name, overlay.Size, overlay.Position = "V51SceneReplay", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0)
        overlay.BackgroundColor3, overlay.BorderSizePixel = Color3.fromRGB(12, 14, 20), 0
        overlay.Active, overlay.ZIndex, overlay.Parent = true, 200, gui
        local viewport = Instance.new("ViewportFrame")
        viewport.Name, viewport.Size = "RecordedScene", UDim2.new(1, 0, 1, -120)
        viewport.Position, viewport.BackgroundColor3 = UDim2.fromOffset(0, 50), Color3.fromRGB(25, 29, 38)
        viewport.Ambient, viewport.LightColor = Color3.fromRGB(185, 185, 185), Color3.new(1, 1, 1)
        viewport.LightDirection = Vector3.new(-1, -1, -1)
        viewport.BorderSizePixel, viewport.Active, viewport.ZIndex, viewport.Parent = 0, true, 201, overlay
        playback.world = Instance.new("WorldModel", viewport)
        playback.world.Name = "RecordedObjects"
        playback.camera = Instance.new("Camera", viewport)
        playback.camera.CameraType = Enum.CameraType.Scriptable
        viewport.CurrentCamera = playback.camera
        for id, description in pairs(descriptors) do
            playback.parts[id] = createRenderPart(description, playback.world, "ObservedPart_" .. tostring(id))
        end
        for index, description in ipairs(staticMap) do createRenderPart(description, playback.world, "StaticMap_" .. tostring(index)) end
        playback.pauseButton = button(overlay, "PAUSE", 10, 78, api.TogglePause)
        button(overlay, "-0.5 s", 96, 78, function() if playback then api.Seek(playback.time - 0.5) end end)
        button(overlay, "+0.5 s", 182, 78, function() if playback then api.Seek(playback.time + 0.5) end end)
        button(overlay, "SPEED", 268, 78, function()
            local current = number("V51ReplaySpeed", 0.25, 2, 1)
            api.SetSpeed(current < 0.5 and 0.5 or current < 1 and 1 or current < 2 and 2 or 0.25)
        end)
        local close = button(overlay, "STOP / RETURN", 354, 136, function() stopPlayback(true) end)
        close.AnchorPoint, close.Position = Vector2.new(1, 0), UDim2.new(1, -10, 0, 10)
        close.BackgroundColor3 = Color3.fromRGB(150, 40, 65)
        local timeLabel = Instance.new("TextLabel", overlay)
        playback.timeLabel = timeLabel
        timeLabel.Size, timeLabel.Position = UDim2.new(1, -20, 0, 20), UDim2.new(0, 10, 1, -66)
        timeLabel.BackgroundTransparency, timeLabel.TextColor3, timeLabel.TextSize, timeLabel.ZIndex = 1, Color3.new(1, 1, 1), 13, 204
        local seek = Instance.new("TextButton", overlay)
        seek.Name, seek.Size, seek.Position = "ReplaySeek", UDim2.new(1, -20, 0, 14), UDim2.new(0, 10, 1, -43)
        seek.Text, seek.BackgroundColor3, seek.BorderSizePixel, seek.ZIndex = "", Color3.fromRGB(60, 65, 80), 0, 204
        playback.progress = Instance.new("Frame", seek)
        playback.progress.BackgroundColor3, playback.progress.BorderSizePixel = Color3.fromRGB(255, 75, 110), 0
        playback.progress.ZIndex = 205
        local function seekAt(x)
            if not playback or seek.AbsoluteSize.X <= 0 then return end
            api.Seek(clamp((x - seek.AbsolutePosition.X) / seek.AbsoluteSize.X, 0, 1) * playback.duration)
        end
        connect(seek.InputBegan, function(event)
            if event.UserInputType == Enum.UserInputType.MouseButton1 or event.UserInputType == Enum.UserInputType.Touch then
                playback.drag = event; seekAt(event.Position.X)
            end
        end, true)
        connect(input.InputChanged, function(event)
            if not playback or not playback.drag then return end
            if event == playback.drag or (playback.drag.UserInputType == Enum.UserInputType.MouseButton1
                and event.UserInputType == Enum.UserInputType.MouseMovement) then seekAt(event.Position.X) end
        end, true)
        connect(input.InputEnded, function(event)
            if playback and playback.drag and (event == playback.drag or event.UserInputType == Enum.UserInputType.MouseButton1) then playback.drag = nil end
        end, true)
        local caption = Instance.new("TextLabel", overlay)
        caption.Size, caption.Position = UDim2.new(1, -20, 0, 24), UDim2.new(0, 10, 1, -27)
        caption.BackgroundTransparency, caption.TextColor3 = 1, Color3.fromRGB(220, 220, 230)
        caption.TextSize, caption.ZIndex, caption.TextWrapped = 11, 204, true
        caption.Text = "LOCAL SCENE REPLAY | reconstruccion parcial | la partida sigue en vivo detras"
        CAS:BindActionAtPriority(leaseName, function()
            return playback and Enum.ContextActionResult.Sink or Enum.ContextActionResult.Pass
        end, false, 3200, Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
            Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Space, Enum.KeyCode.LeftShift, Enum.KeyCode.LeftControl,
            Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right)
        renderTime()
        refresh()
        return true
    end

    function api.Play()
        local ok, result = pcall(beginPlayback)
        if not ok then stopPlayback(false); tell("No se pudo construir el replay: " .. tostring(result), true); return false end
        return result
    end
    function api.Clear()
        stopPlayback(false)
        clearBuffer()
        if refresh then refresh() end
    end
    function api.GetState()
        return {recording = recording, playing = playback ~= nil, paused = playback and playback.paused or false,
            samples = #history, seconds = bufferedSeconds(), descriptors = count(descriptors), mapParts = #staticMap,
            actors = #history > 0 and history[#history].actors or 0,
            position = playback and playback.time or 0, duration = playback and playback.duration or 0,
            autoDeath = autoDeath}
    end
    function api.Stop()
        recording, autoDeath = false, false
        session = session + 1
        stopPlayback(false)
        clearBuffer()
        if refresh then refresh() end
    end
    function api.Destroy()
        if not alive then return end
        api.Stop(); alive = false
        disconnect(connections)
        if deathConnection then deathConnection:Disconnect(); deathConnection = nil end
        if characterChildConnection then characterChildConnection:Disconnect(); characterChildConnection = nil end
    end
    if ctx.RegisterCleanup then ctx.RegisterCleanup(api.Destroy) end

    local function attachDeath(character)
        if deathConnection then deathConnection:Disconnect(); deathConnection = nil end
        if characterChildConnection then characterChildConnection:Disconnect(); characterChildConnection = nil end
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local function watchHumanoid(value)
            if not alive or player.Character ~= character or not value:IsA("Humanoid") then return end
            if characterChildConnection then characterChildConnection:Disconnect(); characterChildConnection = nil end
            if deathConnection then deathConnection:Disconnect() end
            deathConnection = value.Died:Connect(function()
                local captured = session
                if autoDeath and recording and permitted() then
                    task.defer(function()
                        if captured == session and autoDeath and recording and permitted() and not playback then api.Play() end
                    end)
                end
            end)
        end
        if humanoid then watchHumanoid(humanoid)
        elseif character then characterChildConnection = character.ChildAdded:Connect(watchHumanoid) end
    end

    refresh = function()
        if controls.record then controls.record.Text = "RECORD LOCAL SCENE: " .. (recording and "ON" or "OFF") end
        if controls.death then controls.death.Text = "AUTO SCENE REPLAY ON LOCAL DEATH: " .. (autoDeath and "ON" or "OFF") end
        if status and status.Parent then
            local state = api.GetState()
            status.Text = string.format("LOCAL ONLY | %.1f s | %d samples | %d observed players | %d static map parts\n%s",
                state.seconds, state.samples, state.actors, state.mapParts,
                playback and "PLAYBACK: recording paused; STOP / RETURN returns to live game" or
                recording and "RECORDING: bounded local poses; not server truth" or "RECORD OFF: no new samples")
        end
    end

    ctx.SetPage("Visuals")
    ctx.SetPage("LEGIT")
    ctx.Info("V5.1 LOCAL SCENE REPLAY", 28)
    status = ctx.Info("RECORD OFF", 88)
    controls.record = ctx.Button("RECORD LOCAL SCENE: OFF", function() api.StartRecording(not recording) end)
    ctx.Button("PLAY LOCAL SCENE REPLAY", api.Play)
    ctx.Button("PAUSE / RESUME LOCAL SCENE REPLAY", api.TogglePause)
    ctx.Button("STOP LOCAL SCENE REPLAY", function() stopPlayback(true) end)
    ctx.Button("CLEAR LOCAL SCENE RECORDING", api.Clear)
    controls.death = ctx.Button("AUTO SCENE REPLAY ON LOCAL DEATH: OFF", function()
        if not autoDeath and not permitted() then tell("Sal de SAFE MODE / TEST MODE primero."); return end
        autoDeath = not autoDeath; refresh()
    end)
    ctx.Slider("V51ReplayRadius", "Scene observation radius (next recording)", 50, 400, 25, " studs")
    ctx.Slider("V51ReplaySpeed", "Local scene playback speed", 0.25, 2, 0.25, "x")
    ctx.Info("Hasta 6 s a 10 Hz, 8 jugadores y 32 piezas por avatar. Reproduce poses y camara en una escena separada. Geometria mediante fromExisting si existe; en su ausencia usa formas aproximadas. Mapa estatico, sin audio, particulas, proyectiles ni mundo no replicado.", 130)
    ctx.Info("La partida real sigue activa mientras revisas. STOP / RETURN cierra la vista. El replay completo de una baja del servidor sigue necesitando datos del juego. Activar RECORD no enciende AUTO DEATH.", 96)
    connect(run.RenderStepped, function(dt)
        if not finite(dt) or dt <= 0 then return end
        if not permitted() then
            if recording or playback then api.Stop() end
            return
        end
        if playback then
            if not playback.paused and not input:GetFocusedTextBox() then
                playback.time = math.min(playback.duration, playback.time + math.min(dt, 0.25) * number("V51ReplaySpeed", 0.25, 2, 1))
                if playback.time >= playback.duration then playback.paused = true end
                renderTime()
            end
        elseif recording then
            sampleAccumulator = sampleAccumulator + dt
            if sampleAccumulator >= 1 / LIMIT.hz then
                sampleAccumulator = sampleAccumulator % (1 / LIMIT.hz)
                capture()
            end
        end
        statusAccumulator = statusAccumulator + dt
        if statusAccumulator >= 0.5 then statusAccumulator = 0; refresh() end
    end)
    connect(input.WindowFocusReleased, function() focused = false; api.Stop() end)
    connect(input.WindowFocused, function() focused = true end)
    connect(player.CharacterAdded, function(character) attachDeath(character) end)
    connect(player.CharacterRemoving, function()
        if deathConnection then deathConnection:Disconnect(); deathConnection = nil end
        if characterChildConnection then characterChildConnection:Disconnect(); characterChildConnection = nil end
        -- Existing observations remain meaningful across respawn; source IDs never
        -- bridge distinct parts. Root lifecycle may stop playback independently.
    end)
    attachDeath(player.Character)
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    refresh()
    return api
end
)(ctx)
-- END V51 replay_extension.lua


-- Local cosmetics: display-only geometry and a separate animated preview.
-- BEGIN V51 COSMETICS appearance_extension.lua
v48.v51.appearance = (
-- Local camera-model cosmetics. Copies only visual objects; no entitlement or network calls.
function(ctx)
    local api = {}
    local alive, target, targetCamera = true, nil, nil
    local selected = {Skin=nil, Wrap=nil, Charm=nil}
    local enabled = {Skin=false, Wrap=false, Charm=false}
    local wrapPreset, charmKind, customColor = "Gold", "Orb", Color3.fromRGB(0, 200, 220)
    local roots, hidden, connections, controls = {}, {}, {}, {}
    local appearance, charm, refresh, statusLabel
    local statusText, lastError = "OFF. Select a camera weapon model explicitly.", nil
    local scanFilter, scanTruncated, approximate = "", false, 0
    local elapsed = 0
    local PREFIX = "PH51_LocalCosmetics_" .. tostring({}):gsub("[^%w]", "")
    local LIMIT = {nodes=2048, models=40, descendants=512, parts=128, visualChildren=24}
    local defaults = {V51CharmX=0.7, V51CharmY=-0.7, V51CharmZ=0, V51CharmSize=0.35}
    for key, value in pairs(defaults) do if ctx.Settings[key] == nil then ctx.Settings[key] = value end end
    local presets = {
        Gold={color=Color3.fromRGB(235,183,52), material=Enum.Material.Metal},
        Carbon={color=Color3.fromRGB(30,33,38), material=Enum.Material.SmoothPlastic},
        Ice={color=Color3.fromRGB(110,220,255), material=Enum.Material.Glass},
        Neon={color=Color3.fromRGB(140,75,255), material=Enum.Material.Neon},
        Custom={color=customColor, material=Enum.Material.SmoothPlastic}
    }
    local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
    local function number(key, low, high, fallback)
        local n=ctx.Settings[key]; return finite(n) and math.max(low,math.min(high,n)) or fallback
    end
    local function frameOK(cf)
        if typeof(cf)~="CFrame" then return false end
        local values={cf:GetComponents()}; if #values~=12 then return false end
        for _,n in ipairs(values) do if not finite(n) then return false end end
        return true
    end
    local function vectorOK(v)
        return typeof(v)=="Vector3" and finite(v.X) and finite(v.Y) and finite(v.Z)
            and v.X>0 and v.Y>0 and v.Z>0 and math.max(v.X,v.Y,v.Z)<=1000
    end
    local function read(object,key)
        local ok,value=pcall(function() return object[key] end); if ok then return value end
    end
    local function write(object,key,value)
        if value==nil then return false end
        return pcall(function() object[key]=value end)
    end
    local function camera() return ctx.GetCamera and ctx.GetCamera() or workspace.CurrentCamera end
    local function path(object)
        if not object then return "NONE" end
        local ok,name=pcall(function() return object:GetFullName() end)
        return ok and tostring(name):sub(1,150) or tostring(object.Name)
    end
    local function report(message,notify)
        statusText=tostring(message)
        if statusLabel and statusLabel.Parent then statusLabel.Text=statusText end
        if notify and ctx.Notify then ctx.Notify(statusText) end
    end
    local function owned(object)
        for root in pairs(roots) do if object==root or object:IsDescendantOf(root) then return true end end
        return false
    end
    local function characterObject(object)
        for _,player in ipairs(ctx.Players:GetPlayers()) do
            local character=player.Character
            if character and (object==character or object:IsDescendantOf(character) or character:IsDescendantOf(object)) then return true end
        end
        return false
    end
    local function inspect(model)
        if not model or not model.Parent or not model:IsA("Model") or owned(model) or characterObject(model) then
            return nil,"Choose an available visual Model; player characters are excluded."
        end
        local queue,head,seen,parts={model},1,0,{}
        while head<=#queue do
            local object=queue[head];head=head+1
            for _,child in ipairs(object:GetChildren()) do
                seen=seen+1
                if seen>LIMIT.descendants then return nil,"Model exceeds the 512-object limit." end
                if child:IsA("BasePart") and not child:IsA("Terrain") then
                    if not frameOK(child.CFrame) or not vectorOK(child.Size) then return nil,"Model contains invalid geometry." end
                    parts[#parts+1]=child
                    if #parts>LIMIT.parts then return nil,"Model exceeds the 128-part limit." end
                end
                queue[#queue+1]=child
            end
        end
        if #parts==0 then return nil,"Model has no compatible visible geometry." end
        local ok,pivot=pcall(function() return model:GetPivot() end)
        if not ok or not frameOK(pivot) then return nil,"Model has no finite pivot." end
        return parts,pivot
    end
    local function targetOK(model)
        local cam=camera()
        if not cam or not cam.Parent or not model or not model:IsDescendantOf(cam) then
            return nil,"Select a Model underneath the current camera."
        end
        return inspect(model)
    end
    local function sourceOK(model)
        if not model then return nil,"Select a visual source model first." end
        local cam,storage=camera(),ctx.ReplicatedStorage
        if not ((cam and model:IsDescendantOf(cam)) or (storage and model:IsDescendantOf(storage))) then
            return nil,"Sources must be existing camera or ReplicatedStorage models."
        end
        if target and (model==target or model:IsDescendantOf(target) or target:IsDescendantOf(model)) then
            return nil,"Source and target must be separate models."
        end
        return inspect(model)
    end
    local function restoreHidden()
        for part,saved in pairs(hidden) do
            if part.Parent then
                pcall(function()
                    if part.LocalTransparencyModifier==saved.last then part.LocalTransparencyModifier=saved.raw end
                end)
            end
        end
        hidden={}
    end
    local function destroyRender(render)
        if render and render.model then
            roots[render.model]=nil
            pcall(function() render.model:Destroy() end)
        end
    end
    local function destroyAppearance()
        destroyRender(appearance);appearance=nil;restoreHidden()
    end
    local function destroyCharm() destroyRender(charm);charm=nil end
    local function controlsRefresh() if refresh then refresh() end end
    function api.Stop()
        enabled.Skin,enabled.Wrap,enabled.Charm=false,false,false
        destroyAppearance();destroyCharm()
        target,targetCamera=nil,nil
        selected.Skin,selected.Wrap,selected.Charm=nil,nil,nil
        approximate=0
        report("OFF. Local cosmetic copies removed; owned visibility overrides restored.")
        controlsRefresh()
    end
    function api.Destroy()
        if not alive then return end
        api.Stop();alive=false
        for _,connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        connections={}
    end
    if ctx.RegisterCleanup then ctx.RegisterCleanup(api.Destroy) end
    local function allowed()
        return alive and ctx.Active() and ctx.Enabled()
    end
    local function copyLeaf(object)
        if type(Instance.fromExisting)~="function" then return nil end
        local ok,copy=pcall(Instance.fromExisting,object)
        if not ok or not copy or copy==object then return nil end
        if copy.ClassName~=object.ClassName or #copy:GetChildren()~=0 then pcall(function() copy:Destroy() end);return nil end
        copy.Parent=nil
        return copy
    end
    local function copyVisual(child,parent)
        local class=child.ClassName
        if class~="SpecialMesh" and class~="SurfaceAppearance" and class~="Decal" and class~="Texture" then return false end
        local copy=copyLeaf(child)
        if not copy and class~="SurfaceAppearance" then
            copy=Instance.new(class)
            local fields=class=="SpecialMesh" and {"MeshType","MeshId","TextureId","Scale","Offset","VertexColor"}
                or {"Texture","Color3","Transparency","Face","StudsPerTileU","StudsPerTileV","OffsetStudsU","OffsetStudsV"}
            for _,key in ipairs(fields) do write(copy,key,read(child,key)) end
        end
        if not copy then return false end
        copy.Parent=parent
        return true
    end
    local function copyPart(part)
        local copy=copyLeaf(part)
        local fallback=not copy and part.ClassName~="Part"
        if not copy then
            copy=Instance.new("Part")
            if part.ClassName=="Part" then write(copy,"Shape",read(part,"Shape")) end
        end
        copy.Name="Cosmetic_"..part.Name
        copy.Size,copy.CFrame=part.Size,part.CFrame
        for _,key in ipairs({"Color","Material","MaterialVariant","Reflectance","Transparency"}) do write(copy,key,read(part,key)) end
        copy.LocalTransparencyModifier=0
        copy.Anchored,copy.CanCollide,copy.CanTouch,copy.CanQuery=true,false,false,false
        copy.CastShadow=false
        local copied,missing=0,0
        for _,child in ipairs(part:GetChildren()) do
            if copied>=LIMIT.visualChildren then break end
            if copyVisual(child,copy) then copied=copied+1
            elseif child:IsA("SurfaceAppearance") then missing=missing+1 end
        end
        return copy,fallback,missing
    end
    local function stripAppearance(part)
        if part:IsA("MeshPart") then write(part,"TextureID","") end
        for _,child in ipairs(part:GetChildren()) do
            if child:IsA("SpecialMesh") then write(child,"TextureId","")
            elseif child:IsA("SurfaceAppearance") or child:IsA("Texture") or child:IsA("Decal") then child:Destroy() end
        end
    end
    local function surfaceSource()
        local parts,reason=sourceOK(selected.Wrap)
        if not parts then return nil,reason end
        for _,part in ipairs(parts) do
            if (read(part,"Transparency") or 0)<0.99 and (read(part,"LocalTransparencyModifier") or 0)<0.99 then return part end
        end
        return nil,"Wrap source has no visible part."
    end
    local function applyWrap(part,source)
        stripAppearance(part)
        if wrapPreset=="Source" then
            for _,key in ipairs({"Color","Material","MaterialVariant","Reflectance"}) do write(part,key,read(source,key)) end
            local tex=read(source,"TextureID")
            local mesh=source:FindFirstChildOfClass("SpecialMesh")
            if (not tex or tex=="") and mesh then tex=read(mesh,"TextureId") end
            if tex and tex~="" then
                if part:IsA("MeshPart") then write(part,"TextureID",tex)
                else local ownMesh=part:FindFirstChildOfClass("SpecialMesh"); if ownMesh then write(ownMesh,"TextureId",tex) end end
            end
            local copied=0
            for _,child in ipairs(source:GetChildren()) do
                if copied>=LIMIT.visualChildren then break end
                if child.ClassName~="SpecialMesh" and copyVisual(child,part) then copied=copied+1 end
            end
        else
            local preset=presets[wrapPreset]
            part.Color=wrapPreset=="Custom" and customColor or preset.color
            part.Material=preset.material
            write(part,"MaterialVariant","")
            part.Reflectance=wrapPreset=="Gold" and 0.18 or 0
        end
    end
    local function buildRender(source,wrap)
        local parts,pivot=inspect(source)
        if not parts then return nil,pivot end
        local wrapSource,reason
        if wrap and wrapPreset=="Source" then wrapSource,reason=surfaceSource();if not wrapSource then return nil,reason end end
        local render={model=Instance.new("Model"),parts={},fallbacks=0,missingSurfaces=0}
        render.model.Name=PREFIX.."Appearance"
        roots[render.model]=true
        local ok,err=pcall(function()
            for _,part in ipairs(parts) do
                local transparency=read(part,"Transparency") or 0
                local localTransparency=read(part,"LocalTransparencyModifier") or 0
                if source==target and hidden[part] then localTransparency=hidden[part].raw end
                if not finite(transparency) or not finite(localTransparency) then error("Invalid source visibility.") end
                local effective=1-(1-math.max(0,math.min(1,transparency)))*(1-math.max(0,math.min(1,localTransparency)))
                -- A wrap copies every target part, including parts that can become visible later.
                if source==target or effective<0.99 then
                    local copy,fallback,missing=copyPart(part)
                    copy.Parent=render.model
                    render.missingSurfaces=render.missingSurfaces+missing
                    copy.Transparency=source==target and transparency or effective
                    copy.LocalTransparencyModifier=source==target and localTransparency or 0
                    if wrap then applyWrap(copy,wrapSource) end
                    render.parts[#render.parts+1]={copy=copy,source=part,relative=pivot:ToObjectSpace(part.CFrame),size=part.Size}
                    if fallback then render.fallbacks=render.fallbacks+1 end
                end
            end
            if #render.parts==0 then error("The chosen model has no visible parts.") end
        end)
        if not ok then destroyRender(render);return nil,tostring(err) end
        return render
    end
    local function updateHidden(parts)
        local present={}
        for _,part in ipairs(parts) do
            present[part]=true
            local current=read(part,"LocalTransparencyModifier")
            if not finite(current) then return false,"Target visibility value is invalid." end
            local saved=hidden[part]
            if not saved then saved={raw=current,last=1};hidden[part]=saved
            elseif current~=saved.last then saved.raw=current end
            local ok=write(part,"LocalTransparencyModifier",1)
            if not ok or read(part,"LocalTransparencyModifier")~=1 then return false,"Game rejected the local visibility override." end
        end
        for part,saved in pairs(hidden) do
            if not present[part] then
                if part.Parent and read(part,"LocalTransparencyModifier")==saved.last then write(part,"LocalTransparencyModifier",saved.raw) end
                hidden[part]=nil
            end
        end
        return true
    end
    local function followAppearance(render)
        local pivot=target:GetPivot()
        if not frameOK(pivot) then error("Target pivot became invalid.") end
        for _,row in ipairs(render.parts) do
            if not row.copy.Parent then error("Local cosmetic part was removed.") end
            if not enabled.Skin then
                if not row.source.Parent or not row.source:IsDescendantOf(target) or not frameOK(row.source.CFrame) then error("Target geometry changed; select it again.") end
                row.copy.CFrame=row.source.CFrame
                if vectorOK(row.source.Size) then row.copy.Size=row.source.Size end
                row.copy.Transparency=row.source.Transparency
                local saved=hidden[row.source]
                row.copy.LocalTransparencyModifier=saved and saved.raw or row.source.LocalTransparencyModifier
            else row.copy.CFrame=pivot*row.relative end
        end
    end
    local function rebuildAppearance()
        if not enabled.Skin and not enabled.Wrap then destroyAppearance();return true end
        local parts,reason=targetOK(target);if not parts then return false,reason end
        local source=target
        if enabled.Skin then
            local checked;checked,reason=sourceOK(selected.Skin);if not checked then return false,reason end
            source=selected.Skin
        end
        local render;render,reason=buildRender(source,enabled.Wrap);if not render then return false,reason end
        render.targetParts={}
        for _,part in ipairs(parts) do render.targetParts[part]=true end
        local ok,err=pcall(function()
            followAppearance(render)
            local accepted,why=updateHidden(parts);if not accepted then error(why) end
            render.model.Parent=camera()
        end)
        if not ok then destroyRender(render);return false,tostring(err) end
        destroyRender(appearance);appearance=render;approximate=render.fallbacks
        return true
    end
    local function buildCharm()
        local parts,reason=targetOK(target);if not parts then return false,reason end
        local render
        if charmKind=="Source" then
            local checked;checked,reason=sourceOK(selected.Charm);if not checked then return false,reason end
            render,reason=buildRender(selected.Charm,false);if not render then return false,reason end
            local ok,_,size=pcall(function() return selected.Charm:GetBoundingBox() end)
            render.normalizer=ok and vectorOK(size) and 1/math.max(size.X,size.Y,size.Z) or 1
        else
            render={model=Instance.new("Model"),parts={},fallbacks=0,normalizer=1}
            roots[render.model]=true
            local part=Instance.new("Part")
            part.Name="LocalCharm";part.Size=Vector3.new(1,1,1)
            part.Shape=charmKind=="Orb" and Enum.PartType.Ball or Enum.PartType.Block
            part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
            part.CastShadow=false;part.Color=customColor;part.Material=Enum.Material.Neon
            part.Parent=render.model
            render.parts[1]={copy=part,relative=CFrame.new(),size=part.Size}
        end
        render.model.Name=PREFIX.."Charm"
        render.model.Parent=camera()
        destroyCharm();charm=render
        return true
    end
    local function followCharm()
        if not charm then return end
        local size=number("V51CharmSize",0.1,2,0.35)*(charm.normalizer or 1)
        local pivot=target:GetPivot()*CFrame.new(number("V51CharmX",-5,5,0.7),number("V51CharmY",-5,5,-0.7),number("V51CharmZ",-5,5,0))
        if charmKind=="Diamond" then pivot=pivot*CFrame.Angles(0,0,math.pi/4) end
        for _,row in ipairs(charm.parts) do
            if not row.copy.Parent then error("Local charm was removed.") end
            row.copy.Size=row.size*size
            row.copy.CFrame=pivot*CFrame.new(row.relative.Position*size)*row.relative.Rotation
        end
    end
    local function activeReport()
        local items={}
        for _,key in ipairs({"Skin","Wrap","Charm"}) do if enabled[key] then items[#items+1]=key end end
        local text=#items>0 and (table.concat(items," + ").." LOCAL on "..path(target)) or "OFF. Select and enable a cosmetic."
        if approximate>0 then text=text.." | "..approximate.." mesh part(s) shown with approximate geometry." end
        if appearance and appearance.missingSurfaces>0 then text=text.." | Some PBR surfaces unavailable in this client." end
        if charm and charm.fallbacks>0 then text=text.." | Charm geometry is approximate." end
        report(text);controlsRefresh()
    end
    function api.SelectTarget(model)
        if not alive then return false,"Module closed." end
        if model then local parts,reason=targetOK(model);if not parts then return false,reason end end
        api.Stop();target=model;targetCamera=model and camera() or nil
        report(model and ("Selected: "..path(model)..". All cosmetics remain OFF.") or "Target cleared.")
        controlsRefresh();return true
    end
    local function chooseSource(kind,model)
        if not alive then return false,"Module closed." end
        if model then local parts,reason=sourceOK(model);if not parts then return false,reason end end
        if enabled[kind] then api.SetEnabled(kind,false) end
        selected[kind]=model;controlsRefresh();return true
    end
    function api.SelectSkin(model) return chooseSource("Skin",model) end
    function api.SelectWrapSource(model) return chooseSource("Wrap",model) end
    function api.SetWrapPreset(name)
        if not alive or (not presets[name] and name~="Source") then return false,"Unknown wrap preset." end
        if name=="Source" then local parts,reason=sourceOK(selected.Wrap);if not parts then return false,reason end end
        if enabled.Wrap then api.SetEnabled("Wrap",false) end
        wrapPreset=name;controlsRefresh();return true
    end
    function api.SetCustomColor(value)
        if not alive or type(value)~="string" then return false,"Use #RRGGBB for a custom color." end
        local hex=value:match("^#?(%x%x%x%x%x%x)$")
        if not hex then return false,"Use exactly six hexadecimal digits: #RRGGBB." end
        customColor=Color3.fromRGB(tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16))
        if enabled.Wrap and wrapPreset=="Custom" then
            local ok,reason=rebuildAppearance();if not ok then api.SetEnabled("Wrap",false);return false,reason end
        end
        if enabled.Charm and charmKind~="Source" then for _,row in ipairs(charm.parts) do row.copy.Color=customColor end end
        controlsRefresh();return true
    end
    function api.SetCharm(kind,model)
        if not alive or (kind~="Orb" and kind~="Cube" and kind~="Diamond" and kind~="Source") then return false,"Unknown charm type." end
        if kind=="Source" then local parts,reason=sourceOK(model or selected.Charm);if not parts then return false,reason end end
        if enabled.Charm then api.SetEnabled("Charm",false) end
        charmKind=kind;if model then selected.Charm=model end
        controlsRefresh();return true
    end
    function api.SelectCharmSource(model) return chooseSource("Charm",model) end
    function api.SetEnabled(kind,value)
        if not alive or enabled[kind]==nil then return false,"Unknown cosmetic mode." end
        value=value==true
        if value and not allowed() then return false,"Exit Safe Mode before enabling cosmetics." end
        if value then
            local parts,reason=targetOK(target);if not parts then return false,reason end
            if camera()~=targetCamera then return false,"Camera changed; select your model again." end
        end
        enabled[kind]=value
        local ok,reason=true,nil
        if kind=="Charm" then
            if value then ok,reason=buildCharm();if ok then local success,err=pcall(followCharm);ok,reason=success,err end
            else destroyCharm() end
        else ok,reason=rebuildAppearance() end
        if not ok then
            enabled[kind]=false
            if kind=="Charm" then destroyCharm()
            else
                -- Restore a valid remaining mode; if that also fails, restore all visibility.
                local restored=rebuildAppearance()
                if not restored then enabled.Skin,enabled.Wrap=false,false;destroyAppearance() end
            end
            report("Cosmetic not applied: "..tostring(reason),true);controlsRefresh();return false,reason
        end
        activeReport();return true
    end
    local function scan(rootsToScan,isTarget,query)
        local results,queue,head,seen={},{},1,0
        for _,root in ipairs(rootsToScan) do if root then queue[#queue+1]=root end end
        local truncated=false
        while head<=#queue do
            local object=queue[head];head=head+1
            for _,child in ipairs(object:GetChildren()) do
                seen=seen+1
                if seen>LIMIT.nodes then truncated=true;break end
                if not owned(child) and not characterObject(child) then
                    if child:IsA("Model") and (query=="" or path(child):lower():find(query,1,true)) then
                        local parts
                        if isTarget then parts=targetOK(child) else parts=sourceOK(child) end
                        if parts then results[#results+1]=child;if #results>=LIMIT.models then truncated=true;break end end
                    end
                    queue[#queue+1]=child
                end
            end
            if truncated then break end
        end
        table.sort(results,function(a,b) return path(a)<path(b) end)
        return results,truncated
    end
    function api.ScanTargets()
        if not alive then return {},false end
        return scan({camera()},true,"")
    end
    function api.ScanSources(query)
        if not alive then return {},false end
        if query~=nil then
            if type(query)~="string" or #query>100 then return {},false,"Source filter must be at most 100 bytes." end
            scanFilter=query:lower()
        end
        local result,truncated=scan({camera(),ctx.ReplicatedStorage},false,scanFilter)
        scanTruncated=truncated
        return result,truncated
    end
    function api.GetState()
        return {alive=alive,target=target,skin=enabled.Skin,wrap=enabled.Wrap,charm=enabled.Charm,
            skinSource=selected.Skin,wrapSource=selected.Wrap,charmSource=selected.Charm,
            wrapPreset=wrapPreset,charmKind=charmKind,color=customColor,
            appearance=appearance and appearance.model or nil,charmModel=charm and charm.model or nil,
            approximateParts=approximate,scanTruncated=scanTruncated,message=statusText}
    end
    local function connect(signal,fn)
        local connection=signal:Connect(function(...)
            if not alive then return end
            local ok,err=pcall(fn,...)
            if not ok then
                api.Stop();lastError=tostring(err);report("Cosmetics stopped: "..lastError,true)
                if ctx.Record then ctx.Record("Local cosmetics: "..lastError,true) end
            end
        end)
        connections[#connections+1]=connection
    end
    local function update()
        if not enabled.Skin and not enabled.Wrap and not enabled.Charm then return end
        if not allowed() or camera()~=targetCamera then api.Stop();return end
        local parts,reason=targetOK(target)
        if not parts then api.Stop();report(reason);return end
        if appearance then
            local current={}
            for _,part in ipairs(parts) do
                current[part]=true
                if not appearance.targetParts[part] then api.Stop();report("Target geometry changed. Select the model again.");return end
            end
            for part in pairs(appearance.targetParts) do
                if not current[part] then api.Stop();report("Target geometry changed. Select the model again.");return end
            end
            local ok,why=updateHidden(parts)
            if not ok then error(why) end
            followAppearance(appearance)
        end
        if charm then followCharm() end
    end
    local function act(fn,...)
        local ok,reason=fn(...);if not ok then report(reason or "Cosmetic unavailable.",true) end
    end
    local function sourceOptions()
        local options={{label="NONE",model=nil}}
        local models=api.ScanSources()
        for i,model in ipairs(models) do options[#options+1]={label=string.format("%02d | %s",i,path(model)),model=model} end
        return options
    end
    ctx.SetPage("Visuals")
    ctx.Info("V5.1 LOCAL COSMETICS / SKINS - WRAPS - CHARMS",34)
    ctx.Info("Only your camera weapon model is shown differently. Choose an exact model or weapon submodel; selecting a whole viewmodel also includes its arms. No game inventory is unlocked. Available models depend on the current game.",112)
    controls.target=ctx.Dropdown("COSMETIC TARGET: NONE",function()
        local options={{label="NONE",model=nil}}
        for i,model in ipairs(api.ScanTargets()) do options[#options+1]={label=string.format("%02d | %s",i,path(model)),model=model} end
        return options
    end,function(option) act(api.SelectTarget,option.model) end)
    ctx.Button("RESCAN LOCAL COSMETIC MODELS",function()
        local models,limited=api.ScanTargets();local sources,sourceLimited=api.ScanSources()
        report(#models.." target(s), "..#sources.." source(s)."..((limited or sourceLimited) and " Scan capped; refine source filter." or " Open a selector to choose."),true)
    end)
    ctx.TextInput("COSMETIC SOURCE FILTER", "", function(value) local _,_,why=api.ScanSources(value);if why then report(why,true) end end,100)
    controls.skinSource=ctx.Dropdown("LOCAL SKIN SOURCE: NONE",sourceOptions,function(option) act(api.SelectSkin,option.model) end)
    controls.skin=ctx.Button("LOCAL SKIN: OFF",function() act(api.SetEnabled,"Skin",not enabled.Skin) end)
    ctx.Button("STOP LOCAL SKIN",function() act(api.SetEnabled,"Skin",false) end)
    ctx.Info("Skin copies visible source geometry and follows the selected weapon pivot. It is rigid: internal source animations are not copied. Mesh fidelity depends on childless-copy support; approximate geometry is reported.",102)
    controls.wrapPreset=ctx.Dropdown("LOCAL WRAP PRESET: Gold",function()
        local options={};for _,name in ipairs({"Gold","Carbon","Ice","Neon","Custom","Source"}) do options[#options+1]={label=name,value=name} end;return options
    end,function(option) act(api.SetWrapPreset,option.value) end)
    ctx.TextInput("LOCAL COSMETIC COLOR #RRGGBB","#00C8DC",function(value) act(api.SetCustomColor,value) end,7)
    controls.wrapSource=ctx.Dropdown("LOCAL WRAP SOURCE: NONE",sourceOptions,function(option) act(api.SelectWrapSource,option.model) end)
    controls.wrap=ctx.Button("LOCAL WRAP: OFF",function() act(api.SetEnabled,"Wrap",not enabled.Wrap) end)
    ctx.Button("STOP LOCAL WRAP",function() act(api.SetEnabled,"Wrap",false) end)
    ctx.Info("Wrap presets recolor a local visual copy. Source copies the first visible part's surface where supported; UV alignment depends on the target mesh. Wrap follows original part poses, but not Bone/skinned-mesh deformation.",108)
    controls.charmKind=ctx.Dropdown("LOCAL CHARM TYPE: Orb",function()
        local options={};for _,name in ipairs({"Orb","Cube","Diamond","Source"}) do options[#options+1]={label=name,value=name} end;return options
    end,function(option) act(api.SetCharm,option.value) end)
    controls.charmSource=ctx.Dropdown("LOCAL CHARM SOURCE: NONE",sourceOptions,function(option) act(api.SelectCharmSource,option.model) end)
    ctx.Slider("V51CharmSize","Local charm size",0.1,2,0.05," studs")
    ctx.Slider("V51CharmX","Local charm offset X",-5,5,0.1," studs")
    ctx.Slider("V51CharmY","Local charm offset Y",-5,5,0.1," studs")
    ctx.Slider("V51CharmZ","Local charm offset Z",-5,5,0.1," studs")
    controls.charm=ctx.Button("LOCAL CHARM: OFF",function() act(api.SetEnabled,"Charm",not enabled.Charm) end)
    ctx.Button("STOP LOCAL CHARM",function() act(api.SetEnabled,"Charm",false) end)
    ctx.Button("CLEAR COSMETIC TARGET / RESTORE",function() act(api.SelectTarget,nil) end)
    ctx.Button("STOP LOCAL COSMETICS / RESTORE",api.Stop)
    statusLabel=ctx.Info(statusText,128)
    ctx.Info("All modes start OFF and are session-only. Safe Mode, closing, respawning or replacing the camera removes local copies and restores visibility. Replaced models need a fresh selection. No scripts, tools, joints or gameplay controllers are copied.",112)
    refresh=function()
        if not alive then return end
        controls.target.Text="COSMETIC TARGET: "..(target and target.Name or "NONE")
        controls.skinSource.Text="LOCAL SKIN SOURCE: "..(selected.Skin and selected.Skin.Name or "NONE")
        controls.wrapSource.Text="LOCAL WRAP SOURCE: "..(selected.Wrap and selected.Wrap.Name or "NONE")
        controls.charmSource.Text="LOCAL CHARM SOURCE: "..(selected.Charm and selected.Charm.Name or "NONE")
        controls.wrapPreset.Text="LOCAL WRAP PRESET: "..wrapPreset
        controls.charmKind.Text="LOCAL CHARM TYPE: "..charmKind
        for _,key in ipairs({"Skin","Wrap","Charm"}) do controls[key:lower()].Text="LOCAL "..key:upper()..": "..(enabled[key] and "ON" or "OFF") end
        if statusLabel and statusLabel.Parent then statusLabel.Text=statusText end
    end
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
    connect(ctx.RunService.RenderStepped,update)
    connect(ctx.RunService.Heartbeat,function(dt)
        elapsed=elapsed+(finite(dt) and dt or 0)
        if elapsed<0.1 then return end;elapsed=0
        if target and (not allowed() or targetCamera~=camera() or not targetOK(target)) then api.Stop() end
    end)
    connect(ctx.Player.CharacterRemoving,api.Stop)
    connect(ctx.Player.CharacterAdded,api.Stop)
    connect(workspace:GetPropertyChangedSignal("CurrentCamera"),function() if targetCamera and targetCamera~=camera() then api.Stop() end end)
    refresh()
    return api
end
)(ctx)
-- END V51 COSMETICS appearance_extension.lua

-- BEGIN V51 COSMETICS emotes_extension.lua
v48.v51.emotes = (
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
        if holder and holder.Parent then holder.Text="Preview stopped. Select an animation and press PLAY." end
    end
    function api.Stop()
        sessionId=sessionId+1
        destroySession()
        tell("OFF. Private preview stopped.", "off")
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
    ctx.SetPage("Visuals")
    ctx.Info("V5.1 LOCAL EMOTES PREVIEW",28)
    ctx.Info("Private avatar preview only. Select an available Animation or supply its ID. Roblox asset access and R6/R15 compatibility still apply. The actual character and its Animator are never used for playback.",102)
    ctx.TextInput("Emote name / path filter", "", function(value)
        local _,reason=api.Rescan(value);if reason and ctx.Notify then ctx.Notify(reason) end
    end,100)
    ctx.Button("RESCAN AVAILABLE EMOTES",function()
        local _,reason=api.Rescan();if ctx.Notify then ctx.Notify(reason or (tostring(#candidates).." Animation IDs found.")) end
    end)
    controls.selection=ctx.Dropdown("EMOTE: NONE",api.GetCandidates,function(choice)
        local ok,reason=api.SelectAnimation(choice.id,choice.label);if not ok and ctx.Notify then ctx.Notify(reason) end
    end)
    ctx.TextInput("Emote asset ID (digits or rbxassetid://ID)","",function(value)
        local ok,reason=api.SelectAnimation(value);if not ok and ctx.Notify then ctx.Notify(reason) end
    end,64)
    ctx.Button("PLAY LOCAL EMOTE PREVIEW",function() local ok,reason=api.Play();if not ok and ctx.Notify then ctx.Notify(reason) end end)
    controls.pause=ctx.Button("PAUSE LOCAL EMOTE",function() local ok,reason=api.TogglePause();if not ok and ctx.Notify then ctx.Notify(reason) end end)
    ctx.Button("STOP LOCAL EMOTE PREVIEW",api.Stop)
    controls.speed=ctx.Button("EMOTE SPEED: 1x",function() api.SetSpeed(speed>=2 and 0.25 or speed+0.25) end)
    controls.loop=ctx.Button("EMOTE LOOP: OFF",function() api.SetLoop(not loop) end)
    ctx.Button("ROTATE EMOTE PREVIEW",function() api.SetView(yaw+45,distance) end)
    ctx.Button("EMOTE PREVIEW ZOOM",function() api.SetView(yaw,distance>=1.8 and 0.6 or distance+0.2) end)
    ctx.Button("CLEAR EMOTE SELECTION",function() api.Stop();selected,selectedLabel=nil,nil;refresh() end)
    holder=ctx.Info("Preview stopped. Select an animation and press PLAY.",300)
    holder.Name="V51EmotePreviewHolder"
    status=ctx.Info(message,100)
    ctx.Info("STOP, Safe Mode, closing the menu, respawn or closing the hub cancels loading and destroys the preview. Available IDs are observations, not an unlocked emote inventory. Mesh fallback may simplify the avatar.",98)
    if ctx.AddRefresher then ctx.AddRefresher(refresh) end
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
    api.Rescan()
    refresh()
    return api
end
)(ctx)
-- END V51 COSMETICS emotes_extension.lua

-- BEGIN V51 compatibility_extension.lua
v48.v51.compatibility = (
-- Read-only observations. Public values are not proof that a weapon uses them.
function(ctx)
    local api = {}
    local alive = true
    local lastReport
    local status
    local fields = {"Ammo", "Magazine", "MagazineSize", "Clip", "Damage", "FireRate", "ReloadTime", "Spread", "BulletSpread"}
    local requirements = {
        {name="Bot Spawner", status="NO GAME ADAPTER", reason="Shared bots need the game's server creation logic."},
        {name="One Shot Mode", status="NO GAME ADAPTER", reason="No damage-system integration is present."},
        {name="Infinite Ammo", status="NO GAME ADAPTER", reason="No authoritative ammunition integration is present."},
        {name="No Bullet Spread", status="NO GAME ADAPTER", reason="The actual weapon's dispersion implementation is unknown."},
        {name="Rapid Fire", status="NO GAME ADAPTER", reason="Tool activation repetition remains separate from authorized weapon cadence."},
        {name="No Viewmodel Motion", status="LOCAL PIVOT STABILIZER", reason="Explicitly selected camera Model only; internal animations may remain."},
        {name="No Camera Shake", status="LOCAL CAMERA FILTER", reason="Attenuates eligible camera jitter; does not disable unknown game shake code."},
        {name="Name Spoof", status="LOCAL DISPLAY", reason="Only an explicitly selected GUI text; no account or server identity changes."},
        {name="Level Spoof", status="LOCAL DISPLAY", reason="Only an explicitly selected GUI text; no actual level changes."},
        {name="Win Streak Spoof", status="LOCAL DISPLAY", reason="Only an explicitly selected GUI text; no actual streak changes."},
        {name="Device Spoof", status="LOCAL DISPLAY", reason="Only a label; device input and server-reported device remain unchanged."},
        {name="Unlock Skins", status="LOCAL SKIN PREVIEW", reason="Explicit available source model replaces the selected camera model visually; no inventory grant or universal catalog."},
        {name="Unlock Wraps", status="LOCAL WRAP PREVIEW", reason="Local presets, custom tint and available source appearance on visual copies; no inventory grant."},
        {name="Unlock Charms", status="LOCAL CHARM PREVIEW", reason="Local geometric or explicitly selected visual charm follows the selected camera model; no inventory grant."},
        {name="Unlock Emotes", status="LOCAL EMOTE PREVIEW", reason="Separate local avatar in a viewport; normal asset permissions and rig compatibility apply. No real-character animation."},
        {name="Server Respawn Control", status="NO GAME ADAPTER", reason="The existing post-respawn position return is preserved."},
        {name="Complete Kill Replay", status="OBSERVED SCENE REPLAY", reason="Bounded client-observed avatar/camera replay, not an authoritative world recording."}
    }
    local function scalar(value)
        local kind = type(value)
        if kind == "number" and value == value and math.abs(value) < 1e15 then return value end
        if kind == "boolean" then return value end
        if kind == "string" then return value:gsub("[%c]", " "):sub(1, 96) end
        return nil
    end
    function api.Stop() lastReport = nil end
    function api.Destroy() if not alive then return end; api.Stop(); alive = false end
    if ctx.RegisterCleanup then ctx.RegisterCleanup(api.Destroy) end

    function api.BuildReport()
        if not alive or not ctx.Active() then return nil end
        local result = {
            version="5.1", scope="read-only local observations; no damage, ammo, firing, spawn, respawn or inventory requests",
            place_id=ctx.GetPlaceId and ctx.GetPlaceId() or 0,
            game_id=ctx.GetGameId and ctx.GetGameId() or 0,
            input_apis=ctx.InputReport and ctx.InputReport() or "not inspected",
            runtime_verified=false, requests={}, tools={}, truncated=false,
            note="Presence of a public attribute does not establish that the real weapon reads it. No fields are changed by this report."
        }
        for _, requirement in ipairs(requirements) do
            result.requests[#result.requests+1] = {name=requirement.name, status=requirement.status, reason=requirement.reason}
        end
        local seen, visited = {}, 0
        for _, parent in ipairs({ctx.Player.Character or false, ctx.Player:FindFirstChildOfClass("Backpack") or false}) do
            if parent then
                for _, object in ipairs(parent:GetChildren()) do
                    visited = visited + 1
                    if visited > 256 or #result.tools >= 16 then result.truncated=true;break end
                    if object:IsA("Tool") and not seen[object] then
                        seen[object]=true
                        local entry={name=tostring(object.Name):sub(1,96),equipped=parent==ctx.Player.Character,attributes={},values={}}
                        for _, name in ipairs(fields) do
                            local ok, value = pcall(object.GetAttribute, object, name)
                            if ok then entry.attributes[name]=scalar(value) end
                            local child=object:FindFirstChild(name)
                            if child and (child:IsA("NumberValue") or child:IsA("IntValue") or child:IsA("StringValue") or child:IsA("BoolValue")) then
                                entry.values[name]=scalar(child.Value)
                            end
                        end
                        result.tools[#result.tools+1]=entry
                    end
                end
            end
        end
        lastReport=result
        if status then
            status.Text="V5.1 / Place "..tostring(result.place_id).." | Tools inspected: "..tostring(#result.tools)
                ..(result.truncated and " (limit reached)" or "")
                .."\nNo game-specific server adapter. Public values are observations only."
                .."\n"..tostring(result.input_apis)
        end
        return result
    end
    function api.SaveReport()
        local report=api.BuildReport()
        if not report then return false end
        local ok, text=pcall(function() return ctx.HttpService:JSONEncode(report) end)
        if not ok then ctx.Notify("Could not encode the compatibility report.");return false end
        if #text>65536 then ctx.Notify("Compatibility report exceeds its size limit.");return false end
        local written, err=ctx.WriteText("OmegaHub_V53_Compatibility_"..tostring(report.place_id)..".json", text)
        ctx.Notify(written and "Compatibility report saved. It contains observations, not executable code."
            or ("Could not save report: "..tostring(err)))
        return written == true
    end
    ctx.SetPage("Settings")
    ctx.Info("V5.1 GAME COMPATIBILITY",28)
    ctx.Info("Xeno executes client code. These observations do not test server acceptance or change weapon/inventory values.",70)
    status=ctx.Info("Build a report to inspect the equipped/backpack Tools and input API availability. No test shots or server calls are sent.",132)
    ctx.Button("BUILD V5.1 COMPATIBILITY REPORT",api.BuildReport)
    ctx.Button("SAVE V5.1 COMPATIBILITY JSON",api.SaveReport)
    ctx.Info("SERVER FEATURES STILL REQUIRE GAME INTEGRATION",28)
    ctx.Info("Bot Spawner, One Shot, Infinite Ammo, No Bullet Spread, real Rapid Fire, inventory unlocks and server respawn have no game adapter. Their old unavailable controls remain explanatory.",105)
    ctx.Info("V5.1 LOCAL ALTERNATIVES",28)
    ctx.Info("En LEGIT encontrarás cámara y repetición local. SPOOF gestiona etiquetas. Cosméticos incluye skins, wraps, charms y un visor de emotes.",110)
    return api
end
)(ctx)
-- END V51 compatibility_extension.lua

    -- Omega V5.3, client extensions
    v48.v51.omega = (
function(ctx)
    local api, s, me, rs = {}, ctx.Settings, ctx.Player, ctx.RunService
    local living=true
    local flags, actions, events, stopList, ticks = {}, {}, {}, {}, {}
    local function on(signal,fn)
        local link=signal:Connect(fn)
        events[#events+1]=link
        return link
    end
    local function allow()
        if living and ctx.Enabled() then return true end
        ctx.Notify("Primero desactiva SAFE MODE en Inicio o sal del modo de pruebas.")
        return false
    end
    local function page(name,heading)
        ctx.SetPage(name)
        if heading then ctx.Info(heading,24) end
    end
    local function make(class,parent,name)
        local obj=Instance.new(class)
        obj.Name=name
        obj.Parent=parent
        return obj
    end
    local function refresh()
        for key,item in pairs(flags) do
            local state=s[key]
            item.b.Text=item.title..(state and " : ON" or " : OFF")
            item.b.BackgroundColor3=state and ctx.Theme().on or ctx.Theme().button
        end
    end
    local function change(key,value)
        s[key]=value
        if actions[key] then actions[key](value) end
    end
    local function toggle(key,title,fn)
        s[key]=false
        actions[key]=fn
        local b=ctx.Button(title,function()
            if s[key] or allow() then
                local ok,msg=pcall(change,key,not s[key])
                if not ok then
                    s[key]=false
                    if fn then pcall(fn,false) end
                    ctx.Notify("No se pudo aplicar "..title)
                    ctx.Record(tostring(msg),true)
                end
                refresh()
            end
        end)
        flags[key]={b=b,title=title}
        return b
    end
    local function val(key,label,initial,a,b,step,suffix)
        s[key]=initial
        ctx.Slider(key,label,a,b,step,suffix or "")
    end
    local function run(fn) ticks[#ticks+1]={fn=fn} end
    local function cleanup(fn) stopList[#stopList+1]=fn end
    local function forget(obj) if obj then pcall(function() obj:Destroy() end) end end
    local function rootOf(model)
        if not model then return nil end
        local p=model:FindFirstChild("HumanoidRootPart") or (model:IsA("Model") and model.PrimaryPart)
        if p and p:IsA("BasePart") then return p end
    end
    local function body()
        local c=me.Character
        if c then return c,c:FindFirstChildOfClass("Humanoid"),rootOf(c) end
    end
    local function gotoLabel(prefix)
        for _,item in ipairs(v44.catalog) do
            if item.label:lower():sub(1,#prefix)==prefix:lower() then ui.jumpTo(item);return end
        end
        ctx.Notify("Busca "..prefix.." en Buscar.")
    end
    local function link(title,prefix)
        return ctx.Button(title,function() gotoLabel(prefix) end)
    end
    local function front(order,fn)
        local saved=layoutOrder
        layoutOrder=order
        fn()
        layoutOrder=saved
    end
    function api.Stop()
        if not living then return end
        for key in pairs(flags) do s[key]=false end
        for _,fn in ipairs(stopList) do
            local ok,err=pcall(fn)
            if not ok then ctx.Record("Omega: "..tostring(err),true) end
        end
        for _,item in ipairs(ticks) do item.failed=nil end
        refresh()
    end
    function api.Destroy()
        if not living then return end
        api.Stop()
        living=false
        for _,link in ipairs(events) do link:Disconnect() end
        events={}
    end
    ctx.RegisterCleanup(api.Destroy)
    ctx.AddRefresher(refresh)

    -- Aim profiles share the original camera controller and the same filter values.
    page("AIM")
    front(-200,function()
        ctx.Info("AIM   /   CÁMARA",23)
        link("ON SCREEN  ·  FOV","Show FOV")
        link("SMOOTHNESS  ·  RESPONSE","Aimbot response")
        link("STICKY AIM  ·  RETENTION","STABLE AUTO TARGET")
        link("PREDICTION  ·  LEAD","MOTION PREDICTION")
        link("MOVE CROSSHAIR  ·  X / Y","Crosshair offset X")
    end)
    page("AIM","PRESETS  /  PERFILES DE CÁMARA")
    ctx.Info("Aplican ajustes al controlador de cámara. Activa Aimbot por separado. El selector RAGE se mantiene independiente.",50)
    local function profile(name,fn)
        ctx.Button(name,function()
            if not allow() then return end
            fn()
            ctx.Refresh()
            ctx.Notify(name.." · aplicado")
        end)
    end
    profile("SMOOTHLOCK",function() s.AimSmoothness=18;s.AimV2Smoothness=23;s.V49StickyAim=true end)
    profile("AUTO AIM",function() setOriginalTarget(nil);s.V49AimMode="Toggle";s.V49StickyAim=false end)
    profile("STICKY TARGET LOCK",function() setOriginalTarget(nil);s.V49StickyAim=true;s.V49StickyGrace=400;s.V49StickyFOV=150 end)
    profile("AIM SNAP",function() s.AimSmoothness=100;s.AimV2Smoothness=100 end)
    profile("HEAD ONLY MODE",function() s.HitPart="Head" end)
    toggle("OmegaShake","AIM SHAKE")
    val("OmegaJitter","Camera jitter",0.12,0,0.6,0.02," studs")
    toggle("OmegaBallistic","PROJECTILE LEAD PREDICTION",function(v) if v then s.V49Prediction=true;ctx.Refresh() end end)
    val("OmegaTravel","Estimated projectile speed",350,50,1500,25," studs/s")
    val("OmegaLeadScale","Lead scale",100,0,200,5,"%")
    ctx.Info("Estimación por distancia y velocidad. MOTION PREDICTION es el control principal. Solo orienta la cámara.",52)
    page("LEGIT")
    front(-210,function()
        ctx.Info("LEGIT   /   PRÁCTICA Y CÁMARA",24)
        link("TRIGGER  ·  OPTIONS","TRIGGERBOT")
        link("CAMERA  ·  FREECAM V2","FREECAM V2:")
        link("CROSSHAIR  ·  CUSTOM","Crosshair size")
        link("VISUALS  ·  EFFECTS","OVERLAY / EFFECT REMOVALS")
        link("CAMERA  ·  STABILIZATION","CAMERA SHAKE FILTER")
        link("AUTO FIRE  ·  TOOL INPUT","REPEAT TOOL ACTIVATION")
        profile("LEGITBOT  ·  HOLD PRESET",function()
            s.V49AimMode="Hold";s.V49StickyAim=false;s.WallCheck=true;s.TeamCheck=true
            s.AimSmoothness=12;s.AimV2Smoothness=15;s.FOV=100
        end)
        -- Local, timed aim practice. No target lookup, camera write or Tool activation.
        local score,attempts,seconds,best=0,0,0,0
        local panel,dot,caption,begin
        local function finish()
            if not s.OmegaTraining then return end
            s.OmegaTraining=false
            best=math.max(best,score)
            panel.Visible=false
            begin.Text="AIM TRAINER  ·  30 s"
            caption.Text=string.format("Aciertos %d de %d   ·   Récord %d",score,attempts,best)
        end
        api.EndTraining=finish
        local function move()
            dot.Position=UDim2.new(math.random(11,89)/100,0,math.random(12,88)/100,0)
        end
        begin=ctx.Button("AIM TRAINER  ·  30 s",function()
            if s.OmegaTraining then finish();return end
            if not allow() then return end
            selectTab("LEGIT")
            s.OmegaTraining=true
            panel.Visible=true
            score,attempts,seconds=0,0,30
            caption.Text="30 s   ·   Pulsa el punto"
            begin.Text="AIM TRAINER  ·  STOP"
            move()
        end)
        caption=ctx.Info("Pulsa tantos puntos como puedas en 30 segundos.",34)
        panel=ctx.Info("",164)
        panel.Name="OmegaRange";panel.BackgroundTransparency=0;panel.Visible=false
        themePart(panel,"BackgroundColor3","holder")
        Instance.new("UICorner",panel).CornerRadius=UDim.new(0,7)
        local surface=make("TextButton",panel,"OmegaMiss")
        surface.Text="";surface.BackgroundTransparency=1;surface.Size=UDim2.fromScale(1,1);surface.ZIndex=6
        dot=make("TextButton",panel,"OmegaTarget")
        dot.AnchorPoint=Vector2.new(0.5,0.5);dot.Size=UDim2.fromOffset(23,23);dot.Text="";dot.ZIndex=7
        themePart(dot,"BackgroundColor3","accent")
        Instance.new("UICorner",dot).CornerRadius=UDim.new(1,0)
        on(dot.Activated,function()
            if s.OmegaTraining then attempts=attempts+1;score=score+1;move() end
        end)
        on(surface.Activated,function() if s.OmegaTraining then attempts=attempts+1 end end)
        run(function(dt)
            if not s.OmegaTraining then return end
            if selectedTab~="LEGIT" or not ctx.MenuOpen() or not ctx.WindowFocused() then finish();return end
            seconds=seconds-dt
            if seconds<=0 then finish();return end
            caption.Text=string.format("%d s   ·   Aciertos %d de %d",math.ceil(seconds),score,attempts)
        end)
        cleanup(finish)
    end)
    page("LEGIT","MOVE CROSSHAIR")
    val("OmegaX","Crosshair offset X",0,-200,200,2," px")
    val("OmegaY","Crosshair offset Y",0,-200,200,2," px")
    local function center()
        s.OmegaX=0;s.OmegaY=0
        crosshair.Position=UDim2.fromScale(0.5,0.5)
    end
    ctx.Button("CENTER CROSSHAIR",function() center();ctx.Refresh() end)
    local lastX,lastY
    run(function()
        if lastX~=s.OmegaX or lastY~=s.OmegaY then
            lastX,lastY=s.OmegaX,s.OmegaY
            crosshair.Position=UDim2.new(0.5,lastX,0.5,lastY)
        end
    end)
    cleanup(function() center();lastX,lastY=nil,nil end)

    -- Save the pre-effect value and release it only while our last write is still present.
    local edits={}
    local function put(group,obj,prop,value)
        if not obj then return end
        local ok=pcall(function()
            local current=obj[prop]
            if current==nil then return end
            edits[group]=edits[group] or {}
            local entries=edits[group]
            entries[obj]=entries[obj] or {}
            local entry=entries[obj][prop]
            if not entry then entry={original=current};entries[obj][prop]=entry
            elseif current~=entry.applied then entry.original=current end
            if current~=value then obj[prop]=value end
            entry.applied=obj[prop]
        end)
        return ok
    end
    local function release(group)
        for obj,props in pairs(edits[group] or {}) do
            for prop,entry in pairs(props) do
                pcall(function() if obj[prop]==entry.applied then obj[prop]=entry.original end end)
            end
        end
        edits[group]=nil
    end
    cleanup(function() for group in pairs(edits) do release(group) end end)
    local lighting=game:GetService("Lighting")
    local tags=game:GetService("CollectionService")
    local function tagged(name)
        local ok,items=pcall(function() return tags:GetTagged(name) end)
        return ok and items or {}
    end
    local function sceneParts(tag,fn)
        local n=0
        for _,item in ipairs(tagged(tag)) do
            if item:IsA("BasePart") and item:IsDescendantOf(workspace) then
                fn(item);n=n+1;if n>=300 then break end
            end
        end
        return n
    end
    local function asset(id)
        id=tostring(id):match("^%s*(%d+)%s*$")
        if id and #id<=19 and not id:match("^0+$") then return "rbxassetid://"..id end
    end
    local sky,texture,song="","",""
    page("WORLD")
    front(-220,function()
        ctx.Info("WORLD   /   ESCENA LOCAL",23)
        toggle("OmegaShadows","REMOVE SHADOWS",function(v)
            if v then put("shadows",lighting,"GlobalShadows",false) else release("shadows") end
        end)
        toggle("OmegaFog","NO FOG",function(v)
            if not v then release("fog");return end
            put("fog",lighting,"FogEnd",100000)
            put("fog",lighting,"FogStart",99999)
            for _,a in ipairs(lighting:GetChildren()) do
                if a:IsA("Atmosphere") then put("fog",a,"Density",0);put("fog",a,"Haze",0) end
            end
        end)
        link("COLOR FIXER  ·  CORRECTION","Color Correction")
        link("HOUR CHANGER  ·  LIGHTING","Lighting hour")
        link("PLAY SONG  ·  AUDIO","PLAY SONG (WITH ID)")
    end)
    page("WORLD","OBJETOS ETIQUETADOS")
    local function scenery(key,title,tag,prop,value)
        toggle(key,title,function(v)
            if not v then release(key);return end
            local n=sceneParts(tag,function(p) put(key,p,prop,value) end)
            if n==0 then s[key]=false end
            ctx.Notify(tag.." · "..n.." piezas compatibles")
        end)
    end
    scenery("OmegaXray","X-RAY  ·  SCENERY","XRaySurface","LocalTransparencyModifier",0.65)
    scenery("OmegaDecor","REMOVE DECORATIONS","Decoration","LocalTransparencyModifier",1)
    ctx.Info("Usa las etiquetas XRaySurface, Decoration y CustomTexture en las piezas de tu mapa. Límite de 300 piezas por grupo.",55)
    local newSky,faces=nil,{"Bk","Dn","Ft","Lf","Rt","Up"}
    local function clearSky() release("sky");forget(newSky);newSky=nil end
    ctx.TextInput("Sky image ID",sky,function(t) sky=t end,19)
    toggle("OmegaSky","CUSTOM SKY",function(v)
        clearSky()
        if not v then return end
        local url=asset(sky)
        if not url then s.OmegaSky=false;ctx.Notify("Escribe un ID de imagen válido.");return end
        local obj=lighting:FindFirstChildOfClass("Sky")
        if not obj then newSky=make("Sky",lighting,"OmegaSky");obj=newSky end
        for _,face in ipairs(faces) do put("sky",obj,"Skybox"..face,url) end
    end)
    cleanup(clearSky)
    ctx.TextInput("Texture ID",texture,function(t) texture=t end,19)
    toggle("OmegaTexture","CUSTOM TEXTURES",function(v)
        release("texture")
        if not v then return end
        local url=asset(texture)
        if not url then s.OmegaTexture=false;ctx.Notify("Escribe un ID de textura válido.");return end
        local count=0
        sceneParts("CustomTexture",function(p)
            for _,obj in ipairs(p:GetChildren()) do
                if obj:IsA("Texture") or obj:IsA("Decal") then put("texture",obj,"Texture",url);count=count+1 end
            end
        end)
        if count==0 then s.OmegaTexture=false;ctx.Notify("No hay texturas compatibles en CustomTexture.") end
    end)
    page("WORLD","AUDIO   /   ID")
    local audio
    local function stopSong()
        if audio then pcall(function() audio:Stop() end);forget(audio);audio=nil end
    end
    ctx.TextInput("Song ID",song,function(t) song=t end,19)
    val("OmegaVolume","Song volume",30,0,100,5,"%")
    ctx.Button("PLAY SONG (WITH ID)",function()
        if not allow() then return end
        local url=asset(song)
        if not url then ctx.Notify("Escribe el ID numérico de un audio permitido.");return end
        stopSong()
        audio=make("Sound",game:GetService("SoundService"),"OmegaSong")
        audio.SoundId=url;audio.Volume=s.OmegaVolume/100;audio:Play()
        ctx.Notify("Audio solicitado. La experiencia necesita permiso para reproducirlo.")
    end)
    ctx.Button("STOP SONG",stopSong)
    run(function() if audio then audio.Volume=s.OmegaVolume/100 end end)
    cleanup(stopSong)

    page("MOVEMENT","MOVIMIENTO LOCAL")
    toggle("OmegaSlideBoost","SLIDE BOOST",function(v) if v then v48.gameplay.SetMovementEnabled("Slide",true) end end)
    toggle("OmegaSlideHop","SLIDE HOP",function(v) if v then v48.gameplay.SetMovementEnabled("Slide",true) end end)
    link("INFINITE JUMP  ·  AIR JUMPS","Infinite Double Jumps")
    toggle("OmegaWalk","WALK SPEED",function(v) if not v then release("walk") end end)
    val("OmegaSpeed","Walk speed value",20,4,50,1," studs/s")
    toggle("OmegaBoost","JUMP BOOST",function(v) if not v then release("boost") end end)
    val("OmegaPower","Jump boost",125,100,200,5,"%")
    toggle("OmegaGravity","GRAVITY CHANGER",function(v) if not v then release("gravity") end end)
    val("OmegaG","Local gravity",150,30,300,5," studs/s²")
    toggle("OmegaAntiFling","ANTI FLING  ·  VELOCITY LIMIT")
    toggle("OmegaAntiVoid","ANTI VOID  ·  LAST GROUND")
    local grounded,avatar,jump,death,freePos,deathConn,wasFree
    local function onAvatar(c,h)
        release("rotation")
        if deathConn then deathConn:Disconnect();deathConn=nil end
        for _,id in ipairs({"walk","boost","character","smoke"}) do release(id) end
        avatar,grounded,jump=c,nil,nil
        if h and h.Died then
            deathConn=h.Died:Connect(function()
                local root=rootOf(c)
                if ctx.Enabled() and root then death=root.CFrame end
            end)
        end
    end
    cleanup(function() onAvatar(nil,nil);death=nil;freePos=nil;wasFree=false end)
    local function freeCamera()
        return v48.gameplay.IsFreecam() or v48.v49.camera.IsFreecam()
    end
    local function monitorAvatar()
        local c,h,r=body()
        if c~=avatar or (h and h.Died and not deathConn) then onAvatar(c,h) end
        if s.OmegaGravity then put("gravity",workspace,"Gravity",s.OmegaG) end
        if freeCamera() and ctx.GetCamera() then freePos=ctx.GetCamera().CFrame;wasFree=true end
        if not h or not r or h.Health<=0 then return end
        if s.OmegaWalk and not s.Fly and not v48.gameplay.GetMovementEnabled("Sprint")
            and not v48.v49.motion.GetEnabled("AutoSprint") and not v48.v49.motion.GetEnabled("Crouch") then
            put("walk",h,"WalkSpeed",s.OmegaSpeed)
        elseif edits.walk then release("walk") end
        if s.OmegaBoost then
            local prop=h.UseJumpPower==false and "JumpHeight" or "JumpPower"
            if not jump or jump.prop~=prop then release("boost");jump={prop=prop,base=h[prop]} end
            if type(jump.base)=="number" then put("boost",h,prop,jump.base*s.OmegaPower/100) end
        else jump=nil end
        if s.OmegaAntiFling and not h.Sit and not r.Anchored and not s.Fly then
            if r.AssemblyAngularVelocity.Magnitude>40 then r.AssemblyAngularVelocity=Vector3.zero end
            if r.AssemblyLinearVelocity.Magnitude>210 then r.AssemblyLinearVelocity=r.AssemblyLinearVelocity.Unit*110 end
        end
        if s.OmegaAntiVoid and not s.Fly and not h.Sit and not ctx.CameraBusy() then
            local bottom=workspace.FallenPartsDestroyHeight or -500
            if h.FloorMaterial~=Enum.Material.Air and r.Position.Y>bottom+32 then grounded=r.CFrame end
            if grounded and r.Position.Y<bottom+22 then
                if v48.v49.motion.OmegaGo(grounded,"Anti Void") then grounded=nil end
            end
        end
    end
    run(monitorAvatar)
    page("PLAYER","PERSONAJE  /  VISTA LOCAL")
    local function visibleBody(rebuild)
        if rebuild~="tick" then release("character") end
        if not (s.OmegaInvisible or s.OmegaArms) then return end
        local c=me.Character
        if not c then return end
        for _,p in ipairs(c:GetDescendants()) do
            local name=p.Name:lower()
            if p:IsA("BasePart") and (s.OmegaInvisible or name:find("arm",1,true) or name:find("hand",1,true)) then
                put("character",p,"LocalTransparencyModifier",1)
            elseif p:IsA("Decal") and s.OmegaInvisible then put("character",p,"Transparency",1) end
        end
    end
    toggle("OmegaArms","INVISIBLE ARMS",visibleBody)
    toggle("OmegaInvisible","INVISIBILITY  ·  LOCAL",visibleBody)
    toggle("OmegaSmoke","ANTI SMOKE  ·  LOCAL",function(v)
        if not v then release("smoke");return end
        local n=0
        for _,p in ipairs(tagged("SmokeEffect")) do
            if p:IsA("Smoke") or p:IsA("ParticleEmitter") then put("smoke",p,"Enabled",false);n=n+1 end
        end
        if n==0 then s.OmegaSmoke=false;ctx.Notify("No se encontraron emisores con etiqueta SmokeEffect.") end
    end)
    link("NO FLASHBANG  ·  OVERLAY","NO FLASHBANG OVERLAY")
    ctx.Info("El interruptor OVERLAY / EFFECT REMOVALS está en LEGIT. El aspecto invisible solo se aplica en este cliente.",55)
    local motionTime=0
    run(function(dt)
        motionTime=motionTime+dt
        if motionTime>=0.35 then
            motionTime=0
            if s.OmegaInvisible or s.OmegaArms then visibleBody("tick") end
        end
    end)
    page("MOVEMENT")
    link("INVISIBILITY  ·  CHARACTER","INVISIBILITY  ·  LOCAL")

    page("TELEPORTS","ÚLTIMA POSICIÓN")
    toggle("OmegaPoints","RENDER WAYPOINTS")
    toggle("OmegaDeath","RENDER LAST DEATH POSITION")
    ctx.Button("TP TO LAST DEATH POSITION",function()
        if not allow() then return end
        if not death then ctx.Notify("Aún no se ha registrado una muerte en esta sesión.");return end
        v48.v49.motion.OmegaGo(death,"Última muerte")
    end)
    ctx.Button("TP TO FREECAM POSITION",function()
        if not allow() then return end
        if freeCamera() and ctx.GetCamera() then
            freePos=ctx.GetCamera().CFrame;wasFree=true
            if v48.v49.camera.IsFreecam() then v48.v49.camera.StopCamera() else v48.gameplay.StopCamera() end
        end
        if not wasFree or not freePos then ctx.Notify("Usa Freecam antes de volver a su posición.");return end
        local _,_,r=body()
        if r then v48.v49.motion.OmegaGo(CFrame.new(freePos.Position)*(r.CFrame-r.CFrame.Position),"Freecam") end
    end)
    ctx.Button("TELEPORT BEHIND TARGET",function()
        if not allow() then return end
        local r=selectedTarget and rootOf(selectedTarget.Character)
        if not r then ctx.Notify("Selecciona un jugador en TARGET de AIM.");return end
        v48.v49.motion.OmegaGo(r.CFrame*CFrame.new(0,0,4),"Detrás del objetivo")
    end)
    link("CLICK TELEPORT  ·  T","POINT TELEPORT")
    ctx.Info("Se comprueba que haya espacio. El servidor puede corregir la posición. Se conserva RETURN TO PREVIOUS POSITION.",56)
    -- Bounded overlay pool. Features only see replicated objects, with no workspace-wide polling.
    local pool,liveCount,radar={},0,nil
    local function label(parent,text,x,y,w,h,color,angle,name)
        if liveCount>=220 then return end
        liveCount=liveCount+1
        local o=pool[liveCount]
        if not o then
            o=make("TextLabel",parent,"OmegaMark")
            o.AnchorPoint=Vector2.new(0.5,0.5);o.BackgroundTransparency=1
            o.Font=Enum.Font.GothamBold;o.TextStrokeTransparency=0.25
            o.TextSize=12;o.ZIndex=2
            pool[liveCount]=o
        end
        if o.Parent~=parent then o.Parent=parent end
        o.Name=name or "OmegaMark"
        o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h)
        o.TextColor3=color;o.Text=text;o.Rotation=angle or 0
        o.Visible=true
        return o
    end
    local function wipe()
        for i,o in ipairs(pool) do forget(o);pool[i]=nil end
        liveCount=0;forget(radar);radar=nil
    end
    cleanup(wipe)
    local function renderESP(dt)
        local camera=ctx.GetCamera()
        if not camera then wipe();return end
        local size=camera.ViewportSize
        local cx,cy=size.X/2,size.Y/2
        local white=Color3.fromRGB(242,246,255)
        local red=Color3.fromRGB(255,98,118)
        local yellow=Color3.fromRGB(255,209,94)
        local blue=Color3.fromRGB(87,210,255)
        local _,_,root=body()
        local localPos=root and root.Position or camera.CFrame.Position
        local function project(pos)
            local p,vis=camera:WorldToViewportPoint(pos)
            return p,vis and p.Z>0
        end
        local function pin(pos,txt,color)
            local p,vis=project(pos)
            if vis then label(ctx.Gui,txt,p.X,p.Y,174,19,color) end
        end
        liveCount=0
        if s.OmegaPoints then
            for i,way in pairs(v48.v49.motion.OmegaWaypoints()) do pin(way.cf.Position,"◆ "..i.."  "..way.name,blue) end
        end
        if s.OmegaDeath and death then pin(death.Position,"×  Última muerte",red) end
        if radar then radar.Visible=s.ESP and s.OmegaRadar or false end
        if s.ESP then
            if s.OmegaRadar then
                if not radar then
                    radar=make("Frame",ctx.Gui,"OmegaRadar")
                    radar.Size=UDim2.fromOffset(154,154);radar.Position=UDim2.new(1,-166,0,55)
                    radar.BackgroundTransparency=0.18;radar.BackgroundColor3=Color3.fromRGB(17,21,32)
                    radar.BorderSizePixel=0;radar.ClipsDescendants=true
                    Instance.new("UICorner",radar).CornerRadius=UDim.new(0,12)
                end
                radar.Visible=true
                label(radar,"+",77,77,12,16,white)
                label(radar,"N",77,10,12,14,white)
            end
            local function draw(pos,head,name,col)
                local delta=pos-localPos
                if delta.Magnitude>s.ESPMaxDistance then return end
                if s.OmegaRadar and math.abs(delta.X)<=s.OmegaRange and math.abs(delta.Z)<=s.OmegaRange then
                    local x,y=77+delta.X*65/s.OmegaRange,77+delta.Z*65/s.OmegaRange
                    label(radar,"●",x,y,12,14,col)
                    if s.OmegaRadarNames then label(radar,name,x,y+11,92,14,white) end
                end
                local point,visible=project(pos)
                if visible then
                    if s.OmegaHeadDot then pin(head or pos,"●",col) end
                    if s.OmegaTracers then
                        local dx,dy=point.X-cx,point.Y-size.Y+5
                        local length=math.sqrt(dx*dx+dy*dy)
                        local bar=label(ctx.Gui,"",(point.X+cx)/2,(point.Y+size.Y-5)/2,length,1,col,math.deg(math.atan2(dy,dx)))
                        if bar then bar.BackgroundColor3=col;bar.BackgroundTransparency=0.2;bar.BorderSizePixel=0 end
                    end
                elseif s.OmegaArrows then
                    local x,y=point.X-cx,point.Y-cy
                    if point.Z<=0 then x,y=-x,-y end
                    local angle=math.atan2(y,x)
                    label(ctx.Gui,"▶",cx+math.cos(angle)*cx*0.88,cy+math.sin(angle)*cy*0.86,20,20,col,math.deg(angle))
                end
            end
            if not s.OmegaOnlyNPC and (s.OmegaRadar or s.OmegaHeadDot or s.OmegaArrows or s.OmegaTracers) then
                for _,p in ipairs(ctx.Players:GetPlayers()) do
                    local c=p.Character
                    local r=rootOf(c)
                    local h=c and c:FindFirstChildOfClass("Humanoid")
                    local same=p.Team and p.Team==me.Team and not p.Neutral and not me.Neutral
                    if p~=me and r and h and h.Health>0 and (s.ESPShowTeammates or not same) then
                        local head=c:FindFirstChild("Head")
                        draw(r.Position,head and head.Position,s.OmegaStreamer and "Player" or p.DisplayName,same and blue or red)
                    end
                end
            end
            if s.OmegaNPC or s.OmegaOnlyNPC then
                for i,c in ipairs(tagged("NPC")) do
                    if i>64 then break end
                    if c:IsA("Model") and c:IsDescendantOf(workspace) and not ctx.Players:GetPlayerFromCharacter(c) then
                        local r=rootOf(c)
                        if r then pin(r.Position,"NPC",yellow);draw(r.Position,nil,"NPC",yellow) end
                    end
                end
            end
            for _,item in ipairs({{"Projectile",s.OmegaBullets,"•"},{"Mine",s.OmegaMines,"Mina"}}) do
                if item[2] then
                    for i,p in ipairs(tagged(item[1])) do
                        if i>64 then break end
                        if p:IsA("BasePart") and p:IsDescendantOf(workspace) and (p.Position-localPos).Magnitude<=s.ESPMaxDistance then
                            pin(p.Position,item[3],yellow)
                        end
                    end
                end
            end
        end
        for i=liveCount+1,#pool do pool[i].Visible=false end
    end
    local elapsed=0
    run(function(dt)
        elapsed=elapsed+dt
        if elapsed<(s.PerformanceMode and 0.1 or 0.045) then return end
        elapsed=0
        if not (s.ESP or s.OmegaPoints or s.OmegaDeath) then
            if #pool>0 or radar then wipe() end
            return
        end
        for _,o in ipairs(pool) do o.BackgroundTransparency=1 end
        renderESP(dt)
    end)
    page("ESP")
    front(-210,function()
        ctx.Info("ESP   /   CAPAS Y MAPA",24)
        ctx.Info("Activa ESP para mostrar las capas. El mapa usa el norte del mundo y la posición de tu personaje.",49)
        link("PLAYER  ·  BOX / NAMES / HEALTH","ESP BOX")
        link("MINIMAP  ·  RADAR","MINIMAP WITH PLAYER POSITIONS")
        link("DETECTION  ·  NPC","NPC DETECTION")
        link("TEAM CHECK  ·  FILTER","TEAM CHECK")
        link("WALL CHECK  ·  FILTER","WALL CHECK")
    end)
    toggle("OmegaFilled","FILLED ESP")
    toggle("OmegaHeadDot","HEAD DOT")
    toggle("OmegaArrows","ARROWS ESP")
    toggle("OmegaTracers","TRACER ESP")
    toggle("OmegaRadar","MINIMAP WITH PLAYER POSITIONS")
    toggle("OmegaRadarNames","SHOW NAMES IN MINIMAP")
    val("OmegaRange","Minimap range",180,35,600,5," studs")
    toggle("OmegaNPC","NPC DETECTION")
    toggle("OmegaOnlyNPC","TARGETS NPC ONLY  ·  ESP")
    toggle("OmegaBullets","BULLET ESP  ·  TAGGED")
    toggle("OmegaMines","REVEAL HIDDEN MINES  ·  TAGGED")
    ctx.Info("Lee NPC, Projectile y Mine etiquetados. El filtro NPC oculta jugadores del ESP y excluye jugadores de AIM. No apunta a NPC.",62)


    page("RAGE")
    front(-200,function()
        ctx.Info("RAGE   /   SELECTOR INDEPENDIENTE",24)
        link("KNIFERAGE  ·  PARAMETERS","Distance behind target")
        link("ORBIT  ·  CAMERA","ORBIT CAMERA:")
        link("RAPID FIRE  ·  TOOL INPUT ONLY","REPEAT TOOL ACTIVATION")
        ctx.Info("RAGEBOT usa su propio objetivo. La órbita mueve la cámara. Repetir Tool no cambia la cadencia del servidor.",55)
    end)
    -- Optional local visualizations for games that publish these tags or attributes.
    page("RAGE","VOLUMEN DE CONTACTO  /  VISTA LOCAL")
    local boxes={}
    local function clearBoxes()
        for p,box in pairs(boxes) do forget(box);boxes[p]=nil end
    end
    toggle("OmegaBoxes","SHOW HITBOXES  ·  TAGGED",function(v)
        if not v then clearBoxes() end
    end)
    ctx.Button("RESET ALL HITBOXES  ·  VISUAL",function() s.OmegaBoxes=false;clearBoxes();refresh() end)
    ctx.Info("Muestra el contorno de piezas con la etiqueta Hitbox. El tamaño y la colisión del juego se conservan.",53)
    cleanup(clearBoxes)
    page("ESP","PROYECTILES  /  ESTADO PUBLICADO")
    local trails={}
    local function clearTrails()
        for part,t in pairs(trails) do
            forget(t[1]);forget(t[2]);forget(t[3]);trails[part]=nil
        end
    end
    toggle("OmegaTrails","BULLET TRACERS  ·  TAGGED",function(v) if not v then clearTrails() end end)
    cleanup(clearTrails)
    local function syncObjects(key,tag,items,create)
        local keep,n={},0
        if s[key] then
            for _,p in ipairs(tagged(tag)) do
                if n>=64 then break end
                if p:IsA("BasePart") and p:IsDescendantOf(workspace) then
                    keep[p]=true;n=n+1
                    if not items[p] then items[p]=create(p) end
                end
            end
        end
        for p,item in pairs(items) do
            if not keep[p] then
                if items==boxes then forget(item) else for _,o in ipairs(item) do forget(o) end end
                items[p]=nil
            end
        end
    end
    local function buildBox(p)
        local box=make("SelectionBox",ctx.Gui,"OmegaHitbox")
        box.Adornee=p;box.Color3=ctx.Theme().accent;box.LineThickness=0.035
        return box
    end
    local function buildTrail(p)
        local a=make("Attachment",p,"OmegaTrailStart")
        local b=make("Attachment",p,"OmegaTrailEnd")
        a.Position=Vector3.new(0,-0.05,0);b.Position=Vector3.new(0,0.05,0)
        local trail=make("Trail",p,"OmegaTrail")
        trail.Attachment0=a;trail.Attachment1=b;trail.Lifetime=0.19
        trail.FaceCamera=true;trail.LightEmission=1
        return {trail,a,b}
    end
    local tagClock=0
    run(function(dt)
        tagClock=tagClock+dt
        if tagClock<0.09 then return end
        tagClock=0
        if s.OmegaBoxes or next(boxes) then syncObjects("OmegaBoxes","Hitbox",boxes,buildBox) end
        if s.ESP and s.OmegaTrails then syncObjects("OmegaTrails","Projectile",trails,buildTrail)
        elseif next(trails) then clearTrails() end
    end)
    toggle("OmegaSpectators","SPECTATOR ALERT  ·  PUBLISHED")
    local spectatorStatus=ctx.Info("Requiere el atributo público SpectatingUserId.",39)
    local watchers,checkClock=0,0
    cleanup(function() watchers=0;spectatorStatus.Text="Requiere el atributo público SpectatingUserId." end)
    run(function(dt)
        checkClock=checkClock+dt
        if checkClock<0.7 then return end
        checkClock=0
        if not s.OmegaSpectators then watchers=0;spectatorStatus.Text="Requiere el atributo público SpectatingUserId.";return end
        local n,known=0,false
        for _,p in ipairs(ctx.Players:GetPlayers()) do
            if p~=me then
                local id=p:GetAttribute("SpectatingUserId")
                if type(id)=="number" then known=true;if id==me.UserId then n=n+1 end end
            end
        end
        if n>watchers then ctx.Notify("Espectadores publicados · "..n) end
        watchers=n
        spectatorStatus.Text=known and "Espectadores publicados · "..n or "El juego no publica datos de espectadores."
    end)
    page("LEGIT","ANIMACIONES  /  MODELO DE CÁMARA")
    ctx.Info("Pausa animaciones de primera persona reconocidas por el nombre. Afecta a modelos de cámara con Animator.",57)
    local animationKinds={
        {"OmegaSprintAnim","NO SPRINT ANIMATION",{"sprint","running"}},
        {"OmegaShootAnim","NO SHOOT ANIMATION",{"shoot","fire"}},
        {"OmegaEquipAnim","NO EQUIP ANIMATION",{"equip","draw"}},
        {"OmegaReloadAnim","NO RELOAD ANIMATION",{"reload"}}
    }
    local paused={}
    local function resume(track)
        local v=paused[track]
        if v~=nil then pcall(function() if track.IsPlaying and track.Speed==0 then track:AdjustSpeed(v) end end) end
        paused[track]=nil
    end
    local function resumeAll() for track in pairs(paused) do resume(track) end end
    cleanup(resumeAll)
    local function freezeSelected()
        local cam=ctx.GetCamera()
        local needed=false
        for _,kind in ipairs(animationKinds) do if s[kind[1]] then needed=true end end
        if not cam or not needed then resumeAll();return end
        local keep={}
        for i,obj in ipairs(cam:GetDescendants()) do
            if i>1024 then break end
            if obj:IsA("Animator") and (not me.Character or not obj:IsDescendantOf(me.Character)) then
                for _,track in ipairs(obj:GetPlayingAnimationTracks()) do
                    local name=(track.Name.." "..(track.Animation and track.Animation.Name or "")):lower()
                    local match=false
                    for _,kind in ipairs(animationKinds) do
                        if s[kind[1]] then
                            for _,token in ipairs(kind[3]) do if name:find(token,1,true) then match=true;break end end
                        end
                    end
                    if match and track.IsPlaying then
                        keep[track]=true
                        if track.Speed~=0 then
                            paused[track]=track.Speed
                            track:AdjustSpeed(0)
                        end
                    end
                end
            end
        end
        for track in pairs(paused) do if not keep[track] then resume(track) end end
    end
    for _,kind in ipairs(animationKinds) do toggle(kind[1],kind[2],freezeSelected) end
    local animClock=0
    run(function(dt)
        animClock=animClock+dt
        if animClock>=0.1 then animClock=0;freezeSelected() end
    end)
    page("PLAYER","POSTURA LOCAL")
    local lastNeck
    local function resetNeck() release("neck");lastNeck=nil end
    cleanup(resetNeck)
    local function neck(v)
        resetNeck()
        if not v then return end
        local c=me.Character
        local joint=c and c:FindFirstChild("Neck",true)
        if not joint or not joint:IsA("Motor6D") then
            s.OmegaNeck=false;ctx.Notify("El personaje necesita una unión Neck compatible.");return
        end
        lastNeck=joint
        put("neck",joint,"C0",CFrame.new(0,0.5,0)*joint.C0)
    end
    toggle("OmegaNeck","LONG NECK  ·  LOCAL",neck)
    on(me.CharacterRemoving,function() if lastNeck then resetNeck();s.OmegaNeck=false;refresh() end end)
    page("MOVEMENT")
    link("LONG NECK  ·  CHARACTER","LONG NECK  ·  LOCAL")
    toggle("OmegaRotate","SPINBOT  ·  LOCAL ROTATION",function(v) if not v then release("rotation") end end)
    val("OmegaRate","Rotation speed",120,30,360,15," °/s")
    run(function(dt)
        if not s.OmegaRotate then return end
        local c,h,r=body()
        if not r or not h or h.Health<=0 or h.Sit or r.Anchored or s.Fly or ctx.CameraBusy() or ctx.MenuOpen() or not ctx.WindowFocused() then
            release("rotation");return
        end
        put("rotation",h,"AutoRotate",false)
        r.CFrame=r.CFrame*CFrame.Angles(0,math.rad(s.OmegaRate)*math.min(dt,0.05),0)
    end)
    page("CONFIGS","GRÁFICAS  /  48 MUESTRAS")
    ctx.Button("FPS GRAPH",function() ui.jumpTo({page="Stats",control=ui.fpsChart}) end)
    ctx.Button("PING GRAPH",function() ui.jumpTo({page="Stats",control=ui.pingChart}) end)

    page("CONFIGS","OMEGA   /   PREFERENCIAS")
    ctx.Button("CUSTOM THEME  ·  INTERFAZ",function() gotoLabel("APPLY CUSTOM THEME") end)
    link("MENU KEY","TOGGLE MENU")
    local silent=ctx.Button("SILENT LOAD",function()
        s.LoadingScreen=not s.LoadingScreen
        ctx.Refresh()
    end)
    ctx.AddRefresher(function() silent.Text="SILENT LOAD : "..(s.LoadingScreen and "OFF" or "ON") end)
    toggle("OmegaStreamer","STREAMER MODE  ·  ESP / RADAR")
    link("FPS BOOST  ·  PERFORMANCE MODE","Performance Mode")
    local timeLabel=ctx.Info("RUNTIME",32)
    local interval=0
    on(rs.Heartbeat,function(dt)
        interval=interval+dt
        if interval>=0.5 and living and selectedTab=="CONFIGS" and ctx.MenuOpen() then
            interval=0
            local t=math.floor(os.clock()-v44.started)
            timeLabel.Text=string.format("RUNTIME    %02d:%02d:%02d",math.floor(t/3600),math.floor(t/60)%60,t%60)
        end
    end)
    page("CONFIGS","ACCESOS  /  AJUSTES COMPARTIDOS")
    link("CUSTOM CAMERA ZOOM  ·  SETTING","Camera zoom distance")
    link("CUSTOM CAMERA FOV  ·  SETTING","Camera FOV value")
    link("FOV VISIBLE","Show FOV")
    link("FOV RADIUS  ·  SETTING","FOV radius")
    link("AIMBOT SMOOTHNESS","Aimbot response")
    ctx.Button("PERFILES / IMPORTAR / EXPORTAR",function() selectTab("Settings") end)
    page("CONFIGS","SESIÓN")
    local place=tostring(game.PlaceId or "")
    local output=ctx.TextInput("Game / Place ID",place,function() end,64)
    local function copy(value)
        output.Text=value
        local writer=setclipboard or v48.resolve("setclipboard")
        if type(writer)=="function" and pcall(writer,value) then ctx.Notify("Copiado.");return end
        ctx.Notify("Selecciona y copia el texto del campo de ID.")
    end
    ctx.Button("COPY GAME/ID",function() copy(place) end)
    ctx.Button("COPY GAME LINK",function() copy("https://www.roblox.com/games/"..place) end)
    local askUntil=0
    local rejoin
    rejoin=ctx.Button("REJOIN SERVER",function()
        if not allow() then return end
        if not game.PlaceId or game.PlaceId<=0 or type(game.JobId)~="string" or game.JobId=="" then ctx.Notify("Esta sesión no tiene un servidor público disponible.");return end
        if askUntil<=os.clock() then
            askUntil=os.clock()+4;rejoin.Text="REJOIN SERVER  ·  CONFIRMAR (4 s)";return
        end
        askUntil=0;rejoin.Text="REJOIN SERVER"
        local ok=pcall(function() game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId,game.JobId,me) end)
        if not ok then ctx.Notify("El servidor no ha aceptado la solicitud para volver.") end
    end)
    local function restoreJoin() askUntil=0;rejoin.Text="REJOIN SERVER" end
    cleanup(restoreJoin)
    run(function() if askUntil>0 and (os.clock()>=askUntil or selectedTab~="CONFIGS" or not ctx.MenuOpen()) then restoreJoin() end end)
    page("Home")
    ctx.Info("OMEGA   /   V5.3",23)
    ctx.Info("Escribe el nombre completo de una función en Buscar para consultar su disponibilidad.",43)
    ctx.Info("Arrastra el título para mover y la esquina para ajustar el tamaño. Usa − para ocultar o X para cerrar y restaurar.",57)
    ctx.Button("ABRIR CONFIGS",function() selectTab("CONFIGS") end)
    ctx.Button("ABRIR COSMÉTICOS",function() selectTab("Visuals") end)
    ctx.Button("PRÁCTICA DE PUNTERÍA",function() gotoLabel("AIM TRAINER") end)
    on(rs.Heartbeat,function(dt)
        if not living or not ctx.Enabled() then return end
        for _,item in ipairs(ticks) do
            if not item.failed then
                local ok,msg=pcall(item.fn,dt)
                if not ok then
                    item.failed=true
                    ctx.Record("Omega V5.3: "..tostring(msg),true)
                    ctx.Notify("Un control de Omega se ha detenido. Revisa Rendimiento.")
                end
            end
        end
    end)
    refresh()
    return api
end

    )(ctx)

    container = pages.Main
    info("V5.3 · Estabilización y replay en LEGIT. Textos en SPOOF y apariencias en Cosméticos. Se conservan las funciones anteriores. Danio, municion y respawn del servidor siguen sin adaptador.", 90)
end

container = pages.Settings
info("OMEGA V5.3 / COMPATIBILIDAD", 26)
local capabilityStatus = info(v48.inputReport(), 112)
button("REVISAR APIS DISPONIBLES", function() capabilityStatus.Text = v48.inputReport() end)
info("Las funciones de cliente pueden ser corregidas por el servidor. No se descargan scripts ni se prueban clics al detectar APIs. Las opciones no compatibles indican el motivo.", 85)
container = pages.Main
if v47.watchObject then for _, obj in ipairs(gui:GetDescendants()) do v47.watchObject(obj) end end

applyTheme()
record("Omega Hub V5.3 listo en modo seguro")
if v47.startup then v47.startup() end

-- ARRASTRAR MENU: raton y toque; no cambia el tamano durante el arrastre.
do
    local dragInput, dragStart, startPos
    table.insert(connections, title.InputBegan:Connect(function(input)
        if not active or dragInput then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragInput, dragStart, startPos = input, input.Position, frame.Position
        end
    end))
    table.insert(connections, UIS.InputChanged:Connect(function(input)
        if not active or not dragInput then return end
        if (dragInput.UserInputType == Enum.UserInputType.Touch and input == dragInput)
            or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
    table.insert(connections, UIS.InputEnded:Connect(function(input)
        if dragInput and (input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1)) then
            dragInput = nil
            if v45.applyScale then v45.applyScale() end
        end
    end))
    table.insert(connections, UIS.WindowFocusReleased:Connect(function()
        dragInput = nil
        if active and v45.applyScale then v45.applyScale() end
    end))
end

-- ESP

local function updateESP()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= me then
            local c = p.Character
            local h = highlights[p]

            if h and h.Parent ~= c then
                h:Destroy()
                highlights[p] = nil
            end

            if settings.ESP and c then
                if not highlights[p] then
                    local esp = Instance.new("Highlight")
                    esp.Name = "RivalsESP"
                    esp.FillColor =
                        Color3.fromRGB(255, 255, 255)
                    esp.OutlineColor =
                        Color3.new(1, 1, 1)
                    esp.FillTransparency = 0.70
                    esp.DepthMode =
                        Enum.HighlightDepthMode.AlwaysOnTop
                    esp.Parent = c
                    highlights[p] = esp
                end
            elseif highlights[p] then
                highlights[p]:Destroy()
                highlights[p] = nil
            end
        end
    end
end

-- FLY

stopFly = function()
    if v48.v49.motion then v48.v49.motion.ResetFly() end
    if flyVelocity then
        flyVelocity:Destroy()
        flyVelocity = nil
    end

    if flyAttachment then
        flyAttachment:Destroy()
        flyAttachment = nil
    end
end

-- Restablecer el estado fisico al desaparecer el personaje.
table.insert(connections, me.CharacterRemoving:Connect(function()
    restoreCollisions()
    stopFly()
end))

-- NOCLIP: actualizar las colisiones antes de la simulacion.
-- PreSimulation sustituye al antiguo evento Stepped.
table.insert(connections, RunService.PreSimulation:Connect(function()
    local ok, err = pcall(function()
    if not active then return end
    if testMode or v45.safe or not settings.NoClip then
        if noclipCharacter or next(savedCollisions) then
            restoreCollisions()
        end
        return
    end

    local char = me.Character
    if char ~= noclipCharacter then
        restoreCollisions()
        noclipCharacter = char
    end
    if not char then return end

    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            if savedCollisions[part] == nil then
                savedCollisions[part] = part.CanCollide
            end
            part.CanCollide = false
        end
    end
    end)
    if not ok then
        settings.NoClip = false
        pcall(restoreCollisions)
        styleToggle("NoClip")
        record("NoClip desactivado: " .. tostring(err), true)
    end
end))

-- RAGEBOT / KNIFE BACKSTAB
-- Activar solamente en duelos privados acordados con el otro jugador.
-- No se cambia el arma: el usuario equipa Knife antes de comenzar.
-- La deteccion de ronda es heuristica; el V4 no contiene la API de RIVALS.
-- El estado no se guarda en las preferencias ni se activa automaticamente.
do
    local rage = {}

    local function rageParameters()
        local assistant = v48.v5 and v48.v5.aim
        if assistant then return assistant.RageParameters(), assistant.RageRevision() end
        return {distance = 2.5, clickDelay = 0.045, startWindow = 3}, 0
    end

    local function rageToolAllowed()
        local assistant = v48.v5 and v48.v5.aim
        if assistant then return assistant.RageToolAllowed() end
        return true, nil, me.Character and me.Character:FindFirstChildOfClass("Tool")
    end

    local function status(message)
        if rageStatusLabel and rageStatusLabel.Parent then
            local messageText = "Ragebot: " .. message
            if rageStatusLabel.Text ~= messageText then
                rageStatusLabel.Text = messageText
                record(messageText)
            end
        end
    end

    local function liveRoot(player)
        local char = player and player.Character
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not humanoid or humanoid.Health <= 0
            or not root or not root:IsA("BasePart") then
            return nil, nil, char
        end
        return root, humanoid, char
    end

    -- Selector independiente. En AUTO se mantiene el criterio original
    -- de un solo adversario inequivoco, sin depender de FOV ni de Aimbot.
    local function findRageTarget()
        if rageTargetMode == "NONE" then return nil, "sin objetivo; elige jugador o AUTO" end
        if selectedRageTarget then
            if selectedRageTarget.Parent ~= Players then
                return nil, "el objetivo salio; elige RAGEBOT TARGET"
            end
            if selectedRageTarget ~= me and liveRoot(selectedRageTarget) then
                return selectedRageTarget
            end
            return nil, "esperando al objetivo de Ragebot"
        end
        local candidate
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= me then
                local ally = not me.Neutral and not p.Neutral
                    and me.Team ~= nil and me.Team == p.Team
                if not ally then
                    if candidate then
                        return nil, "selecciona RAGEBOT TARGET para evitar otro jugador"
                    end
                    candidate = p
                end
            end
        end
        if candidate and liveRoot(candidate) then return candidate end
        return nil, "esperando rival vivo"
    end

    -- Atributos opcionales: solo se usan si el juego los expone realmente.
    -- No se presupone que RIVALS tenga ninguno de estos nombres.
    local roundKeys = {
        "RoundActive", "IsRoundActive", "RoundInProgress",
        "RoundState", "RoundPhase", "RoundStatus"
    }
    local activePhases = {
        active = true, playing = true, inprogress = true,
        started = true, live = true, fighting = true, combat = true,
        roundactive = true, roundstarted = true
    }
    local inactivePhases = {
        waiting = true, countdown = true, intermission = true,
        ended = true, finished = true, lobby = true, starting = true,
        preparation = true, loading = true, inactive = true,
        roundended = true, notstarted = true
    }
    local function readRoundSignal()
        local sources = {me, workspace}
        if me.Character then table.insert(sources, 2, me.Character) end
        for _, obj in ipairs(sources) do
            for _, key in ipairs(roundKeys) do
                local value = obj:GetAttribute(key)
                if type(value) == "boolean" then
                    return value
                elseif type(value) == "string" then
                    local phase = string.lower(value):gsub("[^%w]", "")
                    if activePhases[phase] then return true end
                    if inactivePhases[phase] then return false end
                end
            end
        end
        return nil
    end

    local function isFrozen(root, humanoid)
        return root.Anchored or humanoid.WalkSpeed <= 0
    end

    -- Las funciones de entrada no son parte de la API normal de LocalScript.
    -- Se elige una disponible y se comprueba su ejecucion con pcall.
    local function getClicker()
        return function()
            local ok, reason = v48.click(2)
            if not ok then error(reason, 0) end
        end
    end

    -- +Z local es la espalda del HumanoidRootPart (-Z es el frente).
    local function placeBehind(root, enemyRoot, parameters, waitingDelay)
        -- Hold camera/movement ownership through the configured delay, then expire.
        local reservation = math.max(0.20, math.min(0.5, math.max(0, waitingDelay or 0)) + 0.12)
        v48.rageBusyUntil = os.clock() + reservation
        if v48.v5.motion then v48.v5.motion.CancelTransient("ragebot") end
        if v48.v49.motion then v48.v49.motion.CancelTransient("ragebot") end
        local behind = enemyRoot.CFrame:PointToWorldSpace(
            Vector3.new(0, 0, parameters.distance)
        )
        root.CFrame = CFrame.lookAt(behind, enemyRoot.Position)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        local currentCamera = workspace.CurrentCamera
        if currentCamera then
            local head = enemyRoot.Parent:FindFirstChild("Head")
            local aim = head and head:IsA("BasePart") and head.Position or enemyRoot.Position
            currentCamera.CFrame = CFrame.lookAt(
                currentCamera.CFrame.Position, aim
            )
        end
    end

    resetRagebot = function()
        v48.rageBusyUntil = 0
        clearTable(rage)
        if settings.Ragebot and active and not testMode and not v45.safe then
            if rageTargetMode == "NONE" then
                status("sin objetivo; elige jugador o AUTO")
                return
            end
            local root, humanoid, char = liveRoot(me)
            rage.char = char
            rage.signal = readRoundSignal()
            rage.frozen = root and isFrozen(root, humanoid) or false
            rage.wasDead = false
            status("armado; esperando inicio de ronda (Knife manual)")
        else
            status("OFF")
        end
    end

    requestRagebot = function(reason)
        if not active or not settings.Ragebot or testMode or v45.safe or rageTargetMode == "NONE" then return end
        if rage.attack or rage.pending then return end
        local parameters, revision = rageParameters()
        rage.parameters, rage.configRevision = parameters, revision
        rage.pending = os.clock() + parameters.startWindow
        rage.reason = reason
        status("inicio detectado: " .. reason)
    end

    local function tickRagebot()
        if not active or not settings.Ragebot or testMode or v45.safe or rageTargetMode == "NONE" then return end
        local now = os.clock()
        local root, humanoid, char = liveRoot(me)
        local signal = readRoundSignal()
        local frozen = root and isFrozen(root, humanoid) or false
        local newCharacter = char and rage.char and char ~= rage.char
        local resumed = root and rage.frozen and not frozen
        local respawned = root and (newCharacter or rage.wasDead)

        -- Inicio confirmado si existe un indicador, o fallback de spawn /
        -- desbloqueo del personaje cuando no se conoce el estado de ronda.
        if signal == true and rage.signal ~= true then
            requestRagebot("round active")
        elseif signal == nil and (resumed or respawned) then
            requestRagebot(resumed and "unfreeze" or "respawn")
        end
        rage.signal = signal
        if char then rage.char = char end
        if root then rage.frozen = frozen end
        rage.wasDead = not root
        local _, revision = rageParameters()
        if (rage.pending or rage.attack) and revision ~= rage.configRevision then
            rage.pending, rage.attack = nil, nil
            v48.rageBusyUntil = 0
            status("configuracion cambiada; intento cancelado")
            return
        end
        if not v48.canInput() then
            rage.attack = nil
            v48.rageBusyUntil = 0
            if rage.pending and now > rage.pending then rage.pending = nil end
            return
        end

        -- Un solo clic por intento. Se cancela si cambian los personajes,
        -- se desactiva el hub o el objetivo ya no esta disponible.
        if rage.attack then
            local attack = rage.attack
            local enemyRoot = liveRoot(attack.target)
            local toolAllowed, toolReason, tool = rageToolAllowed()
            if not root or root ~= attack.root or not enemyRoot
                or enemyRoot ~= attack.enemyRoot or frozen or settings.Fly
                or attack.targetRevision ~= rageTargetRevision
                or not toolAllowed or tool ~= attack.tool
                or (signal == false and attack.reason ~= "manual") then
                rage.attack = nil
                v48.rageBusyUntil = 0
                status(toolReason or "intento cancelado; esperando otra ronda")
                return
            end
            if now >= attack.clickAt then
                rage.attack = nil
                if UIS:GetFocusedTextBox() then
                    v48.rageBusyUntil = 0
                    status("cancelado: estas escribiendo")
                    return
                end
                local ok, err = pcall(function()
                    -- Ajuste final de posicion y orientacion antes del heavy.
                    placeBehind(root, enemyRoot, attack.parameters, 0)
                    local permitted, why, equipped = rageToolAllowed()
                    local _, currentRevision = rageParameters()
                    if not permitted or equipped ~= attack.tool or currentRevision ~= attack.configRevision then
                        error(why or "Tool/configuracion cambiados antes del clic", 0)
                    end
                    attack.click()
                end)
                if ok then
                    status("clic derecho enviado; esperando siguiente ronda")
                else
                    v48.rageBusyUntil = 0
                    status("no se pudo enviar clic/TP; revisa Xeno")
                    record("Ragebot: " .. tostring(err), true)
                end
            end
            return
        end

        if not rage.pending then return end
        if now > rage.pending then
            rage.pending = nil
            status("sin inicio valido. " .. settings.ManualKey .. " para prueba manual")
            return
        end
        if signal == false and rage.reason ~= "manual" then
            rage.pending = nil
            status("esperando inicio de ronda")
            return
        end
        if not root or frozen then return end
        if settings.Fly then
            status("desactiva Fly antes de usar Ragebot")
            return
        end
        if UIS:GetFocusedTextBox() then return end
        local toolAllowed, toolReason, tool = rageToolAllowed()
        if not toolAllowed then status(toolReason); return end
        local target, reason = findRageTarget()
        if not target then
            status(reason)
            return
        end
        local enemyRoot = liveRoot(target)
        if not enemyRoot then return end
        local click = getClicker()
        if not click then
            rage.pending = nil
            status("sin API de clic derecho compatible")
            return
        end
        local reasonForAttack = rage.reason
        local parameters = rage.parameters or rageParameters()
        rage.pending = nil
        local ok, err = pcall(placeBehind, root, enemyRoot, parameters, parameters.clickDelay)
        if not ok then
            v48.rageBusyUntil = 0
            status("error de teletransporte")
            record("Ragebot: " .. tostring(err), true)
            return
        end
        rage.attack = {
            root = root, target = target, enemyRoot = enemyRoot,
            targetRevision = rageTargetRevision, configRevision = rage.configRevision,
            tool = tool, parameters = parameters,
            clickAt = now + parameters.clickDelay, click = click, reason = reasonForAttack
        }
        status("TP a " .. target.DisplayName .. "; enviando heavy")
    end

    table.insert(connections, RunService.Heartbeat:Connect(function()
        if not active or not settings.Ragebot or testMode or v45.safe or rageTargetMode == "NONE" then return end
        local ok, err = pcall(tickRagebot)
        if not ok then
            settings.Ragebot = false
            resetRagebot()
            if buttons.Ragebot then
                buttons.Ragebot.Text = "Ragebot : OFF"
                buttons.Ragebot.BackgroundColor3 = theme().button
            end
            status("OFF por error; consulta consola")
            record("Ragebot: " .. tostring(err), true)
        end
    end))
end

-- BUCLE PRINCIPAL

local espTimer = 0
table.insert(connections, RunService.RenderStepped:Connect(function(dt)
    if not active then return end
    camera = workspace.CurrentCamera
    if not camera or testMode or v45.safe then return end
    if v48.extras then
        local ok, err = pcall(v48.extras.UpdateESP, dt)
        if not ok then
            settings.ESP = false
            pcall(v48.extras.ClearESP)
            styleToggle("ESP")
            if not v48.espError then record("ESP: " .. tostring(err), true); v48.espError = true end
        end
    elseif settings.ESP then
        espTimer = espTimer + dt
        if espTimer >= 0.3 then
            espTimer = 0
            local ok, err = pcall(updateESP)
            if not ok then settings.ESP = false; clearHighlights(); styleToggle("ESP"); record("ESP: " .. tostring(err), true) end
        end
    end
    if not (settings.Aimbot or settings["Aimbot V2"]) or settings.OmegaTraining or UIS:GetFocusedTextBox() or not v48.windowFocused or v48.automationBusy() then return end
    local ok, err = pcall(function()
        if v48.v49.aim and not v48.v49.aim.CanAim() then return end
        local target = getTarget()
        if not validTarget(target) then return end
        local part
        if v48.extras then part = v48.extras.AimPart(target)
        else part = target.Character:FindFirstChild("Head") end
        if not part or not part:IsA("BasePart") then return end
        if v48.extras and not v48.extras.AimAllowed(target) then return end
        local smooth = v48.extras and v48.extras.Smoothness(settings["Aimbot V2"]) or (settings["Aimbot V2"] and 0.65 or settings.Smoothness)
        local alpha = 1 - (1 - clamp(smooth, 0.001, 1)) ^ clamp(dt * 60, 0, 6)
        local origin = camera.CFrame.Position
        local aimPosition = v48.v49.aim and v48.v49.aim.AimPosition(target, part) or part.Position
        if aimPosition and settings.OmegaShake then
            local t=os.clock()*13
            aimPosition=aimPosition + Vector3.new(math.sin(t), math.cos(t*1.6), 0)*(settings.OmegaJitter or 0.12)
        end
        if aimPosition and (aimPosition - origin).Magnitude > 0.001 then
            camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(origin, aimPosition), alpha)
        end
    end)
    if not ok then
        settings.Aimbot, settings["Aimbot V2"] = false, false
        styleToggle("Aimbot"); styleToggle("Aimbot V2")
        record("Aimbot desactivado: " .. tostring(err), true)
    end
end))

-- FLY: bucle fisico independiente del renderizado de la camara.
table.insert(connections, RunService.PreSimulation:Connect(function(dt)
    local ok, err = pcall(function()
    if not active then return end

    if testMode or v45.safe or not settings.Fly or (v48.gameplay and v48.gameplay.BlockMovement and v48.gameplay.BlockMovement()) then
        if flyAttachment or flyVelocity then stopFly() end
        return
    end
    local char = me.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    local currentCamera = workspace.CurrentCamera

    if not root or not root:IsA("BasePart")
        or not humanoid or humanoid.Health <= 0 or not currentCamera then
        stopFly()
        return
    end

    if not flyAttachment or flyAttachment.Parent ~= root
        or not flyVelocity or flyVelocity.Parent ~= root then
        stopFly()

        flyAttachment = Instance.new("Attachment")
        flyAttachment.Parent = root

        flyVelocity = Instance.new("LinearVelocity")
        flyVelocity.Attachment0 = flyAttachment
        flyVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
        flyVelocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        flyVelocity.MaxForce = math.huge
        flyVelocity.VectorVelocity = Vector3.zero
        flyVelocity.Parent = root
    end

    local direction = Vector3.zero
    local cf = currentCamera.CFrame

    if not UIS:GetFocusedTextBox() then
        if UIS:IsKeyDown(Enum.KeyCode.W) then
            direction = direction + cf.LookVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.S) then
            direction = direction - cf.LookVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.A) then
            direction = direction - cf.RightVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.D) then
            direction = direction + cf.RightVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then
            direction = direction + Vector3.yAxis
        end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift)
            or UIS:IsKeyDown(Enum.KeyCode.RightShift) then
            direction = direction - Vector3.yAxis
        end
    end

    if v48.v49.motion then
        flyVelocity.VectorVelocity = v48.v49.motion.TransformFly(direction, dt or 1 / 60, root)
    else
        flyVelocity.VectorVelocity = direction.Magnitude > 0 and direction.Unit * settings.FlySpeed or Vector3.zero
    end
    end)
    if not ok then
        settings.Fly = false
        pcall(stopFly)
        styleToggle("Fly")
        record("Fly desactivado: " .. tostring(err), true)
    end
end))

-- LIMPIEZA

cleanup = function()
    if not active then return end
    if settings.AutoSave and v44.autoSave then v44.autoSave(true) end
    v48.v49.stop(true)
    v48.releaseInput()
    for _, module in pairs({v48.gameplay, v48.extras, v48.effects}) do
        if module and module.Destroy then local ok, err = pcall(module.Destroy); if not ok then record("Cleanup: " .. tostring(err), true) end end
    end
    if v47.finish then local ok,err=pcall(v47.finish);if not ok then record("V4.7 cleanup: "..tostring(err),true) end end
    settings.CustomCameraFOV = false
    if v46.syncCamera then v46.syncCamera() end
    active = false
    closeDropdown()
    if ui.cancelKeyCapture then ui.cancelKeyCapture() end
    testMode = false
    settings.Aimbot = false
    settings.Ragebot = false
    if resetRagebot then resetRagebot() end
    settings.ESP = false
    settings.TargetLock = false
    settings.Fly = false
    settings.NoClip = false
    settings["Aimbot V2"] = false
    selectedTarget = nil
    selectedRageTarget = nil
    rageTargetMode = "NONE"
    rageTargetRevision = rageTargetRevision + 1

    -- Detener primero los eventos y el bucle principal.
    for _, conn in ipairs(connections) do
        if conn.Connected then
            conn:Disconnect()
        end
    end
    clearTable(connections)

    restoreCollisions()
    stopFly()

    clearHighlights()

    -- El circulo FOV y la ventana son hijos del mismo ScreenGui.
    gui:Destroy()
    if _G.RivalsV4Cleanup == cleanup then
        _G.RivalsV4Cleanup = nil
    end
    if _G.OmegaHubV53ClientCleanup == cleanup then _G.OmegaHubV53ClientCleanup = nil end
end
_G.RivalsV4Cleanup = cleanup
_G.OmegaHubV53ClientCleanup = cleanup
record("Omega Hub V5.3 listo. Comprueba las funciones locales en tu experiencia.")
