--[[
Prívate Hub Version Selector
31 versiones, ordenadas de V1 a V5.4. V5.4 aparece como LATEST.
Panel negro y rojo de hasta 220 x 260 px; botones de 24 px y lista con scroll.
Arrastra solo la cabecera con el raton o el dedo. X cierra el selector.

Cada boton descarga su URL, compila el contenido con loadstring y lo llama
sin argumentos: chunk(). Es la misma secuencia que loadstring(game:HttpGet(URL))().
Las llamadas que antes acababan en (en ) se ejecutan ahora con ().

Requiere un contexto de cliente que permita game:HttpGet y loadstring.
El selector permanece visible durante la descarga y se oculta antes de
ejecutar la version. Si se captura un error de descarga, compilacion o
ejecucion inicial, vuelve a mostrarse. Los detalles van a la consola.
Cerrar durante la descarga impide iniciar esa version cuando llegue la respuesta.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local TITLE = "Prívate Hub Version Selector"
local BASE_URL = "https://raw.githubusercontent.com/lunagarciaarrabal-lgtm/RIVALS-SCRIPT-KEYLESS/main/"
local LATEST_VERSION = "V5.4"

-- Conserva los nombres de archivo, mayusculas y extensiones originales.
local versions = {
    {"V1", "V1.txt"},
    {"V2", "V2.txt"},
    {"V3", "V3.txt"},
    {"V3.1.1", "V3.1.txt"},
    {"V3.1.2", "V3.1.lua"},
    {"V3.2", "V3.2.lua"},
    {"V3.3", "V3.3.lua"},
    {"V3.4", "V3.4.lua"},
    {"V4", "Private_Hub_V4.lua"},
    {"V4.1", "RIVALS_KEYLESS_HUB_V4.1.lua"},
    {"V4.1.2", "Private_Hub_V4.1.2.lua"},
    {"V4.2", "RIVALS_KEYLESS_HUB_V4.2.lua"},
    {"V4.3", "RIVALS_KEYLESS_HUB_V4.3_LUA.lua"},
    {"V4.4", "RIVALS_KEYLESS_HUB_V4.4_LUA.lua"},
    {"V4.5", "RIVALS_KEYLESS_HUB_V4.5_LUA.lua"},
    {"V4.6", "RIVALS_KEYLESS_HUB_V4.6.lua"},
    {"V4.7.1", "PRIVATE_HUB_V4.7.1_VISUAL.lua"},
    {"V4.7.2", "PRIVATE_HUB_V4.7.2_COMBINED_LUA.lua"},
    {"V4.8.1", "PRIVATE_HUB_V4.8.1_CLIENT.lua"},
    {"V4.9.1", "PRIVATE_HUB_V4.9.1_CLIENT.lua"},
    {"V5", "PRIVATE_HUB_V5_CLIENT.lua"},
    {"V5.1", "PRIVATE_HUB_V5.1_CLIENT.lua"},
    {"V5.2", "PRIVATE_HUB_V5.2_CLIENT.lua"},
    {"V5.3", "OMEGA_HUB_V5.3.lua"},
    {"V5.3.2", "OMEGA_HUB_V5.3.2.lua"},
    {"V5.3.3", "OMEGA_HUB_V5.3.3.lua"},
    {"V5.3.4", "OMEGA_HUB_V5.3.4.lua"},
    {"V5.3.5", "OMEGA_HUB_V5.3.5.lua"},
    {"V5.3.5 FIX", "OMEGA_HUB_V5.3.5.FIXED.lua"},
    {"V5.3.6", "OMEGA_HUB_V5.3.6.lua"},
    {"V5.4", "PRIVATE_HUB_V5.4.lua"},
}

local player = Players.LocalPlayer
assert(player, "El selector necesita ejecutarse en el cliente.")
local playerGui = player:WaitForChild("PlayerGui")

local colors = {
    black = Color3.fromRGB(0, 0, 0),
    row = Color3.fromRGB(10, 3, 3),
    hover = Color3.fromRGB(47, 5, 5),
    border = Color3.fromRGB(96, 17, 17),
    red = Color3.fromRGB(255, 40, 40),
    text = Color3.fromRGB(255, 85, 85),
    muted = Color3.fromRGB(213, 106, 106),
    error = Color3.fromRGB(255, 125, 125),
}

local function new(className, parent, properties)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function round(object, radius)
    new("UICorner", object, {CornerRadius = UDim.new(0, radius)})
end

local function stroke(object, color)
    new("UIStroke", object, {
        Color = color,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function label(parent, text, size, color, position, dimensions, bold)
    return new("TextLabel", parent, {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = text,
        TextSize = size,
        TextColor3 = color,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = position,
        Size = dimensions,
    })
end

local previous = playerGui:FindFirstChild(TITLE)
if previous then
    previous:Destroy()
end

local gui = new("ScreenGui", playerGui, {
    Name = TITLE,
    ResetOnSpawn = false,
    DisplayOrder = 100,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local bounds = new("Frame", gui, {
    Name = "DragBounds",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = false,
})

local panel = new("Frame", bounds, {
    Name = "Panel",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromScale(0.90, 0.90),
    BackgroundColor3 = colors.black,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = true,
})
new("UISizeConstraint", panel, {MaxSize = Vector2.new(220, 260)})
round(panel, 7)
stroke(panel, colors.red)

new("Frame", panel, {
    Size = UDim2.new(1, 0, 0, 2),
    BackgroundColor3 = colors.red,
    BorderSizePixel = 0,
})

-- La cabecera ocupa dos lineas para que el titulo se lea en un menu pequeno.
local dragHandle = new("TextButton", panel, {
    Name = "DragHandle",
    Position = UDim2.fromOffset(8, 5),
    Size = UDim2.new(1, -43, 0, 34),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Text = "Prívate Hub\nVersion Selector",
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = colors.red,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
    AutoButtonColor = false,
    Active = true,
    Selectable = false,
})

local close = new("TextButton", panel, {
    Name = "Close",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -7, 0, 10),
    Size = UDim2.fromOffset(22, 22),
    Text = "X",
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = colors.red,
    BackgroundColor3 = colors.row,
    BorderSizePixel = 0,
    AutoButtonColor = true,
})
round(close, 4)
stroke(close, colors.border)

new("Frame", panel, {
    Position = UDim2.fromOffset(7, 43),
    Size = UDim2.new(1, -14, 0, 1),
    BackgroundColor3 = colors.border,
    BorderSizePixel = 0,
})

local list = new("ScrollingFrame", panel, {
    Name = "Versions",
    Position = UDim2.fromOffset(7, 48),
    Size = UDim2.new(1, -14, 1, -88),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = colors.red,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    CanvasSize = UDim2.fromOffset(0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ClipsDescendants = true,
})
new("UIPadding", list, {
    PaddingTop = UDim.new(0, 2),
    PaddingBottom = UDim.new(0, 2),
    PaddingLeft = UDim.new(0, 2),
    PaddingRight = UDim.new(0, 6),
})
new("UIListLayout", list, {
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 3),
})

local status = label(panel, #versions .. " versiones | " .. LATEST_VERSION .. " LATEST",
    10, colors.muted, UDim2.new(0, 8, 1, -32), UDim2.new(1, -16, 0, 24), false)
status.TextWrapped = true
status.TextYAlignment = Enum.TextYAlignment.Center

local busy = false
local destroyed = false
local buttons = {}
local connections = {}
local dragInput = nil
local dragStart = nil
local panelStart = nil

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

local function alive()
    return not destroyed and gui.Parent ~= nil
end

local function stopDrag()
    dragInput = nil
    dragStart = nil
    panelStart = nil
end

local function cleanup()
    destroyed = true
    stopDrag()
    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end
    table.clear(connections)
end

local function destroySelector()
    cleanup()
    gui:Destroy()
end

local function setPanelTopLeft(topLeft)
    local area = bounds.AbsoluteSize
    local size = panel.AbsoluteSize
    if area.X <= 0 or area.Y <= 0 or size.X <= 0 or size.Y <= 0 then return end
    local x = math.clamp(topLeft.X, 0, math.max(0, area.X - size.X))
    local y = math.clamp(topLeft.Y, 0, math.max(0, area.Y - size.Y))
    panel.Position = UDim2.fromOffset(
        x + size.X * panel.AnchorPoint.X,
        y + size.Y * panel.AnchorPoint.Y
    )
end

-- El arrastre se inicia exclusivamente en la cabecera, no en la lista o la X.
connect(dragHandle.InputBegan, function(input)
    if not alive() or not gui.Enabled or dragInput then return end
    local kind = input.UserInputType
    if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then return end
    dragInput = input
    dragStart = Vector2.new(input.Position.X, input.Position.Y)
    panelStart = panel.AbsolutePosition - bounds.AbsolutePosition
end)

connect(UserInputService.InputChanged, function(input)
    if not dragInput or not alive() or not gui.Enabled then return end
    if input == dragInput and (
        input.UserInputState == Enum.UserInputState.End
        or input.UserInputState == Enum.UserInputState.Cancel
    ) then
        stopDrag()
        return
    end
    local mouseMove = dragInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement
    local touchMove = dragInput.UserInputType == Enum.UserInputType.Touch and input == dragInput
    if mouseMove or touchMove then
        local position = Vector2.new(input.Position.X, input.Position.Y)
        setPanelTopLeft(panelStart + position - dragStart)
    end
end)

connect(UserInputService.InputEnded, function(input)
    if not dragInput then return end
    if input == dragInput or (
        dragInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseButton1
    ) then
        stopDrag()
    end
end)
connect(UserInputService.WindowFocusReleased, stopDrag)
connect(gui:GetPropertyChangedSignal("Enabled"), function()
    if not gui.Enabled then stopDrag() end
end)

local function keepInsideScreen()
    stopDrag()
    task.defer(function()
        if alive() then
            setPanelTopLeft(panel.AbsolutePosition - bounds.AbsolutePosition)
        end
    end)
end
connect(bounds:GetPropertyChangedSignal("AbsoluteSize"), keepInsideScreen)
connect(panel:GetPropertyChangedSignal("AbsoluteSize"), keepInsideScreen)
connect(gui.Destroying, cleanup)

-- La X tambien funciona mientras se descarga una version.
close.Activated:Connect(destroySelector)

local function setBusy(value)
    busy = value
    for _, button in ipairs(buttons) do
        button.Active = not value
        button.Selectable = not value
    end
end

local function launch(version, filename)
    if busy or not alive() then return end
    setBusy(true)
    status.TextColor3 = colors.red
    status.Text = "CARGANDO | " .. version

    task.spawn(function()
        local ok, err = pcall(function()
            if not alive() then return end
            if type(loadstring) ~= "function" then
                error("Este entorno no dispone de loadstring.", 0)
            end

            local source = game:HttpGet(BASE_URL .. filename)
            if not alive() then return end
            if type(source) ~= "string" or not source:find("%S") then
                error("La descarga no contiene codigo.", 0)
            end

            local chunk, compileError = loadstring(source)
            if type(chunk) ~= "function" then
                error(compileError or "No se pudo compilar esta version.", 0)
            end
            if not alive() then return end

            -- Sin argumentos: equivale al () final de los loadstrings enviados.
            stopDrag()
            gui.Enabled = false
            chunk()
        end)

        if not alive() then return end
        if ok then
            destroySelector()
        else
            setBusy(false)
            gui.Enabled = true
            status.TextColor3 = colors.error
            status.Text = "ERROR | " .. version .. "\nConsulta la consola"
            warn(TITLE .. " [" .. version .. "]: " .. tostring(err))
        end
    end)
end

for index, entry in ipairs(versions) do
    local version = entry[1]
    local filename = entry[2]
    local latest = version == LATEST_VERSION
    local button = new("TextButton", list, {
        Name = version,
        LayoutOrder = index,
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundColor3 = colors.row,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    })
    table.insert(buttons, button)
    round(button, 4)
    stroke(button, latest and colors.red or colors.border)

    label(button, version, 12, colors.text,
        UDim2.fromOffset(8, 0), UDim2.new(1, -76, 1, 0), true)
    local action = label(button, latest and "LATEST" or ">", 9,
        latest and colors.red or colors.muted,
        UDim2.new(1, -60, 0, 0), UDim2.fromOffset(52, 24), true)
    action.TextXAlignment = Enum.TextXAlignment.Right

    button.MouseEnter:Connect(function()
        if not busy then
            TweenService:Create(button, TweenInfo.new(0.12), {BackgroundColor3 = colors.hover}):Play()
        end
    end)
    button.MouseLeave:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.12), {BackgroundColor3 = colors.row}):Play()
    end)
    button.Activated:Connect(function()
        launch(version, filename)
    end)
end
