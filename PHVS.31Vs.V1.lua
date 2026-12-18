-- Prívate Hub Version Selector
-- Para tu experiencia en Roblox Studio. Coloca el contenido en un LocalScript
-- en StarterPlayer > StarterPlayerScripts e inicia el juego con Play.
-- K muestra u oculta la ventana. También se puede reabrir desde el botón PH.
-- El catálogo contiene solo etiquetas y nombres de archivo, sin código remoto.
-- SelectedVersion y SelectedFile son atributos locales de la ScreenGui.

local Players = game:GetService("Players")
local input = game:GetService("UserInputService")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local title = "Prívate Hub Version Selector"
local latest = "V5.4"
local catalog = {
    {"V1",         "V1.txt"},
    {"V2",         "V2.txt"},
    {"V3",         "V3.txt"},
    {"V3.1.1",     "V3.1.txt"},
    {"V3.1.2",     "V3.1.lua"},
    {"V3.2",       "V3.2.lua"},
    {"V3.3",       "V3.3.lua"},
    {"V3.4",       "V3.4.lua"},
    {"V4",         "Private_Hub_V4.lua"},
    {"V4.1",       "RIVALS_KEYLESS_HUB_V4.1.lua"},
    {"V4.1.2",     "Private_Hub_V4.1.2.lua"},
    {"V4.2",       "RIVALS_KEYLESS_HUB_V4.2.lua"},
    {"V4.3",       "RIVALS_KEYLESS_HUB_V4.3_LUA.lua"},
    {"V4.4",       "RIVALS_KEYLESS_HUB_V4.4_LUA.lua"},
    {"V4.5",       "RIVALS_KEYLESS_HUB_V4.5_LUA.lua"},
    {"V4.6",       "RIVALS_KEYLESS_HUB_V4.6.lua"},
    {"V4.7.1",     "PRIVATE_HUB_V4.7.1_VISUAL.lua"},
    {"V4.7.2",     "PRIVATE_HUB_V4.7.2_COMBINED_LUA.lua"},
    {"V4.8.1",     "PRIVATE_HUB_V4.8.1_CLIENT.lua"},
    {"V4.9.1",     "PRIVATE_HUB_V4.9.1_CLIENT.lua"},
    {"V5",         "PRIVATE_HUB_V5_CLIENT.lua"},
    {"V5.1",       "PRIVATE_HUB_V5.1_CLIENT.lua"},
    {"V5.2",       "PRIVATE_HUB_V5.2_CLIENT.lua"},
    {"V5.3",       "OMEGA_HUB_V5.3.lua"},
    {"V5.3.2",     "OMEGA_HUB_V5.3.2.lua"},
    {"V5.3.3",     "OMEGA_HUB_V5.3.3.lua"},
    {"V5.3.4",     "OMEGA_HUB_V5.3.4.lua"},
    {"V5.3.5",     "OMEGA_HUB_V5.3.5.lua"},
    {"V5.3.5 FIX", "OMEGA_HUB_V5.3.5.FIXED.lua"},
    {"V5.3.6",     "OMEGA_HUB_V5.3.6.lua"},
    {"V5.4",       "PRIVATE_HUB_V5.4.lua"},
}

local old = playerGui:FindFirstChild(title)
if old and old:GetAttribute("PrivateHubCatalog") then old:Destroy() end

local rgb = Color3.fromRGB
local off = UDim2.fromOffset
local black, card, hover = rgb(13,13,16), rgb(28,28,33), rgb(45,45,52)
local white, dim, line = rgb(249,249,250), rgb(177,177,188), rgb(53,53,61)
local red, bright = rgb(210,24,49), rgb(255,66,85)
local normal, bold = Enum.Font.GothamMedium, Enum.Font.GothamBold
local W, topH = 366, 44

local function create(class, parent, props)
    local obj = Instance.new(class)
    for k,v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function rect(class, parent, name, x, y, w, h, color, radius)
    local obj = create(class, parent, {
        Name=name, Position=off(x,y), Size=off(w,h), BorderSizePixel=0,
        BackgroundColor3=color or black, BackgroundTransparency=color and 0 or 1,
    })
    if radius then create("UICorner", obj, {CornerRadius=UDim.new(0,radius)}) end
    return obj
end

local function outline(parent, color)
    return create("UIStroke", parent, {
        Color=color, Thickness=1, ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
    })
end

local function label(parent, name, value, x,y,w,h, size, color, centered)
    local l = rect("TextLabel", parent, name, x,y,w,h)
    l.Font, l.Text, l.TextColor3, l.TextSize = bold, value, color, size
    l.TextXAlignment = centered and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    l.AutoLocalize = false
    return l
end

local function button(parent, name, value, x,y,w,h, size)
    local b = rect("TextButton", parent, name, x,y,w,h, card,6)
    b.AutoButtonColor, b.AutoLocalize = false, false
    b.Text, b.TextSize, b.Font, b.TextColor3 = value, size, bold, white
    return b
end

local function simpleHover(b, over)
    local base = b.BackgroundColor3
    b.MouseEnter:Connect(function() b.BackgroundColor3 = over end)
    b.MouseLeave:Connect(function() b.BackgroundColor3 = base end)
end

local gui = create("ScreenGui", playerGui, {
    Name=title, DisplayOrder=25, ResetOnSpawn=false, ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    AutoLocalize=false,
})
gui:SetAttribute("PrivateHubCatalog", true)
local area = rect("Frame", gui, "Area", 0,0,1,1)
area.Size = UDim2.fromScale(1,1)
local win = rect("Frame", area, "Panel", 0,0,W,456, black,13)
win.Active = true
outline(win, rgb(73,62,68))
local scale = create("UIScale", win, {Scale=1})

-- Solo la parte superior se usa para arrastrar. Los dos botones son independientes.
local handle = rect("Frame", win, "Drag", 0,0,292,topH)
handle.Active = true
for n=0,2 do
    local stripe = rect("Frame", handle, "Mark", 17+n*7,13,4,18, n==0 and red or bright,1)
    stripe.Rotation = 20
end
label(handle, "Title", title, 46,0,245,topH,15,white)
local collapse = button(win,"Minimize","−",294,8,28,28,18)
local close = button(win,"Close","×",328,8,28,28,18)
simpleHover(collapse, hover)
simpleHover(close, red)
local reopen = button(area,"Reopen","PH",10,0,42,36,14)
reopen.Position, reopen.Visible = UDim2.new(0,10,0.5,-18), false
reopen.BackgroundColor3 = red
simpleHover(reopen, bright)

local body = rect("Frame", win, "Body", 0,topH,W,412)
rect("Frame",body,"Divider",1,0,W-2,1,line)
rect("Frame",body,"Accent",14,0,74,2,bright,1)
label(body,"SelectionLabel","SELECCIONADA",14,12,212,14,10,bright)
local value = label(body,"Selected","",14,28,246,28,24,white)
local fileName = label(body,"File","",14,58,338,16,12,dim)
fileName.Font = Enum.Font.Code
local counter = label(body,"Counter","",226,29,60,26,11,dim,true)
counter.Font = normal
local prev = button(body,"Previous","‹",290,28,28,28,22)
local nextBtn = button(body,"Next","›",324,28,28,28,22)
simpleHover(prev,hover)
simpleHover(nextBtn,hover)

local filters = rect("Frame",body,"Series",14,86,338,32,rgb(20,20,24),7)
local grid = rect("Frame",body,"Versions",14,130,338,266)
local series = {"Todas","V1","V2","V3","V4","V5"}
local tabs, cells, strokes = {}, {}, {}
local selected, current, hovering = #catalog, 1, nil
local visible = {}
local compact, fullHeight = false, 456
local left, top, drag

-- Todos los cálculos de posición se hacen en píxeles de la pantalla.
local function bound(v, last)
    return math.max(0, math.min(v, last))
end
local function fit()
    local viewport = area.AbsoluteSize
    if viewport.X < 1 or viewport.Y < 1 then return end
    local factor = math.max(0.01, math.min(1, (viewport.X-10)/W, (viewport.Y-10)/fullHeight))
    scale.Scale = factor
    local h = compact and topH or fullHeight
    win.Size, body.Visible = off(W,h), not compact
    body.Size = off(W,fullHeight-topH)
    collapse.Text = compact and "+" or "−"
    local xmax, ymax = viewport.X-W*factor, viewport.Y-h*factor
    left = bound(left or xmax/2, xmax)
    top = bound(top or ymax/2, ymax)
    win.Position = off(math.floor(left), math.floor(top))
end

local function paint(i)
    local active = selected == i
    cells[i].BackgroundColor3 = active and red or (hovering == i and hover or card)
    cells[i].TextColor3 = active and white or rgb(224,224,230)
    strokes[i].Color = active and bright or (hovering == i and dim or line)
end

local function choose(i)
    local last = selected
    selected = i
    local row = catalog[i]
    value.Text, fileName.Text = row[1], row[2]
    gui:SetAttribute("SelectedFile", row[2])
    gui:SetAttribute("SelectedVersion", row[1])
    local ordinal = 1
    for pos, index in ipairs(visible) do
        if index == i then
            ordinal = pos
            break
        end
    end
    counter.Text = string.format("%02d / %02d",ordinal,#visible)
    paint(last)
    paint(i)
end

local function step(direction)
    for pos, index in ipairs(visible) do
        if index == selected then
            choose(visible[1 + (pos-1+direction) % #visible])
            return
        end
    end
end

-- Se conservan las entradas al filtrar. El último botón ocupa el hueco restante.
local function filter(n)
    current, visible, hovering = n, {}, nil
    local keep = false
    for i, row in ipairs(catalog) do
        local match = n == 1 or row[1]:match("^V%d+") == series[n]
        cells[i].Visible = match
        if match then
            visible[#visible+1] = i
            if selected == i then keep = true end
        end
        paint(i)
    end
    for j,b in ipairs(tabs) do
        b.BackgroundTransparency = (n == j) and 0 or 1
        b.TextColor3 = (n == j) and white or dim
    end
    for pos, i in ipairs(visible) do
        local col, row = (pos-1)%4, math.floor((pos-1)/4)
        local width = pos == #visible and 338 - col*86 or 80
        cells[i].Size = off(width,28)
        cells[i].Position = off(col*86, row*34)
    end
    local many = #visible > 1
    prev.Visible, nextBtn.Visible = many, many
    counter.Position = off(many and 226 or 292,29)
    local gridH = math.ceil(#visible/4)*34-6
    grid.Size = off(338,gridH)
    fullHeight = topH+130+gridH+16
    choose(keep and selected or visible[#visible])
    fit()
end

for j,name in ipairs(series) do
    local x = j==1 and 3 or 70+(j-2)*53
    local b = button(filters,"Filter"..j,name,x,3,j==1 and 66 or 52,26,12)
    tabs[j] = b
    b.BackgroundColor3 = red
    b.Activated:Connect(function() filter(j) end)
    b.MouseEnter:Connect(function() b.TextColor3 = white end)
    b.MouseLeave:Connect(function() if current ~= j then b.TextColor3 = dim end end)
end

for i,row in ipairs(catalog) do
    local isLatest = row[1] == latest
    local b = button(grid,"Version"..i, isLatest and "" or row[1],0,0,80,28,
        row[1]:find("FIX") and 11 or 13)
    b:SetAttribute("Version", row[1])
    cells[i], strokes[i] = b, outline(b,line)
    if isLatest then
        local group = rect("Frame",b,"LatestGroup",0,0,108,28)
        group.Position = UDim2.new(0.5,-54,0,0)
        label(group,"VersionName",latest,0,0,44,28,13,white,true)
        local badge = label(group,"Badge","Latest",51,5,55,18,11,rgb(163,9,30),true)
        badge.BackgroundColor3, badge.BackgroundTransparency = rgb(255,235,238), 0
        create("UICorner",badge,{CornerRadius=UDim.new(0,4)})
    end
    b.MouseEnter:Connect(function()
        hovering = i
        paint(i)
    end)
    b.MouseLeave:Connect(function()
        if hovering == i then hovering = nil end
        paint(i)
    end)
    b.Activated:Connect(function() choose(i) end)
end
prev.Activated:Connect(function() step(-1) end)
nextBtn.Activated:Connect(function() step(1) end)
local function show(open)
    drag = nil
    win.Visible, reopen.Visible = open, not open
    if open then
        compact = false
        fit()
    end
end
collapse.Activated:Connect(function()
    compact = not compact
    fit()
end)
close.Activated:Connect(function() show(false) end)
reopen.Activated:Connect(function() show(true) end)

-- Un solo puntero a la vez. Un segundo dedo no mueve la ventana.
local mouse, touch = Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch
handle.InputBegan:Connect(function(p)
    local kind = p.UserInputType
    if drag or (kind ~= mouse and kind ~= touch) then return end
    if left == nil then fit() end
    if left then
        drag = {source=p, mouse=kind==mouse, dx=left-p.Position.X, dy=top-p.Position.Y}
    end
end)

local connections = {}
local function listen(event, callback)
    connections[#connections+1] = event:Connect(callback)
end
local function release() drag = nil end

listen(input.InputChanged,function(p)
    if not drag then return end
    if drag.mouse then
        if p.UserInputType ~= Enum.UserInputType.MouseMovement then return end
    elseif p ~= drag.source then return end
    left, top = drag.dx+p.Position.X, drag.dy+p.Position.Y
    fit()
end)
listen(input.InputEnded,function(p)
    if drag and (p == drag.source or (drag.mouse and p.UserInputType == mouse)) then
        release()
    end
end)
listen(input.WindowFocusReleased, release)
listen(input.InputBegan,function(p, consumed)
    if consumed or input:GetFocusedTextBox() then return end
    if p.KeyCode == Enum.KeyCode.K then show(not win.Visible) end
end)
listen(area:GetPropertyChangedSignal("AbsoluteSize"),function()
    release()
    fit()
end)
gui.Destroying:Connect(function()
    for _,connection in ipairs(connections) do connection:Disconnect() end
    release()
end)
listen(script.Destroying,function()
    if gui.Parent then gui:Destroy() end
end)
filter(1)
