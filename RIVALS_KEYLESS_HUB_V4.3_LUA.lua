-- V4.3: sintaxis Lua estandar. Las API de Roblox y del entorno siguen siendo necesarias.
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

-- Cerrar una instancia anterior antes de crear la interfaz nueva.
for _, key in ipairs({"RivalsV4Cleanup", "RivalsV3Cleanup"}) do
    if type(_G[key]) == "function" then
        local ok, err = pcall(_G[key])
        if not ok then warn("Error al limpiar la instancia anterior: " .. tostring(err)) end
    end
end

local me = Players.LocalPlayer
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
local diagnostics = {entries = {}, errors = 0, last = "Iniciando V4.3"}
local function record(message, isError)
    local line = tostring(message):gsub("[%c]", " "):sub(1, 200)
    diagnostics.last = line
    if isError then diagnostics.errors = diagnostics.errors + 1 end
    if diagnostics.entries[#diagnostics.entries] ~= line then
        table.insert(diagnostics.entries, line)
        if #diagnostics.entries > 12 then table.remove(diagnostics.entries, 1) end
    end
    if isError then warn("Private Hub: " .. line) end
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

local settings = {
    Aimbot = false,
    Ragebot = false,
    ESP = false,
    TargetLock = false,
    Fly = false,
    NoClip = false,
    ["Aimbot V2"] = false,
    FlySpeed = 80,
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
    CloseKey = "End"
}

-- Solo se guardan preferencias visuales y atajos; nunca funciones de juego.
-- La persistencia en disco es opcional: usa un unico archivo JSON local.
local preferenceKeys = {"FOV", "ShowFOV", "FOVColor", "Crosshair", "CrosshairSize", "CrosshairColor", "RGBMenu", "MenuOpacity", "Theme", "MenuKey", "ManualKey", "CloseKey"}
local defaults = copyTable(settings)
local prefsFile = "RivalsPrivateHubV43Prefs.json"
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
local function theme() return themes[settings.Theme] or themes[1] end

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
    out.FOV = clamp(out.FOV, 50, 700)
    out.FOVColor = clamp(math.floor(out.FOVColor), 1, 6)
    out.CrosshairColor = clamp(math.floor(out.CrosshairColor), 1, 6)
    out.CrosshairSize = clamp(out.CrosshairSize, 4, 24)
    out.MenuOpacity = clamp(out.MenuOpacity, 40, 100)
    out.Theme = clamp(math.floor(out.Theme), 1, #themes)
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
local function applyPreferences(source)
    for key, value in pairs(normalizedPreferences(source)) do settings[key] = value end
end
local function loadPreferences()
    -- La memoria V4.3 prevalece en la misma sesion, incluso si fallo el ultimo guardado en disco.
    if type(_G.RivalsV43Preferences) == "table" then
        applyPreferences(_G.RivalsV43Preferences)
        return
    end
    local source = _G.RivalsV4Preferences
    if type(readfile) == "function" then
        local exists = true
        if type(isfile) == "function" then
            local ok, result = pcall(isfile, prefsFile)
            exists = ok and result == true
        end
        if exists then
            local ok, result = pcall(function()
                return HttpService:JSONDecode(readfile(prefsFile))
            end)
            if ok and type(result) == "table" then
                source = result
                record("Preferencias JSON cargadas")
            elseif type(isfile) == "function" then
                record("JSON no valido; usando preferencias de sesion", true)
            end
        end
    end
    applyPreferences(source)
end
local function savePreferences()
    local saved = normalizedPreferences(settings)
    _G.RivalsV43Preferences = saved
    _G.RivalsV4Preferences = saved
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

-- SISTEMA DE OBJETIVOS

local function validTarget(p)
    if not p or p == me or p.Parent ~= Players then return false end

    local c = p.Character
    if not c then return false end

    local h = c:FindFirstChildOfClass("Humanoid")
    local head = c:FindFirstChild("Head")

    return h ~= nil and h.Health > 0 and head ~= nil
end

local function nearestTarget()
    camera = workspace.CurrentCamera
    if not camera then return nil end

    local center = camera.ViewportSize / 2
    local best = nil
    local bestDistance = settings.FOV

    for _, p in ipairs(Players:GetPlayers()) do
        if validTarget(p) then
            local head = p.Character.Head
            local pos, visible =
                camera:WorldToViewportPoint(head.Position)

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
    if settings.TargetLock then
        return validTarget(selectedTarget)
            and selectedTarget or nil
    end

    return nearestTarget()
end

-- GUI

local gui = Instance.new("ScreenGui")
gui.Name = "Private Hub V4.3"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(400, 460)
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
title.Size = UDim2.new(1, -82, 0, 45)
title.Position = UDim2.fromOffset(6, 0)
title.BackgroundTransparency = 1
title.Text = "PRIVATE HUB V4.3"
title.TextColor3 = theme().title
title.Font = Enum.Font.GothamBold
title.TextSize = 17
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextTruncate = Enum.TextTruncate.AtEnd
title.Active = true
title.ZIndex = 3
title.Parent = frame

-- Barra de pestanas y paginas desplazables.
local tabNames = {"Main", "Visuals", "Stats", "Menu", "Settings"}
local pages, tabButtons = {}, {}
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -20, 0, 34)
tabBar.Position = UDim2.fromOffset(10, 48)
tabBar.BackgroundTransparency = 1
tabBar.ZIndex = 3
tabBar.Parent = frame

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 4)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabBar

local selectedTab = "Main"
local function selectTab(name)
    if ui.closeDropdown then ui.closeDropdown() end
    if ui.cancelKeyCapture then ui.cancelKeyCapture() end
    selectedTab = name
    for _, key in ipairs(tabNames) do
        pages[key].Visible = key == name
        tabButtons[key].BackgroundColor3 = key == name
            and theme().on or theme().button
    end
end

for index, name in ipairs(tabNames) do
    local page = Instance.new("ScrollingFrame")
    page.Name = name .. "Page"
    page.Size = UDim2.new(1, -20, 1, -103)
    page.Position = UDim2.fromOffset(10, 94)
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
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = page

    local tab = Instance.new("TextButton")
    tab.Name = name .. "Tab"
    tab.Size = UDim2.new(0.2, -4, 1, 0)
    tab.LayoutOrder = index
    tab.BackgroundColor3 = theme().button
    tab.TextColor3 = Color3.new(1, 1, 1)
    tab.Font = Enum.Font.GothamBold
    tab.TextSize = 12
    tab.Text = name
    tab.ZIndex = 4
    tab.Parent = tabBar
    Instance.new("UICorner", tab).CornerRadius = UDim.new(0, 7)
    tabButtons[name] = tab
    local thisTab = name
    table.insert(connections, tab.Activated:Connect(function()
        if active then selectTab(thisTab) end
    end))
end
selectTab("Main")
local container = pages.Main
local layoutOrder = 0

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
    b.Size = UDim2.new(1, -7, 0, 34)
    layoutOrder = layoutOrder + 1
    b.LayoutOrder = layoutOrder
    b.BackgroundColor3 = theme().button
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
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
    return b
end

local function toggle(name)
    buttons[name] = button(name .. " : OFF", function(b)
        if testMode then
            record("Modo de pruebas: funciones de juego desactivadas")
            return
        end
        settings[name] = not settings[name]
        if name == "ESP" and not settings.ESP then clearHighlights() end

        if name == "NoClip" and not settings.NoClip then
            restoreCollisions()
        elseif name == "Fly" and not settings.Fly and stopFly then
            stopFly()
        elseif name == "Ragebot" and resetRagebot then
            resetRagebot()
        end

        styleToggle(name)
        record(name .. (settings[name] and " ON" or " OFF"))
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
fovCircle.Visible = settings.ShowFOV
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
        frame.Visible = true
    elseif key == settings.ManualKey and requestRagebot and not testMode then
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

toggle("Aimbot")
toggle("ESP")
toggle("TargetLock")
toggle("Fly")
toggle("Aimbot V2")
toggle("NoClip")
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
    settings.TargetLock = player ~= nil and not testMode
    targetButton.Text = player and ("TARGET: " .. player.DisplayName) or "TARGET: AUTO"
    styleToggle("TargetLock")
end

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
    if player == selectedTarget then targetButton.Text = "TARGET: LEFT" end
    if highlights[player] then
        highlights[player]:Destroy()
        highlights[player] = nil
    end
end))
table.insert(connections, Players.PlayerAdded:Connect(closeDropdown))

local speedButton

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

local function applyVisuals()
    fovCircle.Visible = settings.ShowFOV
    fovCircle.Size = UDim2.fromOffset(settings.FOV * 2, settings.FOV * 2)
    fovStroke.Color = palette[settings.FOVColor][2]
    crosshair.Visible = settings.Crosshair
    local length = settings.CrosshairSize
    local offset = length / 2 + 3
    for i, line in ipairs(crossLines) do
        line.BackgroundColor3 = palette[settings.CrosshairColor][2]
        if i <= 2 then
            line.Size = UDim2.fromOffset(length, 2)
            line.Position = UDim2.fromOffset(i == 1 and -offset or offset, 0)
        else
            line.Size = UDim2.fromOffset(2, length)
            line.Position = UDim2.fromOffset(0, i == 3 and -offset or offset)
        end
    end
    frame.BackgroundTransparency = 1 - settings.MenuOpacity / 100
    if not settings.RGBMenu then stroke.Color = theme().accent end
end

local refreshers = {}
local function refreshControls()
    applyVisuals()
    for _, refresh in ipairs(refreshers) do refresh() end
end
local function applyTheme()
    local colors = theme()
    frame.BackgroundColor3 = colors.background
    title.TextColor3 = colors.title
    if not settings.RGBMenu then stroke.Color = colors.accent end
    for _, b in ipairs(normalButtons) do b.BackgroundColor3 = colors.button end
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
    label.Parent = container
    return label
end

rageStatusLabel = info("Ragebot: OFF. Equipa Knife manualmente.", 55)
local rageHelp = info("", 68)
table.insert(refreshers, function()
    rageHelp.Text = "Ragebot: elige jugador o AUTO expresamente. NONE no ataca. " .. settings.ManualKey .. ": prueba manual. No combinar con Fly."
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
    holder.Size = UDim2.new(1, -7, 0, 57)
    themePart(holder, "BackgroundColor3", "holder")
    holder.ZIndex = 4
    holder.Parent = container
    Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 7)

    local valueLabel = Instance.new("TextLabel")
    valueLabel.Size = UDim2.new(1, -20, 0, 25)
    valueLabel.Position = UDim2.fromOffset(10, 3)
    valueLabel.BackgroundTransparency = 1
    valueLabel.TextColor3 = Color3.new(1, 1, 1)
    valueLabel.Font = Enum.Font.GothamBold
    valueLabel.TextSize = 12
    valueLabel.TextXAlignment = Enum.TextXAlignment.Left
    valueLabel.ZIndex = 5
    valueLabel.Parent = holder

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, -24, 0, 24)
    hit.Position = UDim2.fromOffset(12, 27)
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
        valueLabel.Text = label .. ": " .. tostring(settings[key]) .. (suffix or "")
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

container = pages.Visuals
visualToggle("ShowFOV", "Show FOV")
slider("FOV", "FOV radius", 50, 700, 25, " px")
colorButton("FOVColor", "FOV Color")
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
    for i = math.max(1, #diagnostics.entries - 5), #diagnostics.entries do
        table.insert(entries, "- " .. diagnostics.entries[i])
    end
    logLabel.Text = #entries > 0 and table.concat(entries, "\n") or "Sin eventos"
end
button("REFRESH DIAGNOSTICS", refreshDiagnostics)
button("CLEAR LOG", function()
    clearTable(diagnostics.entries)
    diagnostics.errors = 0
    diagnostics.last = "Log borrado"
    refreshDiagnostics()
end)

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
        if frame.Visible and selectedTab == "Stats" then
            fpsLabel.Text = string.format("FPS: %.0f", fpsFrames / fpsElapsed)
        end
        fpsElapsed, fpsFrames = 0, 0
    end
    if statElapsed >= 1 then
        statElapsed = 0
        if frame.Visible and selectedTab == "Stats" then
            pingLabel.Text = readPing()
            refreshDiagnostics()
        end
    end
    if settings.RGBMenu and frame.Visible then
        rgbElapsed = (rgbElapsed + dt * 0.2) % 1
        rgbUpdate = rgbUpdate + dt
        if rgbUpdate >= 1/30 then
            rgbUpdate = 0
            stroke.Color = Color3.fromHSV(rgbElapsed, 0.85, 1)
        end
    end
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
    menuHelp.Text = settings.MenuKey .. ": mostrar menu. " .. settings.CloseKey .. ": cerrar completamente. " .. settings.ManualKey .. ": Ragebot manual (si esta activado)."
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
local keyLabels = {MenuKey = "SHOW MENU", ManualKey = "RAGEBOT MANUAL", CloseKey = "CLOSE EVERYTHING"}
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
            keyStatus.Text = "Atajo cambiado. Guarda preferencias para conservarlo."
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
        return targetButton ~= rageTargetButton and #dropdowns == 2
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
applyTheme()
record("V4.3: interfaz preparada")

-- ARRASTRAR MENU

local dragging = false
local dragStart, startPos

table.insert(connections,
    title.InputBegan:Connect(function(input)
        if input.UserInputType ==
            Enum.UserInputType.MouseButton1 then

            dragging = true
            dragStart = input.Position
            startPos = frame.Position
        end
    end)
)

table.insert(connections,
    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType ==
            Enum.UserInputType.MouseMovement then

            local delta = input.Position - dragStart

            frame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)
)

table.insert(connections,
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType ==
            Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
)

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
    if not active then return end
    if testMode or not settings.NoClip then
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
end))

-- RAGEBOT / KNIFE BACKSTAB
-- Activar solamente en duelos privados acordados con el otro jugador.
-- No se cambia el arma: el usuario equipa Knife antes de comenzar.
-- La deteccion de ronda es heuristica; el V4 no contiene la API de RIVALS.
-- El estado no se guarda en las preferencias ni se activa automaticamente.
do
    local DISTANCE_BEHIND = 2.5
    local CLICK_DELAY = 0.045
    local START_WINDOW = 3
    local rage = {}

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
        if type(mouse2click) == "function" then
            return function() mouse2click() end
        end
        if type(mouse2press) == "function" and type(mouse2release) == "function" then
            local press, release = mouse2press, mouse2release
            return function()
                press()
                task.delay(0.04, function() pcall(release) end)
            end
        end
        local ok, vim = pcall(function()
            return game:GetService("VirtualInputManager")
        end)
        if ok and vim then
            return function()
                local pos = UIS:GetMouseLocation()
                local currentCamera = workspace.CurrentCamera
                if currentCamera and UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then
                    pos = currentCamera.ViewportSize / 2
                end
                vim:SendMouseButtonEvent(pos.X, pos.Y, 1, true, game, 0)
                task.delay(0.04, function()
                    pcall(function()
                        vim:SendMouseButtonEvent(pos.X, pos.Y, 1, false, game, 0)
                    end)
                end)
            end
        end
        return nil
    end

    -- +Z local es la espalda del HumanoidRootPart (-Z es el frente).
    local function placeBehind(root, enemyRoot)
        local behind = enemyRoot.CFrame:PointToWorldSpace(
            Vector3.new(0, 0, DISTANCE_BEHIND)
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
        clearTable(rage)
        if settings.Ragebot and active and not testMode then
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
        if not active or not settings.Ragebot or testMode or rageTargetMode == "NONE" then return end
        if rage.attack or rage.pending then return end
        rage.pending = os.clock() + START_WINDOW
        rage.reason = reason
        status("inicio detectado: " .. reason)
    end

    local function tickRagebot()
        if not active or not settings.Ragebot or testMode or rageTargetMode == "NONE" then return end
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

        -- Un solo clic por intento. Se cancela si cambian los personajes,
        -- se desactiva el hub o el objetivo ya no esta disponible.
        if rage.attack then
            local attack = rage.attack
            local enemyRoot = liveRoot(attack.target)
            if not root or root ~= attack.root or not enemyRoot
                or enemyRoot ~= attack.enemyRoot or frozen or settings.Fly
                or attack.targetRevision ~= rageTargetRevision
                or (signal == false and attack.reason ~= "manual") then
                rage.attack = nil
                status("intento cancelado; esperando otra ronda")
                return
            end
            if now >= attack.clickAt then
                rage.attack = nil
                if UIS:GetFocusedTextBox() then
                    status("cancelado: estas escribiendo")
                    return
                end
                local ok, err = pcall(function()
                    -- Ajuste final de posicion y orientacion antes del heavy.
                    placeBehind(root, enemyRoot)
                    attack.click()
                end)
                if ok then
                    status("clic derecho enviado; esperando siguiente ronda")
                else
                    status("no se pudo enviar clic/TP; revisa Xeno")
                    record("Ragebot: " .. tostring(err), true)
                end
            end
            return
        end

        if not rage.pending then return end
        if now > rage.pending then
            rage.pending = nil
            status("sin inicio valido. F8 para prueba manual")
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
        rage.pending = nil
        local ok, err = pcall(placeBehind, root, enemyRoot)
        if not ok then
            status("error de teletransporte")
            record("Ragebot: " .. tostring(err), true)
            return
        end
        rage.attack = {
            root = root, target = target, enemyRoot = enemyRoot,
            targetRevision = rageTargetRevision,
            clickAt = now + CLICK_DELAY, click = click, reason = reasonForAttack
        }
        status("TP a " .. target.DisplayName .. "; enviando heavy")
    end

    table.insert(connections, RunService.Heartbeat:Connect(function()
        if not active or not settings.Ragebot or testMode or rageTargetMode == "NONE" then return end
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

table.insert(connections,
    RunService.RenderStepped:Connect(function(dt)
        if not active then return end

        camera = workspace.CurrentCamera
        if not camera then return end

        if testMode then return end
        if settings.ESP then
            espTimer = espTimer + dt
            if espTimer >= 0.3 then
                espTimer = 0
                local ok, err = pcall(updateESP)
                if not ok then
                    settings.ESP = false
                    clearHighlights()
                    styleToggle("ESP")
                    record("ESP: " .. tostring(err), true)
                end
            end
        end

        -- No buscar jugadores cada fotograma si ambos Aimbots estan apagados.
        if not (settings.Aimbot or settings["Aimbot V2"]) then return end
        local target = getTarget()

        -- AIMBOT / AIMBOT V2
        if validTarget(target) then

            local head = target.Character.Head

            camera.CFrame = camera.CFrame:Lerp(
                CFrame.lookAt(
                    camera.CFrame.Position,
                    head.Position
                ),
                settings["Aimbot V2"] and 0.65 or settings.Smoothness
            )
        end

    end)
)

-- FLY: bucle fisico independiente del renderizado de la camara.
table.insert(connections, RunService.PreSimulation:Connect(function()
    if not active then return end

    if testMode or not settings.Fly then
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

    flyVelocity.VectorVelocity = direction.Magnitude > 0
        and direction.Unit * settings.FlySpeed or Vector3.zero
end))

-- LIMPIEZA

cleanup = function()
    if not active then return end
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
end

_G.RivalsV4Cleanup = cleanup

record("V4.3 cargado")
print("PRIVATE HUB V4.3 LOADED - DROPDOWNS / DIAGNOSTICS / THEMES")
