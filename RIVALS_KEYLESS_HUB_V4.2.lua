local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Stats = game:GetService("Stats")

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
    MenuOpacity = 100
}

-- Solo se guardan preferencias visuales. Nunca se reactivan funciones al iniciar.
local preferenceKeys = {"FOV", "ShowFOV", "FOVColor", "Crosshair", "CrosshairSize", "CrosshairColor", "RGBMenu", "MenuOpacity"}
local defaults = table.clone(settings)
local prefs = _G.RivalsV4Preferences
if type(prefs) == "table" then
    for _, key in ipairs(preferenceKeys) do
        if type(prefs[key]) == type(defaults[key]) then
            settings[key] = prefs[key]
        end
    end
end
settings.FOV = math.clamp(settings.FOV, 50, 700)
settings.FOVColor = math.clamp(math.floor(settings.FOVColor), 1, 6)
settings.CrosshairColor = math.clamp(math.floor(settings.CrosshairColor), 1, 6)
settings.CrosshairSize = math.clamp(settings.CrosshairSize, 4, 24)
settings.MenuOpacity = math.clamp(settings.MenuOpacity, 40, 100)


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
    if not p or p == me then return false end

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
gui.Name = "Private Hub V4.2"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(400, 460)
frame.Position = UDim2.new(0.05, 0, 0.15, 0)
frame.BackgroundColor3 = Color3.fromRGB(18, 18, 27)
frame.Active = true
frame.ZIndex = 2
frame.Parent = gui

Instance.new("UICorner", frame).CornerRadius =
    UDim.new(0, 12)

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 45, 75)
stroke.Thickness = 2
stroke.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -82, 0, 45)
title.Position = UDim2.fromOffset(6, 0)
title.BackgroundTransparency = 1
title.Text = "PRIVATE HUB V4.2"
title.TextColor3 = Color3.fromRGB(255, 65, 95)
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
    selectedTab = name
    for _, key in ipairs(tabNames) do
        pages[key].Visible = key == name
        tabButtons[key].BackgroundColor3 = key == name
            and Color3.fromRGB(165, 35, 65) or Color3.fromRGB(43, 43, 56)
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
    tab.BackgroundColor3 = Color3.fromRGB(43, 43, 56)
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

local function button(text, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -7, 0, 34)
    layoutOrder += 1
    b.LayoutOrder = layoutOrder
    b.BackgroundColor3 = Color3.fromRGB(43, 43, 56)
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
            if active then callback(b) end
        end)
    )

    return b
end

local function toggle(name)
    buttons[name] = button(name .. " : OFF", function(b)
        settings[name] = not settings[name]

        if name == "NoClip" and not settings.NoClip then
            restoreCollisions()
        elseif name == "Fly" and not settings.Fly and stopFly then
            stopFly()
        elseif name == "Ragebot" and resetRagebot then
            resetRagebot()
        end

        b.Text = name .. (
            settings[name] and " : ON" or " : OFF"
        )

        b.BackgroundColor3 = settings[name]
            and Color3.fromRGB(165, 35, 65)
            or Color3.fromRGB(43, 43, 56)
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
        frame.Visible = false
    end
end))

-- Recuperar la ventana con K, salvo si se esta escribiendo.
table.insert(connections, UIS.InputBegan:Connect(function(input, processed)
    if processed or not active or UIS:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.K then
        frame.Visible = true
    elseif input.KeyCode == Enum.KeyCode.F8 and requestRagebot then
        requestRagebot("manual")
    elseif input.KeyCode == Enum.KeyCode.End and cleanup then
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

-- SELECTOR DE JUGADORES

local targetButton

targetButton = button("TARGET: AUTO", function()
    local list = {}

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= me then
            table.insert(list, p)
        end
    end

    table.sort(list, function(a, b)
        return a.Name < b.Name
    end)

    if #list == 0 then
        targetButton.Text = "TARGET: NO PLAYERS"
        return
    end

    local index = 0

    for i, p in ipairs(list) do
        if p == selectedTarget then
            index = i
            break
        end
    end

    selectedTarget = list[index % #list + 1]
    settings.TargetLock = true

    targetButton.Text =
        "TARGET: " .. selectedTarget.DisplayName

    buttons.TargetLock.Text = "TargetLock : ON"
    buttons.TargetLock.BackgroundColor3 =
        Color3.fromRGB(165, 35, 65)
end)

button("CLEAR TARGET", function()
    selectedTarget = nil
    settings.TargetLock = false
    targetButton.Text = "TARGET: AUTO"
    buttons.TargetLock.Text = "TargetLock : OFF"
    buttons.TargetLock.BackgroundColor3 =
        Color3.fromRGB(43, 43, 56)
end)

-- SELECTOR INDEPENDIENTE DEL RAGEBOT
-- No modifica selectedTarget, TargetLock ni los botones del Aimbot.
local rageTargetButton

local function setRageTarget(player)
    if selectedRageTarget ~= player then
        selectedRageTarget = player
        rageTargetRevision += 1
    end
    rageTargetButton.Text = player
        and ("RAGEBOT TARGET: " .. player.Name)
        or "RAGEBOT TARGET: AUTO"
end

rageTargetButton = button("RAGEBOT TARGET: AUTO", function()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= me then
            table.insert(list, p)
        end
    end
    table.sort(list, function(a, b)
        return a.Name < b.Name
    end)

    if #list == 0 then
        rageTargetButton.Text = "RAGEBOT TARGET: NO PLAYERS"
        return
    end

    local index = 0
    for i, p in ipairs(list) do
        if p == selectedRageTarget then
            index = i
            break
        end
    end
    setRageTarget(list[index % #list + 1])
end)
rageTargetButton.TextTruncate = Enum.TextTruncate.AtEnd

button("CLEAR RAGEBOT TARGET", function()
    setRageTarget(nil)
end)

-- Si el objetivo sale, conservar la seleccion explicita hasta que el
-- usuario elija otro o pulse CLEAR. No cambiar de rival por sorpresa.
table.insert(connections, Players.PlayerRemoving:Connect(function(player)
    if player == selectedRageTarget then
        rageTargetRevision += 1
        rageTargetButton.Text = "RAGEBOT TARGET: LEFT"
    end
end))

local speedButton

speedButton = button("FLY SPEED: 80", function()
    settings.FlySpeed += 20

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
local accent = Color3.fromRGB(255, 45, 75)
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
    if not settings.RGBMenu then stroke.Color = accent end
end

local refreshers = {}
local function refreshControls()
    applyVisuals()
    for _, refresh in ipairs(refreshers) do refresh() end
end

local function info(text, height)
    local label = Instance.new("TextLabel")
    layoutOrder += 1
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
info("Ragebot: elige RAGEBOT TARGET o AUTO antes de la ronda privada. F8: prueba manual. No combinar con Fly.", 62)

local function visualToggle(key, label)
    local control
    local function refresh()
        control.Text = label .. (settings[key] and " : ON" or " : OFF")
        control.BackgroundColor3 = settings[key]
            and Color3.fromRGB(165, 35, 65) or Color3.fromRGB(43, 43, 56)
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
    layoutOrder += 1
    holder.LayoutOrder = layoutOrder
    holder.Size = UDim2.new(1, -7, 0, 57)
    holder.BackgroundColor3 = Color3.fromRGB(32, 32, 43)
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
    track.BackgroundColor3 = Color3.fromRGB(70, 70, 85)
    track.BorderSizePixel = 0
    track.ZIndex = 6
    track.Parent = hit
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = accent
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
        local alpha = math.clamp((settings[key] - minValue) / (maxValue - minValue), 0, 1)
        fill.Size = UDim2.fromScale(alpha, 1)
        knob.Position = UDim2.fromScale(alpha, 0.5)
        valueLabel.Text = label .. ": " .. tostring(settings[key]) .. (suffix or "")
    end
    table.insert(refreshers, refresh)

    local function setFromX(x)
        local width = track.AbsoluteSize.X
        if width <= 0 then return end
        local alpha = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
        local value = minValue + math.floor(alpha * (maxValue - minValue) / step + 0.5) * step
        settings[key] = math.clamp(value, minValue, maxValue)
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

local fpsFrames, fpsElapsed, statElapsed, rgbElapsed = 0, 0, 0, 0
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
    fpsFrames += 1
    fpsElapsed += dt
    statElapsed += dt
    if fpsElapsed >= 0.5 then
        fpsLabel.Text = string.format("FPS: %.0f", fpsFrames / fpsElapsed)
        fpsElapsed, fpsFrames = 0, 0
    end
    if statElapsed >= 1 then
        statElapsed = 0
        pingLabel.Text = readPing()
    end
    if settings.RGBMenu then
        rgbElapsed = (rgbElapsed + dt * 0.2) % 1
        stroke.Color = Color3.fromHSV(rgbElapsed, 0.85, 1)
    end
end))

container = pages.Menu
visualToggle("RGBMenu", "RGB Border")
slider("MenuOpacity", "Menu opacity", 40, 100, 5, "%")
info("K: mostrar menu. End: cerrar completamente. F8: Ragebot manual (si esta activado).", 60)
button("MINIMIZE", function() frame.Visible = false end)

container = pages.Settings
local statusLabel
button("SAVE VISUAL SETTINGS", function()
    local saved = {}
    for _, key in ipairs(preferenceKeys) do saved[key] = settings[key] end
    _G.RivalsV4Preferences = saved
    statusLabel.Text = "Preferencias guardadas para esta sesion."
end)
button("RESET SETTINGS", function()
    for key, value in pairs(defaults) do settings[key] = value end
    if resetRagebot then resetRagebot() end
    selectedTarget = nil
    setRageTarget(nil)
    restoreCollisions()
    if stopFly then stopFly() end
    for _, h in pairs(highlights) do h:Destroy() end
    table.clear(highlights)
    for name, control in pairs(buttons) do
        control.Text = name .. " : OFF"
        control.BackgroundColor3 = Color3.fromRGB(43, 43, 56)
    end
    targetButton.Text = "TARGET: AUTO"
    speedButton.Text = "FLY SPEED: " .. settings.FlySpeed
    _G.RivalsV4Preferences = nil
    refreshControls()
    statusLabel.Text = "Configuracion inicial restaurada."
end)
button("CLOSE EVERYTHING", function() if cleanup then cleanup() end end)
statusLabel = info("Guardar conserva solo preferencias visuales al reiniciar el script en la misma sesion. No escribe archivos.", 85)
refreshControls()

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

table.insert(connections, Players.PlayerRemoving:Connect(function(p)
    local object = highlights[p]
    highlights[p] = nil
    if object then object:Destroy() end
end))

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
    if not settings.NoClip then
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
        table.clear(rage)
        if settings.Ragebot and active then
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
        if not active or not settings.Ragebot then return end
        if rage.attack or rage.pending then return end
        rage.pending = os.clock() + START_WINDOW
        rage.reason = reason
        status("inicio detectado: " .. reason)
    end

    local function tickRagebot()
        if not active or not settings.Ragebot then return end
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
                    warn("Ragebot: " .. tostring(err))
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
            warn("Ragebot: " .. tostring(err))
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
        if not active or not settings.Ragebot then return end
        local ok, err = pcall(tickRagebot)
        if not ok then
            settings.Ragebot = false
            resetRagebot()
            if buttons.Ragebot then
                buttons.Ragebot.Text = "Ragebot : OFF"
                buttons.Ragebot.BackgroundColor3 = Color3.fromRGB(43, 43, 56)
            end
            status("OFF por error; consulta consola")
            warn("Ragebot: " .. tostring(err))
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

        espTimer += dt

        if espTimer >= 0.3 then
            espTimer = 0
            updateESP()
        end

        local target = getTarget()

        -- AIMBOT / AIMBOT V2
        if (settings.Aimbot or settings["Aimbot V2"])
            and validTarget(target) then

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

    local char = me.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    local currentCamera = workspace.CurrentCamera

    if not settings.Fly or not root or not root:IsA("BasePart")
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
            direction += cf.LookVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.S) then
            direction -= cf.LookVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.A) then
            direction -= cf.RightVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.D) then
            direction += cf.RightVector
        end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then
            direction += Vector3.yAxis
        end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift)
            or UIS:IsKeyDown(Enum.KeyCode.RightShift) then
            direction -= Vector3.yAxis
        end
    end

    flyVelocity.VectorVelocity = direction.Magnitude > 0
        and direction.Unit * settings.FlySpeed or Vector3.zero
end))

-- LIMPIEZA

cleanup = function()
    if not active then return end
    active = false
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
    rageTargetRevision += 1

    -- Detener primero los eventos y el bucle principal.
    for _, conn in ipairs(connections) do
        if conn.Connected then
            conn:Disconnect()
        end
    end
    table.clear(connections)

    restoreCollisions()
    stopFly()

    for _, h in pairs(highlights) do
        h:Destroy()
    end
    table.clear(highlights)

    -- El circulo FOV y la ventana son hijos del mismo ScreenGui.
    gui:Destroy()
    if _G.RivalsV4Cleanup == cleanup then
        _G.RivalsV4Cleanup = nil
    end
end

_G.RivalsV4Cleanup = cleanup

print("PRIVATE HUB V4.2 LOADED - RAGEBOT")
