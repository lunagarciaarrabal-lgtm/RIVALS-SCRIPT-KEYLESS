local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")

local me = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Evitar duplicados
if _G.RivalsV3Cleanup then
    _G.RivalsV3Cleanup()
end

local active = true
local connections = {}
local highlights = {}
local selectedTarget = nil
local flyAttachment, flyVelocity
local lastShot = 0

local settings = {
    Aimbot = false,
    ESP = false,
    SilentAim = false,
    TargetLock = false,
    Fly = false,
    AutoFire = false,
    InfiniteHealth = false,
    FlySpeed = 60,
    FOV = 130,
    Smoothness = 0.35
}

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

-- SILENT AIM
-- Integrar esta función con tu sistema de armas.

local function getShotDirection(origin, originalDirection)
    if not settings.SilentAim then
        return originalDirection
    end

    local target = getTarget()
    if not validTarget(target) then
        return originalDirection
    end

    local delta = target.Character.Head.Position - origin

    if delta.Magnitude < 0.001 then
        return originalDirection
    end

    return delta.Unit * originalDirection.Magnitude
end

_G.RivalsV3ShotDirection = getShotDirection

-- GUI

local gui = Instance.new("ScreenGui")
gui.Name = "RivalsHacksV3"
gui.ResetOnSpawn = false
gui.Parent = me:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(270, 475)
frame.Position = UDim2.new(0.05, 0, 0.15, 0)
frame.BackgroundColor3 = Color3.fromRGB(18, 18, 27)
frame.Active = true
frame.Parent = gui

Instance.new("UICorner", frame).CornerRadius =
    UDim.new(0, 12)

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 45, 75)
stroke.Thickness = 2
stroke.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -12, 0, 45)
title.Position = UDim2.fromOffset(6, 0)
title.BackgroundTransparency = 1
title.Text = "RIVALS | PRIVATE HACKS V3.1.2"
title.TextColor3 = Color3.fromRGB(255, 65, 95)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Active = true
title.Parent = frame

local container = Instance.new("Frame")
container.Size = UDim2.new(1, -20, 1, -58)
container.Position = UDim2.fromOffset(10, 49)
container.BackgroundTransparency = 1
container.Parent = frame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.Parent = container

local buttons = {}

local function button(text, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 34)
    b.BackgroundColor3 = Color3.fromRGB(43, 43, 56)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.Text = text
    b.Parent = container

    Instance.new("UICorner", b).CornerRadius =
        UDim.new(0, 7)

    table.insert(connections,
        b.MouseButton1Click:Connect(function()
            callback(b)
        end)
    )

    return b
end

local function toggle(name)
    buttons[name] = button(name .. " : OFF", function(b)
        settings[name] = not settings[name]

        b.Text = name .. (
            settings[name] and " : ON" or " : OFF"
        )

        b.BackgroundColor3 = settings[name]
            and Color3.fromRGB(165, 35, 65)
            or Color3.fromRGB(43, 43, 56)
    end)
end

toggle("Aimbot")
toggle("ESP")
toggle("SilentAim")
toggle("TargetLock")
toggle("Fly")
toggle("AutoFire")

-- Infinite Health usa un RemoteEvent validado por el servidor.
-- El servidor controla la vida, nunca el cliente.
local godRemote = RS:FindFirstChild("RP_GodMode")
buttons.InfiniteHealth = button("InfiniteHealth : OFF", function(b)
    godRemote = RS:FindFirstChild("RP_GodMode")
    if not godRemote or not godRemote:IsA("RemoteEvent") then
        b.Text = "InfiniteHealth : SERVER MISSING"
        warn("Instala Rivals_InfiniteHealth_Server.lua en ServerScriptService")
        return
    end
    settings.InfiniteHealth = not settings.InfiniteHealth
    godRemote:FireServer(settings.InfiniteHealth)
    b.Text = "InfiniteHealth : " .. (settings.InfiniteHealth and "ON" or "OFF")
    b.BackgroundColor3 = settings.InfiniteHealth
        and Color3.fromRGB(165, 35, 65)
        or Color3.fromRGB(43, 43, 56)
end)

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

local speedButton

speedButton = button("FLY SPEED: 60", function()
    settings.FlySpeed += 20

    if settings.FlySpeed > 200 then
        settings.FlySpeed = 20
    end

    speedButton.Text =
        "FLY SPEED: " .. settings.FlySpeed
end)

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
                        Color3.fromRGB(255, 40, 65)
                    esp.OutlineColor =
                        Color3.new(1, 1, 1)
                    esp.FillTransparency = 0.55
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

local function stopFly()
    if flyVelocity then
        flyVelocity:Destroy()
        flyVelocity = nil
    end

    if flyAttachment then
        flyAttachment:Destroy()
        flyAttachment = nil
    end
end

-- DISPARO AUTOMATICO
-- Requiere RP_Remotes/Shoot en tu propio juego.
-- El servidor debe validar los disparos.

local cooldowns = {
    Pistol = 0.25,
    AK47 = 0.10,
    Sniper = 1.2
}

local function autoShoot(target)
    if not validTarget(target) then return end

    local char = me.Character
    local tool = char and char:FindFirstChildOfClass("Tool")
    if not tool then return end

    local cooldown = cooldowns[tool.Name]
    if not cooldown then return end

    if os.clock() - lastShot < cooldown then
        return
    end

    local folder = RS:FindFirstChild("RP_Remotes")
    local remote = folder and folder:FindFirstChild("Shoot")
    if not remote or not remote:IsA("RemoteEvent") then
        return
    end

    lastShot = os.clock()

    local origin = camera.CFrame.Position
    local direction = camera.CFrame.LookVector * 1000

    if settings.SilentAim then
        direction = getShotDirection(origin, direction)
    end

    remote:FireServer(
        tool.Name,
        origin,
        direction
    )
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

        -- AIMBOT + AUTO AIM
        if (settings.Aimbot or settings.AutoFire)
            and validTarget(target) then

            local head = target.Character.Head

            camera.CFrame = camera.CFrame:Lerp(
                CFrame.lookAt(
                    camera.CFrame.Position,
                    head.Position
                ),
                settings.AutoFire
                    and 0.65
                    or settings.Smoothness
            )
        end

        -- AUTO FIRE
        if settings.AutoFire and validTarget(target) then
            autoShoot(target)
        end

        -- FLY
        local char = me.Character
        local root = char and
            char:FindFirstChild("HumanoidRootPart")

        if settings.Fly and root then
            if not flyAttachment
                or flyAttachment.Parent ~= root then

                stopFly()

                flyAttachment =
                    Instance.new("Attachment")
                flyAttachment.Parent = root

                flyVelocity =
                    Instance.new("LinearVelocity")
                flyVelocity.Attachment0 = flyAttachment
                flyVelocity.MaxForce = math.huge
                flyVelocity.VectorVelocity = Vector3.zero
                flyVelocity.Parent = root
            end

            local direction = Vector3.zero
            local cf = camera.CFrame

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
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
                direction -= Vector3.yAxis
            end

            flyVelocity.VectorVelocity =
                direction.Magnitude > 0
                and direction.Unit * settings.FlySpeed
                or Vector3.zero
        else
            stopFly()
        end
    end)
)

-- LIMPIEZA

_G.RivalsV3Cleanup = function()
    active = false
    if settings.InfiniteHealth and godRemote and godRemote.Parent then
        godRemote:FireServer(false)
    end
    stopFly()

    for _, conn in ipairs(connections) do
        conn:Disconnect()
    end

    for _, h in pairs(highlights) do
        h:Destroy()
    end

    gui:Destroy()
    _G.RivalsV3ShotDirection = nil
    _G.RivalsV3Cleanup = nil
end

print("RIVALS PRIVATE HACKS V4 LOADED!")
