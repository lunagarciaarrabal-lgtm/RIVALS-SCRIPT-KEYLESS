-- RIVALS KEYLESS HUB | Version Selector
-- For an environment providing game:HttpGet and loadstring.
-- Only execute remote scripts that you trust.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local base = "https://raw.githubusercontent.com/lunagarciaarrabal-lgtm/RIVALS-SCRIPT-KEYLESS/main/"
local versions = {
    {"V4",   "Private_Hub_V4.lua"},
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
}

local gui = Instance.new("ScreenGui")
gui.Name = "RivalsVersionSelector"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local candidates = {}
if type(gethui) == "function" then
    local ok, hidden = pcall(gethui)
    if ok and typeof(hidden) == "Instance" then
        table.insert(candidates, hidden)
    end
end
table.insert(candidates, CoreGui)
local player = Players.LocalPlayer
if player then
    local playerGui = player:FindFirstChildOfClass("PlayerGui")
    if playerGui then table.insert(candidates, playerGui) end
end

local mounted = false
for _, parent in ipairs(candidates) do
    local ok = pcall(function()
        local previous = parent:FindFirstChild(gui.Name)
        if previous then previous:Destroy() end
        gui.Parent = parent
    end)
    if ok and gui.Parent == parent then
        mounted = true
        break
    end
end
if not mounted then
    gui:Destroy()
    error("RIVALS: unable to create the version selector GUI")
end

local C = {
    background = Color3.fromRGB(15, 17, 26),
    panel = Color3.fromRGB(23, 27, 40),
    hover = Color3.fromRGB(41, 47, 67),
    line = Color3.fromRGB(58, 65, 87),
    accent = Color3.fromRGB(129, 113, 255),
    text = Color3.fromRGB(245, 246, 255),
    muted = Color3.fromRGB(165, 174, 197),
    error = Color3.fromRGB(255, 133, 140),
}

local function make(class, parent, props)
    local obj = Instance.new(class)
    for key, value in pairs(props or {}) do obj[key] = value end
    obj.Parent = parent
    return obj
end
local function round(obj, radius)
    make("UICorner", obj, {CornerRadius = UDim.new(0, radius)})
end
local function stroke(obj, color, transparency)
    make("UIStroke", obj, {Color = color, Thickness = 1, Transparency = transparency or 0})
end
local function label(parent, text, size, pos, dimensions, color, font)
    return make("TextLabel", parent, {
        BackgroundTransparency = 1, Text = text, TextSize = size,
        Font = font or Enum.Font.Gotham, TextColor3 = color,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = pos, Size = dimensions,
    })
end

local panel = make("Frame", gui, {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromScale(0.9, 0.9), BackgroundColor3 = C.background,
    BorderSizePixel = 0, ClipsDescendants = true,
})
make("UISizeConstraint", panel, {MaxSize = Vector2.new(350, 520)})
round(panel, 15)
stroke(panel, C.accent, 0.35)
make("Frame", panel, {Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = C.accent, BorderSizePixel = 0})

label(panel, "RIVALS  /  KEYLESS", 11, UDim2.fromOffset(17, 10), UDim2.new(1, -70, 0, 18), C.accent, Enum.Font.GothamBold)
label(panel, "Version Selector", 23, UDim2.fromOffset(17, 29), UDim2.new(1, -70, 0, 29), C.text, Enum.Font.GothamBold)
label(panel, "Select a version to launch", 12, UDim2.fromOffset(17, 58), UDim2.new(1, -34, 0, 17), C.muted)

local close = make("TextButton", panel, {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12),
    Size = UDim2.fromOffset(33, 33), BackgroundColor3 = C.panel, BorderSizePixel = 0,
    Text = "X", TextSize = 14, Font = Enum.Font.GothamBold, TextColor3 = C.muted,
})
round(close, 9)
close.Activated:Connect(function() gui:Destroy() end)

local list = make("ScrollingFrame", panel, {
    Position = UDim2.fromOffset(15, 83), Size = UDim2.new(1, -30, 1, -143),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
    ScrollBarImageColor3 = C.accent, ScrollingDirection = Enum.ScrollingDirection.Y,
    CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
})
make("UIListLayout", list, {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
make("UIPadding", list, {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), PaddingLeft = UDim.new(0, 1), PaddingRight = UDim.new(0, 7)})

local status = label(panel, "READY  |  " .. #versions .. " versions available", 11,
    UDim2.new(0, 17, 1, -51), UDim2.new(1, -34, 0, 42), C.muted)
status.TextWrapped = true
status.TextYAlignment = Enum.TextYAlignment.Center

local busy = false
local buttons = {}
local function launch(version, filename)
    if busy then return end
    busy = true
    status.Text = "LOADING  |  " .. version
    status.TextColor3 = C.accent
    for _, button in ipairs(buttons) do button.Active = false end
    close.Active = false
    task.spawn(function()
        local ok, err = pcall(function()
            if type(loadstring) ~= "function" then error("loadstring unavailable") end
            local source = game:HttpGet(base .. filename)
            if type(source) ~= "string" or #source == 0 then error("empty response") end
            local chunk, compileError = loadstring(source)
            if not chunk then error(compileError or "invalid Lua source") end
            -- Hide the selector before opening the selected script's own UI.
            gui.Enabled = false
            chunk()
        end)
        if not gui.Parent then return end
        if ok then
            gui:Destroy()
        else
            gui.Enabled = true
            busy = false
            close.Active = true
            for _, button in ipairs(buttons) do button.Active = true end
            status.Text = "FAILED  |  " .. version .. "\n" .. tostring(err):sub(1, 150)
            status.TextColor3 = C.error
            warn("RIVALS selector: " .. tostring(err))
        end
    end)
end

for i, version in ipairs(versions) do
    local name, filename = version[1], version[2]
    local latest = i == #versions
    local button = make("TextButton", list, {
        LayoutOrder = i, Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = C.panel, BorderSizePixel = 0, AutoButtonColor = false,
        Text = "", Active = true,
    })
    table.insert(buttons, button)
    round(button, 9)
    stroke(button, latest and C.accent or C.line, latest and 0.15 or 0.5)
    label(button, name, 15, UDim2.fromOffset(13, 0), UDim2.new(0.45, 0, 1, 0), C.text, Enum.Font.GothamBold)
    local action = label(button, latest and "LATEST  >" or "LAUNCH  >", 11,
        UDim2.new(0.45, 0, 0, 0), UDim2.new(0.55, -12, 1, 0), latest and C.accent or C.muted, Enum.Font.GothamBold)
    action.TextXAlignment = Enum.TextXAlignment.Right
    button.MouseEnter:Connect(function()
        if not busy then TweenService:Create(button, TweenInfo.new(0.12), {BackgroundColor3 = C.hover}):Play() end
    end)
    button.MouseLeave:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.12), {BackgroundColor3 = C.panel}):Play()
    end)
    button.Activated:Connect(function() launch(name, filename) end)
end
