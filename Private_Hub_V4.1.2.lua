-- PRIVATE HUB V5.0 | Private / authorized training edition
-- Single-file Luau. No HTTP, loadstring, filesystem, or executor-specific APIs.
-- Only use in experiences where you have permission to modify/test the client.

-- ====================================================================
-- 01. Services and session lifecycle
-- Resolve Roblox services and stop any previous Hub instance.
-- ====================================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Stats = game:GetService("Stats")
local TweenService = game:GetService("TweenService")
local me = Players.LocalPlayer
if not me then
    error("Private Hub requires a local player")
end
for _, key in ipairs({"PrivateHubV5Cleanup", "RivalsV4Cleanup", "RivalsV3Cleanup"}) do
    if type(_G[key]) == "function" then
        pcall(_G[key])
    end
end
local active, cleanup = true, nil
local connections, errors, lastError = {}, {}, {}
local function recordError(name, err)
    local msg = name .. ": " .. tostring(err)
    if os.clock() - (lastError[msg] or -100) < 3 then
        return
    end
    lastError[msg] = os.clock()
    table.insert(errors, msg)
    if #errors > 20 then
        table.remove(errors, 1)
    end
    warn("[PrivateHubV5] " .. msg)
end
local function guarded(name, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        recordError(name, err)
    end
    return ok
end
local function connect(signal, name, fn)
    local c = signal:Connect(function(...)
        if active then
            guarded(name, fn, ...)
        end
    end)
    table.insert(connections, c)
    return c
end

-- ====================================================================
-- 02. Default settings and presets
-- Validate saved visual preferences and keep restricted features off at startup.
-- ====================================================================
local defaults = {
    Aimbot = false,
    ["Aimbot V2"] = false,
    ESP = false,
    TargetLock = false,
    Fly = false,
    NoClip = false,
    FlySpeed = 80,
    FOV = 500,
    Smoothness = 0.45,
    ShowFOV = true,
    FOVColor = 1,
    Crosshair = false,
    CrosshairSize = 10,
    CrosshairColor = 1,
    CrosshairStyle = 1,
    RGBCrosshair = false,
    RGBMenu = false,
    MenuOpacity = 100,
    Theme = 1,
    HUD = false,
    Notifications = true,
    Freecam = false,
    Spectator = false,
    CameraSpeed = 35,
    TargetSize = 60,
    ChallengeSeconds = 30,
    MenuKey = "K",
    CloseKey = "End",
    TrainerKey = "F6"
}
local s = table.clone(defaults)
local prefsKeys = {
    "FOV",
    "ShowFOV",
    "FOVColor",
    "Crosshair",
    "CrosshairSize",
    "CrosshairColor",
    "CrosshairStyle",
    "RGBCrosshair",
    "RGBMenu",
    "MenuOpacity",
    "Theme",
    "HUD",
    "Notifications",
    "MenuKey",
    "CloseKey",
    "TrainerKey",
    "TargetSize",
    "ChallengeSeconds"
}
local function copyPrefs()
    local t = {};
    for _, k in ipairs(prefsKeys) do
        t[k] = s[k]
    end;
    return t
end
local function readPrefs(t)
    if type(t) ~= "table" then
        return
    end
    for _, k in ipairs(prefsKeys) do
        if type(t[k]) == type(defaults[k]) then
            s[k] = t[k]
        end
    end
    local bounds = {
        FOV = {50, 700},
        FOVColor = {1, 6},
        CrosshairSize = {4, 30},
        CrosshairColor = {1, 6},
        CrosshairStyle = {1, 4},
        MenuOpacity = {40, 100},
        Theme = {1, 6},
        TargetSize = {30, 100},
        ChallengeSeconds = {15, 60}
    }
    for k, b in pairs(bounds) do
        if s[k] ~= s[k] then
            s[k] = defaults[k]
        end
        s[k] = math.floor(math.clamp(s[k], b[1], b[2]))
    end
    for _, k in ipairs({"MenuKey", "CloseKey", "TrainerKey"}) do
        local ok, val = pcall(function()
            return Enum.KeyCode[s[k]]
        end)
        if not ok or not val or val == Enum.KeyCode.Unknown then
            s[k] = defaults[k]
        end
    end
    if s.MenuKey == s.CloseKey or s.MenuKey == s.TrainerKey or s.CloseKey == s.TrainerKey then
        s.MenuKey, s.CloseKey, s.TrainerKey = defaults.MenuKey, defaults.CloseKey, defaults.TrainerKey
    end
end
readPrefs(_G.PrivateHubV5Preferences or _G.RivalsV4Preferences)
local presets = type(_G.PrivateHubV5Presets) == "table" and _G.PrivateHubV5Presets or {}

-- ====================================================================
-- 03. Theme palette and GUI helpers
-- Centralize colors, reusable constructors and control styling.
-- ====================================================================
local themes = {
    {"Crimson", Color3.fromRGB(244, 63, 94), Color3.fromRGB(22, 18, 26)},
    {"Cyberpunk", Color3.fromRGB(168, 85, 247), Color3.fromRGB(23, 17, 37)},
    {"Ice Blue", Color3.fromRGB(56, 189, 248), Color3.fromRGB(15, 26, 38)},
    {"Emerald", Color3.fromRGB(52, 211, 153), Color3.fromRGB(15, 32, 28)},
    {"Gold Edition", Color3.fromRGB(212, 175, 55), Color3.fromRGB(33, 28, 18)},
    {"White Minimal", Color3.fromRGB(225, 225, 230), Color3.fromRGB(29, 29, 33)}
}
local palette = {
    {"White", Color3.fromRGB(255, 255, 255)},
    {"Red", Color3.fromRGB(255, 65, 95)},
    {"Green", Color3.fromRGB(85, 235, 135)},
    {"Blue", Color3.fromRGB(85, 165, 255)},
    {"Purple", Color3.fromRGB(185, 110, 255)},
    {"Yellow", Color3.fromRGB(255, 220, 90)}
}
local styles = {"Cross", "Dot", "Circle", "Cross + dot"}
local WHITE, MUTED, PANEL, BTN = Color3.fromRGB(245, 245, 249), Color3.fromRGB(179, 183, 199), Color3.fromRGB(35, 37, 48), Color3.fromRGB(45, 47, 60)
local function accent()
    return themes[s.Theme][2]
end
local function new(class, parent, props)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do
        o[k] = v
    end
    o.Parent = parent;
    return o
end
local function round(o, n)
    new("UICorner", o, {CornerRadius = UDim.new(0, n or 8)})
end
local function label(parent, text, pos, size, opts)
    local p = {
        BackgroundTransparency = 1,
        Text = text,
        Position = pos,
        Size = size,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextColor3 = WHITE,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd
    }
    for k, v in pairs(opts or {}) do
        p[k] = v
    end
    return new("TextLabel", parent, p)
end
local function rawButton(parent, text, pos, size, fn)
    local b = new("TextButton", parent, {
        Text = text,
        Position = pos,
        Size = size,
        BackgroundColor3 = BTN,
        TextColor3 = WHITE,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    round(b, 7)
    if fn then
        connect(b.Activated, "button: "..text, fn)
    end
    return b
end

-- ====================================================================
-- 04. Main window and navigation
-- Build a native ScreenGui, responsive window, sidebar and searchable pages.
-- ====================================================================
local playerGui = me:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("Private Hub V5")
if oldGui then
    oldGui:Destroy()
end
local gui = new("ScreenGui", playerGui, {
    Name = "Private Hub V5",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 40,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
})
local frame = new("Frame", gui, {
    Name = "Window",
    Position = UDim2.fromOffset(35, 65),
    Size = UDim2.fromOffset(590, 490),
    BackgroundColor3 = themes[s.Theme][3],
    BorderSizePixel = 0,
    Active = true,
    ZIndex = 5,
    ClipsDescendants = true
})
round(frame, 12)
local stroke = new("UIStroke", frame, {Color = accent(), Thickness = 1.6})
local header = new("Frame", frame, {Size = UDim2.new(1, 0, 0, 55), BackgroundTransparency = 1, Active = true})
local title = label(header, "PRIVATE HUB V4.1.2", UDim2.fromOffset(14, 6), UDim2.new(1, -115, 0, 25), {Font = Enum.Font.GothamBold, TextSize = 19, TextColor3 = accent(), Active = true})
local subtitle = label(header, "PRIVATE EDITION  /  TRAINING", UDim2.fromOffset(15, 31), UDim2.new(1, -100, 0, 15), {TextSize = 10, TextColor3 = MUTED})
local openButton = rawButton(gui, "V5", UDim2.fromOffset(10, 110), UDim2.fromOffset(46, 34))
openButton.Visible = false;
openButton.ZIndex = 10
local function showMenu(v)
    frame.Visible = v;
    openButton.Visible = not v
    if v then
        frame.BackgroundTransparency = math.min(0.9, 1-s.MenuOpacity/100+0.15)
        TweenService:Create(frame, TweenInfo.new(0.18), {BackgroundTransparency = 1-s.MenuOpacity/100}):Play()
    end
end
connect(openButton.Activated, "open", function()
    showMenu(true)
end)
local minBtn = rawButton(header, "-", UDim2.new(1, -78, 0, 10), UDim2.fromOffset(30, 28), function()
    showMenu(false)
end)
local closeBtn = rawButton(header, "X", UDim2.new(1, -40, 0, 10), UDim2.fromOffset(30, 28), function()
    if cleanup then
        cleanup()
    end
end)
closeBtn.BackgroundColor3 = Color3.fromRGB(146, 41, 57)
local search = new("TextBox", frame, {
    Position = UDim2.fromOffset(12, 56),
    Size = UDim2.new(1, -24, 0, 30),
    BackgroundColor3 = PANEL,
    TextColor3 = WHITE,
    PlaceholderText = "Search all functions...",
    PlaceholderColor3 = MUTED,
    Text = "",
    ClearTextOnFocus = false,
    Font = Enum.Font.Gotham,
    TextSize = 13,
    BorderSizePixel = 0
})
round(search, 7)
local tabs = {
    "Dashboard",
    "Training",
    "Visuals",
    "Movement",
    "Players",
    "Stats",
    "Settings"
}
local pages, tabButtons, rows, refreshers = {}, {}, {}, {}
local sidebar = new("ScrollingFrame", frame, {
    Position = UDim2.fromOffset(10, 94),
    Size = UDim2.new(0, 104, 1, -120),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    CanvasSize = UDim2.fromOffset(0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollBarThickness = 2,
    ScrollingDirection = Enum.ScrollingDirection.Y
})
local function layout(parent, gap)
    return new("UIListLayout", parent, {Padding = UDim.new(0, gap or 5), SortOrder = Enum.SortOrder.LayoutOrder})
end
layout(sidebar, 5)
local currentTab = "Dashboard"
local function createPage(name)
    local p = new("ScrollingFrame", frame, {
        Name = name,
        Position = UDim2.fromOffset(122, 94),
        Size = UDim2.new(1, -134, 1, -120),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = accent(),
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = false
    })
    layout(p, 6);
    pages[name] = p;
    rows[name] = {};
    return p
end
local function selectTab(name)
    currentTab = name
    for k, p in pairs(pages) do
        p.Visible = k == name
    end
    for k, b in pairs(tabButtons) do
        b.BackgroundColor3 = k == name and accent():Lerp(BTN, 0.35) or BTN
    end
end
for i, name in ipairs(tabs) do
    createPage(name)
    local b = rawButton(sidebar, name, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 33), function()
        search.Text = "";
        selectTab(name)
    end)
    b.LayoutOrder = i;
    tabButtons[name] = b
end
local searchPage = createPage("Search")
local searchHint = label(searchPage, "Type to search across all tabs.", UDim2.fromOffset(0, 0), UDim2.new(1, -6, 0, 36), {TextColor3 = MUTED})
local searchButtons = {}
local function refreshSearch()
    for _, b in ipairs(searchButtons) do
        b:Destroy()
    end;
    table.clear(searchButtons)
    local q = string.lower(search.Text)
    if q == "" then
        if currentTab == "Search" then
            selectTab("Dashboard")
        end;
        return
    end
    selectTab("Search")
    local count = 0
    for _, name in ipairs(tabs) do
        for _, entry in ipairs(rows[name]) do
            if string.find(string.lower(entry.name.." "..name), q, 1, true) then
                count = count + 1
                local b = rawButton(searchPage, name.."  /  "..entry.name, UDim2.fromOffset(0, 0), UDim2.new(1, -6, 0, 33))
                b.LayoutOrder = count+1
                -- This connection belongs to the button; Destroy disconnects it automatically.
                b.Activated:Connect(function()
                    guarded("search result", function()
                        search.Text = "";
                        selectTab(name)
                        task.defer(function()
                            if active and entry.obj.Parent then
                                pages[name].CanvasPosition = Vector2.new(0, math.max(0, entry.obj.AbsolutePosition.Y-pages[name].AbsolutePosition.Y+pages[name].CanvasPosition.Y))
                            end
                        end)
                    end)
                end)
                table.insert(searchButtons, b)
            end
        end
    end
    searchHint.Text = count == 0 and "No results" or tostring(count).." result(s) — tap to open"
end
connect(search:GetPropertyChangedSignal("Text"), "search", refreshSearch)

-- ====================================================================
-- 05. Reusable controls and notifications
-- Register rows, update widgets and handle slider input.
-- ====================================================================
local function register(tab, name, obj)
    local list = rows[tab];
    obj.LayoutOrder = #list+1;
    table.insert(list, {name = name, obj = obj});
    return obj
end
local function info(tab, text, height)
    local l = label(pages[tab], text, UDim2.fromOffset(0, 0), UDim2.new(1, -7, 0, height or 30), {
        TextColor3 = MUTED,
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
        TextYAlignment = Enum.TextYAlignment.Center
    })
    return register(tab, text, l)
end
local function action(tab, name, fn)
    return register(tab, name, rawButton(pages[tab], name, UDim2.fromOffset(0, 0), UDim2.new(1, -7, 0, 35), fn))
end
local notifyBox = label(gui, "", UDim2.new(1, -280, 0, 12), UDim2.fromOffset(265, 45), {
    BackgroundTransparency = 0.12,
    BackgroundColor3 = PANEL,
    TextWrapped = true,
    TextTruncate = Enum.TextTruncate.None,
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 30,
    Visible = false
})
round(notifyBox, 9)
local notifyId = 0
local function notify(msg)
    if not s.Notifications or not active then
        return
    end
    notifyId = notifyId + 1;
    local id = notifyId
    notifyBox.Text = msg;
    notifyBox.Visible = true;
    notifyBox.TextTransparency = 1
    TweenService:Create(notifyBox, TweenInfo.new(0.18), {TextTransparency = 0}):Play()
    task.delay(2.5, function()
        if active and id == notifyId then
            TweenService:Create(notifyBox, TweenInfo.new(0.18), {TextTransparency = 1}):Play()
            task.delay(0.2, function()
                if active and id == notifyId then
                    notifyBox.Visible = false
                end
            end)
        end
    end)
end
local refresh, onChange, stopFly, restoreCollisions, stopCamera, clearESP, stopTraining
local function change(key, value, quiet)
    s[key] = value
    if onChange then
        onChange(key, value)
    end
    if refresh then
        refresh()
    end
    if not quiet and s[key] == value then
        notify(key..": "..(type(value) == "boolean" and (value and "ON" or "OFF") or tostring(value)))
    end
end
local function toggle(tab, key, name)
    local b = action(tab, name or key, function()
        change(key, not s[key])
    end)
    table.insert(refreshers, function()
        b.Text = (name or key).."  :  "..(s[key] and "ON" or "OFF")
        b.BackgroundColor3 = s[key] and accent():Lerp(BTN, 0.35) or BTN
    end)
    return b
end
local function cycle(tab, key, name, values)
    local b = action(tab, name, function()
        change(key, s[key]%#values+1)
    end)
    table.insert(refreshers, function()
        b.Text = name..": "..values[s[key]]
    end)
    return b
end
local pointer = nil
local function slider(tab, key, name, lo, hi, step, suffix)
    local holder = register(tab, name, new("Frame", pages[tab], {Size = UDim2.new(1, -7, 0, 60), BackgroundColor3 = PANEL, BorderSizePixel = 0}))
    round(holder, 7)
    local text = label(holder, "", UDim2.fromOffset(10, 3), UDim2.new(1, -20, 0, 23))
    local hit = new("TextButton", holder, {
        Size = UDim2.new(1, -24, 0, 28),
        Position = UDim2.fromOffset(12, 27),
        Text = "",
        BackgroundTransparency = 1,
        AutoButtonColor = false
    })
    local track = new("Frame", hit, {Position = UDim2.new(0, 0, 0.5, -3), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = BTN, BorderSizePixel = 0});
    round(track, 6)
    local fill = new("Frame", track, {Size = UDim2.fromScale(0, 1), BackgroundColor3 = accent(), BorderSizePixel = 0});
    round(fill, 6)
    local knob = new("Frame", track, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(13, 13),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0
    });
    round(knob, 8)
    local function draw()
        local a = math.clamp((s[key]-lo)/(hi-lo), 0, 1)
        fill.Size = UDim2.fromScale(a, 1);
        fill.BackgroundColor3 = accent();
        knob.Position = UDim2.fromScale(a, 0.5)
        text.Text = name..": "..string.format(step<1 and "%.2f" or "%.0f", s[key])..(suffix or "")
    end
    table.insert(refreshers, draw)
    local function set(x)
        if track.AbsoluteSize.X <= 0 then
            return
        end
        local a = math.clamp((x-track.AbsolutePosition.X)/track.AbsoluteSize.X, 0, 1)
        s[key] = math.clamp(lo+math.floor(a*(hi-lo)/step+0.5)*step, lo, hi)
        if refresh then
            refresh()
        else
            draw()
        end
    end
    connect(hit.InputBegan, "slider", function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            pointer = {kind = "slider", touch = input.UserInputType == Enum.UserInputType.Touch and input or nil, set = set};
            set(input.Position.X)
        end
    end)
end

-- ====================================================================
-- 06. Visual overlays
-- Draw the FOV indicator, crosshair and performance HUD with native GUI objects.
-- ====================================================================
-- Visual overlays: native GUI instances, no Drawing dependency.
local fov = new("Frame", gui, {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 1
});
new("UICorner", fov, {CornerRadius = UDim.new(1, 0)})
local fs = new("UIStroke", fov, {Thickness = 1.5, Transparency = 0.25, Color = WHITE})
local cross = new("Frame", gui, {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(0, 0),
    BackgroundTransparency = 1,
    ZIndex = 2
})
local lines = {}
for i = 1, 4 do
    lines[i] = new("Frame", cross, {AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = WHITE})
end
local dot = new("Frame", cross, {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BorderSizePixel = 0});
round(dot, 4)
local ring = new("Frame", cross, {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1});
new("UICorner", ring, {CornerRadius = UDim.new(1, 0)})
local rs = new("UIStroke", ring, {Thickness = 1.5, Color = WHITE})
local hud = label(gui, "FPS -- | PING --", UDim2.new(1, -235, 1, -39), UDim2.fromOffset(225, 28), {
    BackgroundTransparency = 0.2,
    BackgroundColor3 = PANEL,
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 3,
    TextSize = 12
});
round(hud, 7)
local function paintCross(c)
    for _, l in ipairs(lines) do
        l.BackgroundColor3 = c
    end;
    dot.BackgroundColor3 = c;
    rs.Color = c
end
local function applyVisuals()
    frame.BackgroundColor3 = themes[s.Theme][3];
    frame.BackgroundTransparency = 1-s.MenuOpacity/100
    title.TextColor3 = accent();
    if not s.RGBMenu then
        stroke.Color = accent()
    end
    for _, p in pairs(pages) do
        p.ScrollBarImageColor3 = accent()
    end
    fov.Visible = s.ShowFOV;
    fov.Size = UDim2.fromOffset(s.FOV*2, s.FOV*2);
    fs.Color = palette[s.FOVColor][2]
    cross.Visible = s.Crosshair;
    hud.Visible = s.HUD
    local n = s.CrosshairSize;
    local offset = n/2+3
    for i, l in ipairs(lines) do
        l.Visible = s.CrosshairStyle == 1 or s.CrosshairStyle == 4
        l.Size = i <= 2 and UDim2.fromOffset(n, 2) or UDim2.fromOffset(2, n)
        l.Position = i <= 2 and UDim2.fromOffset(i == 1 and -offset or offset, 0) or UDim2.fromOffset(0, i == 3 and -offset or offset)
    end
    dot.Visible = s.CrosshairStyle == 2 or s.CrosshairStyle == 4;
    ring.Visible = s.CrosshairStyle == 3;
    ring.Size = UDim2.fromOffset(n*2, n*2)
    if not s.RGBCrosshair then
        paintCross(palette[s.CrosshairColor][2])
    end
    selectTab(currentTab)
end
refresh = function()
    applyVisuals();
    for _, fn in ipairs(refreshers) do
        fn()
    end
end

-- ====================================================================
-- 07. Authorized test state and camera / movement helpers
-- The acknowledgement is local only; it does not verify server permissions.
-- ====================================================================
local authorized = false -- Explicit local acknowledgement; cannot verify server permission from client.
local selectedTarget, highlights, savedCollisions = nil, {}, {}
local flyAttachment, flyVelocity, physicalChar = nil, nil, nil
local savedCamera, freeCF = nil, nil
local touchMove = {}
local function validTarget(p)
    if not p or p == me or p.Parent ~= Players then
        return false
    end
    local c = p.Character;
    local h = c and c:FindFirstChildOfClass("Humanoid")
    return h ~= nil and h.Health>0 and c:FindFirstChild("Head") ~= nil
end
local function target()
    if s.TargetLock then
        return validTarget(selectedTarget) and selectedTarget or nil
    end
    local cam = workspace.CurrentCamera;
    if not cam then
        return nil
    end
    local best, dist = nil, s.FOV
    for _, p in ipairs(Players:GetPlayers()) do
        if validTarget(p) then
            local v, visible = cam:WorldToViewportPoint(p.Character.Head.Position)
            if visible then
                local d = (Vector2.new(v.X, v.Y)-cam.ViewportSize/2).Magnitude
                if d<dist then
                    best, dist = p, d
                end
            end
        end
    end
    return best
end
clearESP = function()
    for p, h in pairs(highlights) do
        h:Destroy();
        highlights[p] = nil
    end
end
local function updateESP()
    if not authorized or not s.ESP then
        if next(highlights) then
            clearESP()
        end;
        return
    end
    for p, h in pairs(highlights) do
        if p.Parent ~= Players or h.Parent ~= p.Character then
            h:Destroy();
            highlights[p] = nil
        end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= me and p.Character and not highlights[p] then
            highlights[p] = new("Highlight", p.Character, {
                Name = "PrivateHubV5Highlight",
                FillColor = WHITE,
                OutlineColor = WHITE,
                FillTransparency = 0.7,
                DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            })
        end
    end
end
restoreCollisions = function()
    for part, old in pairs(savedCollisions) do
        if part.Parent then
            pcall(function()
                part.CanCollide = old
            end)
        end;
        savedCollisions[part] = nil
    end
    physicalChar = nil
end
stopFly = function()
    if flyVelocity then
        flyVelocity:Destroy();
        flyVelocity = nil
    end
    if flyAttachment then
        flyAttachment:Destroy();
        flyAttachment = nil
    end
end
stopCamera = function()
    local old = savedCamera;
    savedCamera = nil;
    freeCF = nil
    if old and old.camera == workspace.CurrentCamera then
        pcall(function()
            local cam = old.camera
            cam.CameraType = old.kind
            local h = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
            cam.CameraSubject = old.subject and old.subject.Parent and old.subject or h
            if old.kind == Enum.CameraType.Scriptable then
                cam.CFrame = old.cf
            end
        end)
    end
end
local function saveCamera()
    local cam = workspace.CurrentCamera;
    if not cam then
        return nil
    end
    if not savedCamera then
        savedCamera = {camera = cam, kind = cam.CameraType, subject = cam.CameraSubject, cf = cam.CFrame}
    end
    return cam
end
local function beginFreecam()
    stopCamera();
    local cam = saveCamera();
    if not cam then
        s.Freecam = false;
        return
    end
    freeCF = cam.CFrame;
    cam.CameraType = Enum.CameraType.Scriptable
end
local function beginSpectator()
    stopCamera();
    local cam = saveCamera()
    if not cam or not validTarget(selectedTarget) then
        s.Spectator = false;
        stopCamera();
        notify("Choose a living player first");
        return
    end
    cam.CameraType = Enum.CameraType.Custom;
    cam.CameraSubject = selectedTarget.Character:FindFirstChildOfClass("Humanoid")
end
local function movement(cf)
    local d = Vector3.zero
    local function down(k)
        return touchMove[k] or (not UIS:GetFocusedTextBox() and UIS:IsKeyDown(Enum.KeyCode[k]))
    end
    if down("W") then
        d = d + cf.LookVector
    end;
    if down("S") then
        d = d - cf.LookVector
    end
    if down("A") then
        d = d - cf.RightVector
    end;
    if down("D") then
        d = d + cf.RightVector
    end
    if down("Space") then
        d = d + Vector3.yAxis
    end;
    if down("LeftShift") then
        d = d - Vector3.yAxis
    end
    return d.Magnitude>0 and d.Unit or Vector3.zero
end
local pad = new("Frame", gui, {
    Position = UDim2.new(0, 10, 1, -151),
    Size = UDim2.fromOffset(150, 144),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 10
})
for _, v in ipairs({
    {"W", "↑", 1, 0},
    {"A", "←", 0, 1},
    {"S", "↓", 1, 1},
    {"D", "→", 2, 1},
    {"Space", "UP", 0, 2},
    {"LeftShift", "DN", 2, 2}
}) do
    local b = rawButton(pad, v[2], UDim2.fromOffset(v[3]*47, v[4]*45), UDim2.fromOffset(44, 42))
    connect(b.InputBegan, "movement touch", function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
            touchMove[v[1]] = true
        end
    end)
    connect(b.InputEnded, "movement release", function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
            touchMove[v[1]] = nil
        end
    end)
end

-- ====================================================================
-- 08. Local training drills
-- Track target clicks, reaction time and timed practice without weapon events.
-- ====================================================================
-- Training is a local GUI practice drill; it does not read or alter weapon events.
local training = new("Frame", gui, {
    Position = UDim2.fromScale(0.04, 0.08),
    Size = UDim2.fromScale(0.92, 0.84),
    BackgroundColor3 = Color3.fromRGB(17, 20, 29),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 20,
    Active = true
});
round(training, 12)
local trainerTitle = label(training, "AIM TRAINER", UDim2.fromOffset(14, 8), UDim2.new(1, -100, 0, 28), {Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = WHITE})
local trainerStatus = label(training, "", UDim2.fromOffset(14, 38), UDim2.new(1, -28, 0, 35), {TextColor3 = MUTED, TextWrapped = true, TextTruncate = Enum.TextTruncate.None})
local arena = new("TextButton", training, {
    Position = UDim2.fromOffset(12, 78),
    Size = UDim2.new(1, -24, 1, -90),
    BackgroundColor3 = PANEL,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    ClipsDescendants = true
});
round(arena, 8)
local targetDot = rawButton(arena, "", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(60, 60));
targetDot.AnchorPoint = Vector2.new(0.5, 0.5);
targetDot.BackgroundColor3 = accent();
targetDot:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
local drill = {
    mode = nil,
    hits = 0,
    shots = 0,
    start = 0,
    finish = 0,
    ready = 0,
    go = false,
    best = 0,
    reaction = nil,
    last = nil,
    results = {}
}
local rng = Random.new()
local function accuracy()
    return drill.shots>0 and drill.hits/drill.shots*100 or 0
end
local function positionTarget()
    local n = s.TargetSize;
    targetDot.Size = UDim2.fromOffset(n, n)
    local w, h = arena.AbsoluteSize.X, arena.AbsoluteSize.Y
    if w>n and h>n then
        targetDot.Position = UDim2.fromOffset(rng:NextNumber(n/2, w-n/2), rng:NextNumber(n/2, h-n/2))
    else
        targetDot.Position = UDim2.fromScale(0.5, 0.5)
    end
end
local function finishDrill(reason)
    if not drill.mode then
        return
    end
    if drill.mode == "reaction" then
        drill.last = reason or "Reaction test closed"
    else
        local score = drill.hits;
        if drill.mode == "challenge" then
            drill.best = math.max(drill.best, score)
        end
        drill.last = string.format("%s | %d/%d hits | %.1f%% accuracy", drill.mode, drill.hits, drill.shots, accuracy())
    end
    table.insert(drill.results, 1, drill.last);
    if #drill.results>10 then
        table.remove(drill.results)
    end
    drill.mode = nil;
    training.Visible = false;
    targetDot.Visible = false;
    showMenu(true);
    notify(drill.last)
end
stopTraining = function()
    finishDrill("Stopped")
end
rawButton(training, "STOP", UDim2.new(1, -80, 0, 9), UDim2.fromOffset(66, 28), stopTraining)
local function startDrill(mode)
    if drill.mode then
        finishDrill("Restarted")
    end
    if s.Freecam then
        change("Freecam", false, true)
    end
    if s.Spectator then
        change("Spectator", false, true)
    end
    for _, k in ipairs({"Aimbot", "Aimbot V2", "Fly", "NoClip"}) do
        if s[k] then
            change(k, false, true)
        end
    end
    drill.mode = mode;
    drill.hits = 0;
    drill.shots = 0;
    drill.start = os.clock();
    drill.finish = drill.start+s.ChallengeSeconds;
    drill.go = false
    trainerTitle.Text = mode == "reaction" and "REACTION TEST" or mode == "challenge" and "PRIVATE CHALLENGE" or "AIM TRAINER"
    training.Visible = true;
    frame.Visible = false;
    openButton.Visible = false
    arena.BackgroundColor3 = mode == "reaction" and Color3.fromRGB(126, 35, 48) or PANEL
    targetDot.Visible = mode ~= "reaction";
    targetDot.BackgroundColor3 = accent()
    if mode == "reaction" then
        drill.ready = os.clock()+rng:NextNumber(2, 5);
        trainerStatus.Text = "Wait for GREEN, then tap/click the arena."
    else
        positionTarget();
        trainerStatus.Text = "Click the targets. Clicks on the background count as misses."
    end
end
connect(targetDot.Activated, "trainer hit", function()
    if drill.mode == "aim" or drill.mode == "challenge" then
        drill.hits = drill.hits + 1;
        drill.shots = drill.shots + 1;
        positionTarget()
    end
end)
connect(arena.Activated, "trainer click", function()
    if drill.mode == "reaction" then
        if drill.go then
            drill.reaction = math.floor((os.clock()-drill.ready)*1000+0.5);
            finishDrill("Reaction: "..drill.reaction.." ms")
        else
            finishDrill("Too early — try again")
        end
    elseif drill.mode then
        drill.shots = drill.shots + 1
    end
end)

-- ====================================================================
-- 09. Feature state transitions
-- Coordinate mutually exclusive modes and restore state when disabled.
-- ====================================================================
local restricted = {
    Aimbot = true,
    ["Aimbot V2"] = true,
    ESP = true,
    TargetLock = true,
    Fly = true,
    NoClip = true,
    Spectator = true,
    Freecam = true
}
onChange = function(k, v)
    if restricted[k] and v and not authorized then
        s[k] = false;
        notify("Enable authorized private mode in Dashboard first");
        return
    end
    if k == "Fly" and not v then
        stopFly()
    end
    if k == "NoClip" and not v then
        restoreCollisions()
    end
    if k == "ESP" and not v then
        clearESP()
    end
    if k == "Freecam" then
        if v then
            s.Spectator = false;
            s.Aimbot = false;
            s["Aimbot V2"] = false;
            s.Fly = false;
            stopFly();
            beginFreecam()
        else
            stopCamera()
        end
    elseif k == "Spectator" then
        if v then
            s.Freecam = false;
            s.Aimbot = false;
            s["Aimbot V2"] = false;
            s.Fly = false;
            stopFly();
            beginSpectator()
        else
            stopCamera()
        end
    elseif (k == "Aimbot" or k == "Aimbot V2") and v then
        if s.Freecam or s.Spectator then
            s.Freecam = false;
            s.Spectator = false;
            stopCamera()
        end
        if k == "Aimbot" then
            s["Aimbot V2"] = false
        else
            s.Aimbot = false
        end
    elseif k == "Fly" and v and (s.Freecam or s.Spectator) then
        s.Freecam = false;
        s.Spectator = false;
        stopCamera()
    end
    pad.Visible = UIS.TouchEnabled and (s.Freecam or s.Fly);
    if not pad.Visible then
        table.clear(touchMove)
    end
end
local function disableFeatures()
    for k in pairs(restricted) do
        s[k] = false
    end
    stopFly();
    restoreCollisions();
    clearESP();
    stopCamera();
    pad.Visible = false;
    table.clear(touchMove)
end
local function choosePlayer()
    local list = {};
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= me then
            table.insert(list, p)
        end
    end
    table.sort(list, function(a, b)
        return a.Name<b.Name
    end)
    if #list == 0 then
        selectedTarget = nil;
        notify("No other players");
        return
    end
    local idx = table.find(list, selectedTarget) or 0;
    selectedTarget = list[idx%#list+1]
    if s.Spectator then
        beginSpectator()
    end
end

-- ====================================================================
-- 10. Dashboard, training, visuals, movement and players
-- Bind the existing settings and training actions to the seven-tab interface.
-- ====================================================================
-- Seven tabs, with responsive native controls.
local dashStats = info("Dashboard", "FPS --  |  Ping --  |  Session 00:00", 48)
local permission = action("Dashboard", "Authorized private mode: OFF", function()
    authorized = not authorized
    if not authorized then
        disableFeatures()
    end
    refresh();
    notify(authorized and "Authorized mode enabled — use only with permission" or "Authorized mode disabled")
end)
table.insert(refreshers, function()
    permission.Text = "Authorized private mode: "..(authorized and "ON" or "OFF");
    permission.BackgroundColor3 = authorized and accent():Lerp(BTN, 0.35) or BTN
end)
info("Dashboard", "Only enable private mode if you own the experience or have permission to modify the client. A private server alone is not authorization.", 65)
action("Dashboard", "Start aim trainer", function()
    startDrill("aim")
end)
toggle("Dashboard", "Crosshair");
toggle("Dashboard", "Freecam");
toggle("Dashboard", "HUD", "Performance HUD")
action("Dashboard", "PANIC / CLOSE EVERYTHING", function()
    if cleanup then
        cleanup()
    end
end)
info("Training", "Local practice • no weapon or server hit events", 32)
action("Training", "Aim Trainer — unlimited", function()
    startDrill("aim")
end)
action("Training", "Reaction Test", function()
    startDrill("reaction")
end)
action("Training", "Private Challenge — timed score", function()
    startDrill("challenge")
end)
slider("Training", "TargetSize", "Target diameter", 30, 100, 5, " px")
slider("Training", "ChallengeSeconds", "Challenge time", 15, 60, 5, " s")
local resultLabel = info("Training", "Last result: --", 70)
local bestLabel = info("Training", "Personal best: 0", 35)
local historyLabel = info("Training", "Session history: --", 150)
action("Training", "Reset training scores", function()
    drill.best = 0;
    drill.reaction = nil;
    drill.last = nil;
    table.clear(drill.results);
    drill.shots = 0;
    drill.hits = 0;
    notify("Training scores reset")
end)
info("Training", "Compare challenge scores manually with friends. Scores are local; no remote leaderboard.", 58)
toggle("Visuals", "ShowFOV", "FOV circle");
slider("Visuals", "FOV", "FOV radius", 50, 700, 25, " px")
local colors = {};
for i, v in ipairs(palette) do
    colors[i] = v[1]
end
cycle("Visuals", "FOVColor", "FOV color", colors);
toggle("Visuals", "Crosshair");
cycle("Visuals", "CrosshairStyle", "Crosshair shape", styles)
slider("Visuals", "CrosshairSize", "Crosshair size", 4, 30, 2, " px");
cycle("Visuals", "CrosshairColor", "Crosshair color", colors);
toggle("Visuals", "RGBCrosshair", "Rainbow crosshair");
toggle("Visuals", "HUD", "Performance HUD")
toggle("Movement", "Fly");
slider("Movement", "FlySpeed", "Fly speed", 20, 300, 10);
toggle("Movement", "NoClip");
toggle("Movement", "Freecam", "Free camera")
slider("Movement", "CameraSpeed", "Freecam speed", 10, 150, 5)
info("Movement", "W/A/S/D + Space/Shift: move. Freecam: hold right mouse button and move mouse; on touch use the pad and drag the view outside the menu.", 75)
toggle("Players", "Aimbot");
toggle("Players", "Aimbot V2");
slider("Players", "Smoothness", "Aim smoothness", 0.05, 1, 0.05)
toggle("Players", "ESP");
toggle("Players", "TargetLock", "Target lock")
local playerBtn = action("Players", "Target: AUTO", function()
    if not authorized then
        notify("Enable authorized private mode first");
        return
    end;
    choosePlayer();
    if selectedTarget then
        s.TargetLock = true
    end;
    refresh()
end)
table.insert(refreshers, function()
    playerBtn.Text = "Target: "..(selectedTarget and selectedTarget.DisplayName or "AUTO")
end)
action("Players", "Clear target", function()
    selectedTarget = nil;
    s.TargetLock = false;
    if s.Spectator then
        change("Spectator", false, true)
    end;
    refresh()
end)
toggle("Players", "Spectator", "Spectator mode")
info("Players", "V4 tools retained for authorized tests. Select a player before spectator mode.", 50)

-- ====================================================================
-- 11. Performance statistics
-- Maintain rolling FPS and latency charts and expose diagnostic messages.
-- ====================================================================
local fpsLabel = info("Stats", "FPS: --", 35);
local pingLabel = info("Stats", "Ping: --", 35);
local timerLabel = info("Stats", "Session: 00:00", 35)
local function makeGraph(name)
    local holder = register("Stats", name, new("Frame", pages.Stats, {Size = UDim2.new(1, -7, 0, 95), BackgroundColor3 = PANEL, BorderSizePixel = 0}));
    round(holder, 7)
    local caption = label(holder, name, UDim2.fromOffset(8, 3), UDim2.new(1, -16, 0, 20), {TextSize = 11, TextColor3 = MUTED})
    local area = new("Frame", holder, {
        Position = UDim2.fromOffset(8, 25),
        Size = UDim2.new(1, -16, 1, -32),
        BackgroundTransparency = 1,
        ClipsDescendants = true
    })
    local bars = {};
    for i = 1, 30 do
        bars[i] = new("Frame", area, {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromScale((i-1)/30, 1),
            Size = UDim2.fromScale(0.028, 0),
            BackgroundColor3 = accent(),
            BorderSizePixel = 0
        })
    end
    return {bars = bars, data = {}, label = caption, name = name}
end
local fpsGraph = makeGraph("FPS history (30 samples)");
local pingGraph = makeGraph("Ping history (30 samples)")
local function graphPush(g, value, floorMax)
    table.insert(g.data, value or -1);
    if #g.data>30 then
        table.remove(g.data, 1)
    end
    local max = floorMax;
    for _, v in ipairs(g.data) do
        max = math.max(max, v)
    end
    g.label.Text = g.name.." | scale 0–"..math.ceil(max)
    for i, b in ipairs(g.bars) do
        local v = g.data[i-(30-#g.data)];
        b.Visible = v ~= nil and v >= 0;
        b.BackgroundColor3 = accent();
        b.Size = UDim2.fromScale(0.028, v and math.max(0, v/max) or 0)
    end
end
local statTraining = info("Stats", "Training hits: 0 | Accuracy: 0%", 45)
local diagnostic = info("Stats", "Diagnostics: no errors recorded", 160)
action("Stats", "Clear diagnostic log", function()
    table.clear(errors);
    table.clear(lastError)
end)

-- ====================================================================
-- 12. Settings and session presets
-- Choose themes, keybinds and three in-memory configuration slots.
-- ====================================================================
local themeNames = {};
for i, t in ipairs(themes) do
    themeNames[i] = t[1]
end
cycle("Settings", "Theme", "Theme", themeNames);
toggle("Settings", "RGBMenu", "RGB border");
slider("Settings", "MenuOpacity", "Menu opacity", 40, 100, 5, "%")
toggle("Settings", "Notifications");
local bindPending = nil
for _, pair in ipairs({{"MenuKey", "Show / hide menu"}, {"CloseKey", "Panic / close"}, {"TrainerKey", "Aim trainer"}}) do
    local k, name = pair[1], pair[2]
    local b = action("Settings", name, function()
        bindPending = k;
        notify("Press a new key (Esc to cancel)");
        refresh()
    end)
    table.insert(refreshers, function()
        b.Text = name..": "..(bindPending == k and "PRESS KEY..." or s[k])
    end)
end
local slot = 1;
local slotBtn = action("Settings", "Preset slot: 1", function()
    slot = slot%3+1;
    refresh()
end)
table.insert(refreshers, function()
    slotBtn.Text = "Preset slot: "..slot..(presets[slot] and " (saved)" or " (empty)")
end)
action("Settings", "Save preset", function()
    presets[slot] = copyPrefs();
    _G.PrivateHubV5Presets = presets;
    refresh();
    notify("Preset saved for this session")
end)
action("Settings", "Load preset", function()
    if presets[slot] then
        readPrefs(presets[slot]);
        refresh();
        notify("Preset loaded")
    else
        notify("Empty preset")
    end
end)
action("Settings", "Save visual preferences", function()
    _G.PrivateHubV5Preferences = copyPrefs();
    notify("Saved for this session")
end)
action("Settings", "Reset preferences / features", function()
    disableFeatures();
    authorized = false;
    selectedTarget = nil;
    bindPending = nil;
    for k, v in pairs(defaults) do
        s[k] = v
    end
    _G.PrivateHubV5Preferences = nil;
    refresh();
    notify("Defaults restored")
end)
action("Settings", "Close everything", function()
    if cleanup then
        cleanup()
    end
end)
info("Settings", "Preferences and 3 presets are session-only. No files are written; restricted features never restore automatically.", 65)

-- ====================================================================
-- 13. Window sizing and input routing
-- Handle drag, resize, keyboard input and touch controls.
-- ====================================================================
local footer = label(frame, "V5.0  |  native UI  |  local session", UDim2.fromOffset(13, 0), UDim2.new(1, -45, 0, 20), {TextSize = 10, TextColor3 = MUTED});
footer.Position = UDim2.new(0, 13, 1, -23)
local grip = rawButton(frame, "↘", UDim2.new(1, -27, 1, -25), UDim2.fromOffset(24, 22));
grip.TextColor3 = MUTED
local function viewport()
    local c = workspace.CurrentCamera;
    return c and c.ViewportSize or Vector2.new(800, 600)
end
local function clampWindow(x, y, w, h)
    local v = viewport();
    local maxW = math.max(160, v.X-12);
    local maxH = math.max(140, v.Y-12)
    w = math.clamp(w, math.min(340, maxW), maxW);
    h = math.clamp(h, math.min(330, maxH), maxH)
    frame.Size = UDim2.fromOffset(w, h);
    frame.Position = UDim2.fromOffset(math.clamp(x, 0, math.max(0, v.X-w)), math.clamp(y, 0, math.max(0, v.Y-h)))
    -- Compact sidebar for narrow devices; tabs remain scrollable by their page.
    local side = w<440 and 83 or 104
    sidebar.Size = UDim2.new(0, side, 1, -120)
    for _, p in pairs(pages) do
        p.Position = UDim2.fromOffset(side+18, 94);
        p.Size = UDim2.new(1, -side-30, 1, -120)
    end
    for _, b in pairs(tabButtons) do
        b.TextSize = w<440 and 10 or 12
    end
end
local function startPointer(kind, input)
    if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
        return
    end
    pointer = {
        kind = kind,
        touch = input.UserInputType == Enum.UserInputType.Touch and input or nil,
        origin = input.Position,
        pos = frame.AbsolutePosition,
        size = frame.AbsoluteSize
    }
end
connect(title.InputBegan, "drag", function(i)
    startPointer("drag", i)
end)
connect(grip.InputBegan, "resize", function(i)
    startPointer("resize", i)
end)
connect(UIS.InputChanged, "pointer", function(i)
    local p = pointer
    if p and ((p.touch and i == p.touch) or (not p.touch and i.UserInputType == Enum.UserInputType.MouseMovement)) then
        if p.kind == "slider" then
            p.set(i.Position.X)
        else
            local dx, dy = i.Position.X-p.origin.X, i.Position.Y-p.origin.Y
            clampWindow(p.pos.X+(p.kind == "drag" and dx or 0), p.pos.Y+(p.kind == "drag" and dy or 0), p.size.X+(p.kind == "resize" and dx or 0), p.size.Y+(p.kind == "resize" and dy or 0))
        end
    end
    if authorized and s.Freecam and freeCF and not pointer and not UIS:GetFocusedTextBox() and i.UserInputType == Enum.UserInputType.MouseMovement and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local pitch, yaw = freeCF:ToOrientation();
        pitch = math.clamp(pitch-i.Delta.Y*0.004, -1.5, 1.5);
        yaw = yaw - i.Delta.X*0.004
        freeCF = CFrame.new(freeCF.Position)*CFrame.fromOrientation(pitch, yaw, 0)
    end
end)
connect(UIS.TouchMoved, "freecam touch", function(i, processed)
    if not processed and authorized and s.Freecam and freeCF and not pointer then
        local pitch, yaw = freeCF:ToOrientation();
        pitch = math.clamp(pitch-i.Delta.Y*0.004, -1.5, 1.5);
        yaw = yaw - i.Delta.X*0.004
        freeCF = CFrame.new(freeCF.Position)*CFrame.fromOrientation(pitch, yaw, 0)
    end
end)
connect(UIS.InputEnded, "pointer release", function(i)
    if pointer and ((pointer.touch and i == pointer.touch) or (not pointer.touch and i.UserInputType == Enum.UserInputType.MouseButton1)) then
        pointer = nil
    end
end)
connect(UIS.WindowFocusReleased, "focus release", function()
    pointer = nil;
    table.clear(touchMove)
end)
connect(UIS.InputBegan, "keybind", function(i, processed)
    if i.KeyCode == Enum.KeyCode.Unknown then
        return
    end
    if bindPending then
        if i.KeyCode == Enum.KeyCode.Escape then
            bindPending = nil;
            refresh();
            return
        end
        local k = i.KeyCode.Name
        for _, other in ipairs({"MenuKey", "CloseKey", "TrainerKey"}) do
            if other ~= bindPending and s[other] == k then
                notify("Key already assigned");
                return
            end
        end
        s[bindPending] = k;
        bindPending = nil;
        refresh();
        notify("Key assigned: "..k);
        return
    end
    if processed or UIS:GetFocusedTextBox() then
        return
    end
    if i.KeyCode.Name == s.CloseKey then
        if cleanup then
            cleanup()
        end
    elseif i.KeyCode.Name == s.MenuKey and not drill.mode then
        showMenu(not frame.Visible)
    elseif i.KeyCode.Name == s.TrainerKey then
        if drill.mode then
            stopTraining()
        else
            startDrill("aim")
        end
    end
end)

-- ====================================================================
-- 14. Character and player lifecycle
-- Release character-specific resources and clear departed player references.
-- ====================================================================
connect(me.CharacterRemoving, "character cleanup", function()
    restoreCollisions();
    stopFly();
    if s.Freecam or s.Spectator then
        s.Freecam = false;
        s.Spectator = false;
        stopCamera();
        pad.Visible = UIS.TouchEnabled and s.Fly;
        table.clear(touchMove);
        refresh()
    end
end)
connect(Players.PlayerRemoving, "player cleanup", function(p)
    if highlights[p] then
        highlights[p]:Destroy();
        highlights[p] = nil
    end
    if selectedTarget == p then
        selectedTarget = nil;
        s.TargetLock = false;
        if s.Spectator then
            change("Spectator", false, true)
        end;
        refresh()
    end
end)

-- ====================================================================
-- 15. Physics update
-- Run the existing movement state updates and restore collisions when required.
-- ====================================================================
local function updatePhysics()
    if not authorized then
        return
    end
    local c = me.Character;
    local root = c and c:FindFirstChild("HumanoidRootPart");
    local h = c and c:FindFirstChildOfClass("Humanoid");
    local cam = workspace.CurrentCamera
    if s.NoClip and c then
        if physicalChar ~= c then
            restoreCollisions();
            physicalChar = c
        end
        for _, part in ipairs(c:GetDescendants()) do
            if part:IsA("BasePart") then
                if savedCollisions[part] == nil then
                    savedCollisions[part] = part.CanCollide
                end;
                part.CanCollide = false
            end
        end
    elseif physicalChar then
        restoreCollisions()
    end
    if not s.Fly or not root or not h or h.Health <= 0 or not cam then
        stopFly();
        return
    end
    if not flyAttachment or flyAttachment.Parent ~= root or not flyVelocity or flyVelocity.Parent ~= root then
        stopFly();
        flyAttachment = new("Attachment", root, {Name = "PrivateHubV5Flight"})
        flyVelocity = new("LinearVelocity", root, {
            Attachment0 = flyAttachment,
            RelativeTo = Enum.ActuatorRelativeTo.World,
            VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
            MaxForce = math.huge,
            VectorVelocity = Vector3.zero
        })
    end
    flyVelocity.VectorVelocity = movement(cam.CFrame)*s.FlySpeed
end
connect(RunService.PreSimulation, "physics", updatePhysics)

-- ====================================================================
-- 16. Frame updates and diagnostics
-- Sample performance, update the camera and local training status.
-- ====================================================================
local elapsed, frames, fpsTime, espTime, statTime, clockStart = 0, 0, 0, 0, 0, os.clock()
local fps, ping = nil, nil;
local lastViewport = Vector2.zero
local function readPing()
    local ok, v = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    return ok and type(v) == "number" and v >= 0 and v or nil
end
local function sessionTime()
    local t = math.floor(os.clock()-clockStart);
    return string.format("%02d:%02d:%02d", math.floor(t/3600), math.floor(t/60)%60, t%60)
end
local function updateStats(dt)
    frames = frames + 1;
    fpsTime = fpsTime + dt;
    statTime = statTime + dt;
    elapsed = elapsed + dt
    if fpsTime >= 0.5 then
        fps = math.floor(frames/fpsTime+0.5);
        frames = 0;
        fpsTime = 0
    end
    if s.RGBMenu then
        stroke.Color = Color3.fromHSV(elapsed*0.18%1, 0.85, 1)
    end
    if s.RGBCrosshair and s.Crosshair then
        paintCross(Color3.fromHSV(elapsed*0.25%1, 0.9, 1))
    end
    if statTime<1 then
        return
    end;
    statTime = 0
    ping = readPing();
    local f = fps and tostring(fps) or "--";
    local p = ping and string.format("%.0f ms", ping) or "N/A";
    local t = sessionTime()
    fpsLabel.Text = "FPS: "..f;
    pingLabel.Text = "Ping: "..p;
    timerLabel.Text = "Session: "..t;
    dashStats.Text = "FPS "..f.."  |  Ping "..p.."  |  "..t;
    hud.Text = "FPS "..f.." | "..p.." | "..t
    graphPush(fpsGraph, fps, 60);
    graphPush(pingGraph, ping, 50)
    statTraining.Text = string.format("Training hits: %d / %d | Accuracy: %.1f%%", drill.hits, drill.shots, accuracy())
    resultLabel.Text = "Last result: "..(drill.last or "--");
    bestLabel.Text = "Challenge personal best: "..drill.best..(drill.reaction and " | Reaction: "..drill.reaction.." ms" or "")
    historyLabel.Text = #drill.results>0 and table.concat(drill.results, "\n") or "Session history: --"
    diagnostic.Text = #errors == 0 and "Diagnostics: no errors recorded" or ("Diagnostics ("..#errors..")\n"..table.concat(errors, "\n", math.max(1, #errors-3)))
    local v = viewport();
    if v ~= lastViewport then
        lastViewport = v;
        clampWindow(frame.AbsolutePosition.X, frame.AbsolutePosition.Y, frame.AbsoluteSize.X, frame.AbsoluteSize.Y)
    end
end
local function updateCamera(dt)
    if not authorized then
        return
    end
    local cam = workspace.CurrentCamera;
    if not cam then
        return
    end
    if savedCamera and savedCamera.camera ~= cam then
        stopCamera();
        s.Freecam = false;
        s.Spectator = false;
        refresh();
        return
    end
    if s.Freecam and freeCF then
        freeCF = freeCF+movement(freeCF)*s.CameraSpeed*math.min(dt, 0.1);
        cam.CFrame = freeCF;
        cam.Focus = freeCF*CFrame.new(0, 0, -12);
        return
    end
    if s.Spectator then
        if validTarget(selectedTarget) then
            cam.CameraSubject = selectedTarget.Character:FindFirstChildOfClass("Humanoid")
        else
            change("Spectator", false, true)
        end
        return
    end
    if not drill.mode and (s.Aimbot or s["Aimbot V2"]) then
        local p = target();
        if validTarget(p) then
            cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, p.Character.Head.Position), s["Aimbot V2"] and 0.65 or s.Smoothness)
        end
    end
end
local function updateTraining()
    if not drill.mode then
        return
    end
    local now = os.clock()
    if drill.mode == "reaction" then
        if not drill.go and now >= drill.ready then
            drill.go = true;
            drill.ready = now;
            arena.BackgroundColor3 = Color3.fromRGB(30, 160, 91);
            trainerStatus.Text = "CLICK / TAP NOW!"
        end
    else
        local remaining = math.max(0, drill.finish-now)
        trainerStatus.Text = string.format("Hits %d | Misses %d | %.1f%% accuracy", drill.hits, drill.shots-drill.hits, accuracy())..(drill.mode == "challenge" and string.format(" | %.1fs", remaining) or "")
        if drill.mode == "challenge" and now >= drill.finish then
            finishDrill()
        end
    end
end
connect(RunService.RenderStepped, "render", function(dt)
    guarded("stats", updateStats, dt);
    guarded("camera", updateCamera, dt);
    guarded("training", updateTraining)
    espTime = espTime + dt;
    if espTime >= 0.3 then
        espTime = 0;
        guarded("ESP", updateESP)
    end
end)

-- ====================================================================
-- 17. Shutdown and initialization
-- Disconnect tracked events, restore state and remove the interface.
-- ====================================================================
cleanup = function()
    if not active then
        return
    end
    active = false;
    authorized = false
    for _, c in ipairs(connections) do
        if c.Connected then
            c:Disconnect()
        end
    end;
    table.clear(connections)
    guarded("restore collisions", restoreCollisions);
    guarded("stop fly", stopFly);
    guarded("restore camera", stopCamera);
    guarded("clear highlights", clearESP)
    if gui.Parent then
        gui:Destroy()
    end
    if _G.PrivateHubV5Cleanup == cleanup then
        _G.PrivateHubV5Cleanup = nil
    end
end
_G.PrivateHubV5Cleanup = cleanup
selectTab("Dashboard");
refresh();
clampWindow(35, 65, 590, 490);
notify("Private Hub V5 loaded")
print("PRIVATE HUB V5 LOADED | native Luau | private authorization required")
