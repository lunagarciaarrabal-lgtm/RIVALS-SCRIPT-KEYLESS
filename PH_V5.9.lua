local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

--========================================================
-- SETTINGS
--========================================================

local flySpeed = 100

local flying = false
local following = false
local infiniteJump = false
local espEnabled = false
local aimbotEnabled = false

local upHeld = false
local downHeld = false

local savedCFrame = nil

local flyConnection = nil
local followConnection = nil
local aimbotConnection = nil

local espObjects = {}

--========================================================
-- REMOVE OLD GUI
--========================================================

local old = playerGui:FindFirstChild("IBISHUB5.9.1")

if old then
	old:Destroy()
end

--========================================================
-- GUI
--========================================================

local gui = Instance.new("ScreenGui")
gui.Name = "IBISHUB5.9.1"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local hubLinks = {}
local hubClosed = false

local function listenHub(signal, callback)
    if hubClosed then return end
    local link = signal:Connect(callback)
    table.insert(hubLinks, link)
    return link
end

gui.Destroying:Connect(function()
    hubClosed = true

    for _, link in ipairs(hubLinks) do
        link:Disconnect()
    end

    table.clear(hubLinks)
end)

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 250, 0, 340)
main.Position = UDim2.new(0.5, -81, 0.5, -110)
main.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
main.BorderSizePixel = 0
main.Parent = gui

local guiScale = Instance.new("UIScale")
guiScale.Scale = 0.65
guiScale.Parent = main

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 16)
mainCorner.Parent = main

local mainStroke = Instance.new("UIStroke")
mainStroke.Thickness = 3
mainStroke.Parent = main

--========================================================
-- TITLE
--========================================================

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 40)
title.Position = UDim2.new(0, 8, 0, 3)
title.BackgroundTransparency = 1
title.Text = "IBISHUBV5.9.1"
title.TextScaled = true
title.Font = Enum.Font.GothamBlack
title.TextColor3 = Color3.new(1, 1, 1)
title.Parent = main

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 22)
status.Position = UDim2.new(0, 8, 0, 44)
status.BackgroundTransparency = 1
status.Text = "●IBISHUB 5.9.1 READY"
status.TextScaled = true
status.Font = Enum.Font.GothamBold
status.TextColor3 = Color3.new(1, 1, 1)
status.Parent = main

--========================================================
-- COLOR
--========================================================

local red = Color3.fromRGB(255, 0, 0)

mainStroke.Color = red
title.TextColor3 = red
status.TextColor3 = red

--========================================================
-- BUTTON CREATOR
--========================================================

local function createButton(text, x, y, width, height)

	local button = Instance.new("TextButton")

	button.Size = UDim2.new(0, width, 0, height)
	button.Position = UDim2.new(0, x, 0, y)

	button.BackgroundColor3 =
		Color3.fromRGB(27, 27, 38)

	button.BorderSizePixel = 0

	button.Text = text
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextScaled = true
	button.Font = Enum.Font.GothamBold

	button.AutoButtonColor = false
	button.Parent = main

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = button

	stroke.Color = Color3.fromRGB(255, 0, 0)

	return button
end

--========================================================
-- BUTTONS
--========================================================

local flyButton =
	createButton("FLY OFF", 10, 75, 110, 36)

local followButton =
	createButton("RAGE OFF", 130, 75, 110, 36)

local jumpButton =
	createButton("INF JUMP OFF", 10, 118, 110, 36)

local saveButton =
	createButton("WP SAVE", 130, 118, 110, 36)

local returnButton =
	createButton("WP RETURN", 10, 161, 110, 36)

local espButton =
	createButton("ESP OFF", 130, 161, 110, 36)

local aimbotButton =
	createButton("AIMBOT OFF", 10, 204, 110, 36)

local hideButton =
	createButton("-", 130, 204, 110, 36)

--========================================================
-- SPEED
--========================================================

local speedBox = Instance.new("TextBox")

speedBox.Size = UDim2.new(0, 230, 0, 34)
speedBox.Position = UDim2.new(0, 10, 0, 247)

speedBox.BackgroundColor3 =
	Color3.fromRGB(24, 24, 34)

speedBox.BorderSizePixel = 0

speedBox.Text = tostring(flySpeed)
speedBox.PlaceholderText = "Fly Speed"

speedBox.TextColor3 =
	Color3.new(1, 1, 1)

speedBox.TextScaled = true
speedBox.Font = Enum.Font.GothamBold
speedBox.ClearTextOnFocus = false
speedBox.Parent = main

local speedCorner = Instance.new("UICorner")
speedCorner.CornerRadius = UDim.new(0, 10)
speedCorner.Parent = speedBox

local speedStroke = Instance.new("UIStroke")
speedStroke.Thickness = 2
speedStroke.Parent = speedBox

--========================================================
-- MOBILE CONTROLS
--========================================================

local upButton =
	createButton("⬆", 10, 290, 70, 36)

local downButton =
	createButton("⬇", 90, 290, 70, 36)

local infoButton =
	createButton("⚡", 170, 290, 70, 36)

--========================================================
-- CHARACTER
--========================================================

local function getCharacter()

	local character = player.Character

	if not character then
		return nil
	end

	local humanoid =
		character:FindFirstChildOfClass("Humanoid")

	local root =
		character:FindFirstChild("HumanoidRootPart")

	if humanoid and root then
		return character, humanoid, root
	end

	return nil
end

--========================================================
-- NEAREST PLAYER
--========================================================

local function getNearestPlayer()

	local character, humanoid, root =
		getCharacter()

	if not root then
		return nil
	end

	local nearest = nil
	local nearestDistance = math.huge

	for _, target in ipairs(Players:GetPlayers()) do

		if target ~= player then

			local targetCharacter =
				target.Character

			local targetHumanoid =
				targetCharacter
				and targetCharacter:FindFirstChildOfClass(
					"Humanoid"
				)

			local targetRoot =
				targetCharacter
				and targetCharacter:FindFirstChild(
					"HumanoidRootPart"
				)

			if targetHumanoid
				and targetRoot
				and targetHumanoid.Health > 0 then

				local distance =
					(
						root.Position -
						targetRoot.Position
					).Magnitude

				if distance < nearestDistance then

					nearestDistance =
						distance

					nearest = target
				end
			end
		end
	end

	return nearest
end

--========================================================
-- FLY
--========================================================

local function stopFly()

	flying = false

	if flyConnection then
		flyConnection:Disconnect()
		flyConnection = nil
	end

	local character, humanoid =
		getCharacter()

	if humanoid then
		humanoid.PlatformStand = false
		humanoid:ChangeState(
			Enum.HumanoidStateType.GettingUp
		)
	end

	flyButton.Text = "FLY OFF"

	if not following and not aimbotEnabled then
		status.Text = "● READY"
	end
end

local function startFly()

	if flyConnection then
		flyConnection:Disconnect()
	end

	flying = true

	flyButton.Text = "FLY ON"

	flyConnection =
		RunService.RenderStepped:Connect(function()

			if not flying then
				return
			end

			local character, humanoid, root =
				getCharacter()

			if not character
				or not humanoid
				or not root then
				return
			end

			local direction =
				humanoid.MoveDirection

			local velocity =
				direction * flySpeed

			if upHeld then
				velocity +=
					Vector3.new(
						0,
						flySpeed,
						0
					)
			end

			if downHeld then
				velocity +=
					Vector3.new(
						0,
						-flySpeed,
						0
					)
			end

			root.AssemblyLinearVelocity =
				velocity

			humanoid.PlatformStand = true

			if not following
				and not aimbotEnabled then

				status.Text = "● FLYING"
			end
		end)
end

flyButton.MouseButton1Click:Connect(function()

	if flying then
		stopFly()
	else
		startFly()
	end
end)

--========================================================
-- SPEED
--========================================================

speedBox.FocusLost:Connect(function()

	local value =
		tonumber(speedBox.Text)

	if value then

		flySpeed =
			math.clamp(
				math.floor(value),
				1,
				500
			)

		speedBox.Text =
			tostring(flySpeed)

	else

		speedBox.Text =
			tostring(flySpeed)
	end
end)

--========================================================
-- INFINITE JUMP
--========================================================

jumpButton.MouseButton1Click:Connect(function()

	infiniteJump =
		not infiniteJump

	if infiniteJump then

		jumpButton.Text =
			"INF JUMP ON"

	else

		jumpButton.Text =
			"INF JUMP OFF"
	end
end)

listenHub(UIS.JumpRequest, function()

	if not infiniteJump then
		return
	end

	local character, humanoid =
		getCharacter()

	if humanoid
		and humanoid.Health > 0 then

		humanoid:ChangeState(
			Enum.HumanoidStateType.Jumping
		)
	end
end)

--========================================================
-- FOLLOW
--========================================================

local function stopFollowing()

	following = false

	if followConnection then
		followConnection:Disconnect()
		followConnection = nil
	end

	followButton.Text =
		"RAGE OFF"

	if not flying
		and not aimbotEnabled then

		status.Text = "● READY"
	end
end

local function startFollowing()

	if followConnection then
		followConnection:Disconnect()
	end

	following = true

	followButton.Text =
		"RAGE ON"

	followConnection =
		RunService.Heartbeat:Connect(function()

			if not following then
				return
			end

			local character, humanoid, root =
				getCharacter()

			if not root then
				return
			end

			local target =
				getNearestPlayer()

			if not target then

				status.Text =
					"● NO PLAYERS"

				return
			end

			local targetCharacter =
				target.Character

			local targetRoot =
				targetCharacter
				and targetCharacter:FindFirstChild(
					"HumanoidRootPart"
				)

			if not targetRoot then
				return
			end

			root.CFrame =
				targetRoot.CFrame

			root.AssemblyLinearVelocity =
				targetRoot.AssemblyLinearVelocity

			status.Text =
				"● RAGEING " ..
				target.DisplayName
		end)
end

followButton.MouseButton1Click:Connect(function()

	if following then
		stopFollowing()
	else
		startFollowing()
	end
end)

--========================================================
-- SAVE LOCATION
--========================================================

saveButton.MouseButton1Click:Connect(function()

	local character, humanoid, root =
		getCharacter()

	if not root then
		status.Text = "● NO CHARACTER"
		return
	end

	savedCFrame =
		root.CFrame

	status.Text =
		"● WP SAVED"
end)

--========================================================
-- RETURN
--========================================================

returnButton.MouseButton1Click:Connect(function()

	if not savedCFrame then

		status.Text =
			"● NO WP"

		return
	end

	local character, humanoid, root =
		getCharacter()

	if not root then
		return
	end

	root.CFrame =
		savedCFrame

	root.AssemblyLinearVelocity =
		Vector3.zero

	status.Text =
		"● RETURNED"
end)

--========================================================
-- ESP
--========================================================

local function removeESP()

	for target, highlight in pairs(espObjects) do

		if highlight then
			highlight:Destroy()
		end

		espObjects[target] = nil
	end
end

local function addESP(target)

	if target == player then
		return
	end

	local character =
		target.Character

	if not character then
		return
	end

	local oldESP =
		character:FindFirstChild("ESP")

	if oldESP then
		oldESP:Destroy()
	end

	local highlight =
		Instance.new("Highlight")

	highlight.Name =
		"ESP"

	highlight.FillTransparency =
		0.65

	highlight.OutlineTransparency =
		0

	highlight.DepthMode =
		Enum.HighlightDepthMode.AlwaysOnTop

	highlight.Adornee =
		character

	highlight.Parent =
		character

	espObjects[target] =
		highlight
end

local function updateESP()

	removeESP()

	if not espEnabled then
		return
	end

	for _, target in ipairs(Players:GetPlayers()) do
		addESP(target)
	end
end

espButton.MouseButton1Click:Connect(function()

	espEnabled =
		not espEnabled

	if espEnabled then

		espButton.Text =
			"ESP ON"

		updateESP()

	else

		espButton.Text =
			"ESP OFF"

		removeESP()
	end
end)

--========================================================
-- PLAYER WATCH
--========================================================

local function watchPlayer(target)

	if target == player then
		return
	end

	listenHub(target.CharacterAdded, function()

		task.wait(0.5)

		if espEnabled then
			addESP(target)
		end
	end)
end

for _, target in ipairs(Players:GetPlayers()) do
	watchPlayer(target)
end

listenHub(Players.PlayerAdded, watchPlayer)

listenHub(Players.PlayerRemoving, function(target)

	if espObjects[target] then

		espObjects[target]:Destroy()
		espObjects[target] = nil
	end
end)

--========================================================
-- 🎯 AIMBOT
--========================================================

local function getAimbotTarget()

	local character, humanoid, root =
		getCharacter()

	if not root then
		return nil
	end

	local nearest = nil
	local nearestDistance = math.huge

	for _, target in ipairs(Players:GetPlayers()) do

		if target ~= player then

			local targetCharacter =
				target.Character

			local targetHumanoid =
				targetCharacter
				and targetCharacter:FindFirstChildOfClass(
					"Humanoid"
				)

			local targetRoot =
				targetCharacter
				and targetCharacter:FindFirstChild(
					"HumanoidRootPart"
				)

			local targetHead =
				targetCharacter
				and targetCharacter:FindFirstChild(
					"Head"
				)

			if targetHumanoid
				and targetRoot
				and targetHead
				and targetHumanoid.Health > 0 then

				local distance =
					(
						root.Position -
						targetRoot.Position
					).Magnitude

				if distance < nearestDistance then

					nearestDistance =
						distance

					nearest = target
				end
			end
		end
	end

	return nearest
end

local function stopAimbot()

	aimbotEnabled = false

	if aimbotConnection then
		aimbotConnection:Disconnect()
		aimbotConnection = nil
	end

	aimbotButton.Text =
		"AIMBOT OFF"

	if not flying
		and not following then

		status.Text =
			"● READY"
	end
end

local function startAimbot()

	if aimbotConnection then
		aimbotConnection:Disconnect()
	end

	aimbotEnabled = true

	aimbotButton.Text =
		"AIMBOT ON"

	aimbotConnection =
		RunService.RenderStepped:Connect(function()

			if not aimbotEnabled then
				return
			end

			local camera =
				workspace.CurrentCamera

			if not camera then
				return
			end

			local target =
				getAimbotTarget()

			if not target then

				status.Text =
					"● NO TARGET"

				return
			end

			local targetCharacter =
				target.Character

			local targetHead =
				targetCharacter
				and targetCharacter:FindFirstChild(
					"Head"
				)

			if not targetHead then
				return
			end

			local cameraPosition =
				camera.CFrame.Position

			local targetPosition =
				targetHead.Position

			camera.CFrame =
				CFrame.lookAt(
					cameraPosition,
					targetPosition
				)

			status.Text =
				"● AIMING " ..
				target.DisplayName
		end)
end

aimbotButton.MouseButton1Click:Connect(function()

	if aimbotEnabled then
		stopAimbot()
	else
		startAimbot()
	end
end)

--========================================================
-- MOBILE UP / DOWN
--========================================================

upButton.MouseButton1Down:Connect(function()
	upHeld = true
end)

upButton.MouseButton1Up:Connect(function()
	upHeld = false
end)

upButton.MouseLeave:Connect(function()
	upHeld = false
end)

downButton.MouseButton1Down:Connect(function()
	downHeld = true
end)

downButton.MouseButton1Up:Connect(function()
	downHeld = false
end)

downButton.MouseLeave:Connect(function()
	downHeld = false
end)

-- Touch support
upButton.TouchLongPress:Connect(function(_, state)

	if state == Enum.UserInputState.Begin then
		upHeld = true
	else
		upHeld = false
	end
end)

downButton.TouchLongPress:Connect(function(_, state)

	if state == Enum.UserInputState.Begin then
		downHeld = true
	else
		downHeld = false
	end
end)

--========================================================
-- INFO
--========================================================

local infoTicket = 0
local previousStatus

infoButton.MouseButton1Click:Connect(function()
    infoTicket = infoTicket + 1
    local ticket = infoTicket
    local message = "● INFORMACIÓN · IBISHUB"

    if status.Text ~= message then
        previousStatus = status.Text
    end

    status.Text = message

    task.delay(1.5, function()
        if ticket == infoTicket
            and status.Parent
            and status.Text == message then
            status.Text = previousStatus or "● READY"
        end
    end)
end)

--========================================================
-- HIDE
--========================================================

local hidden = false

hideButton.MouseButton1Click:Connect(function()

	hidden = not hidden

	for _, object in ipairs(main:GetChildren()) do

		if object ~= title
			and object ~= status
			and object ~= hideButton
			and object:IsA("GuiObject") then

			object.Visible =
				not hidden
		end
	end
main.Size = UDim2.fromOffset(250, hidden and 70 or 340)
title.Size = UDim2.new(1, hidden and -60 or -16, 0, 40)

if hidden then
    hideButton.Position = UDim2.fromOffset(206, 5)
    hideButton.Size = UDim2.fromOffset(36, 36)
    hideButton.Text = "+"
else
    hideButton.Position = UDim2.fromOffset(130, 204)
    hideButton.Size = UDim2.fromOffset(110, 36)
    hideButton.Text = "-"
end
end)

--========================================================
-- DRAG
--========================================================

do
    local pointer, origin, start
    local links = {}

    local function limit(pos)
        local area = gui.AbsoluteSize
        local size = main.AbsoluteSize
        if area.X <= 0 or area.Y <= 0 then return end

        main.Position = UDim2.fromOffset(
            math.clamp(pos.X, 0, math.max(0, area.X - size.X)),
            math.clamp(pos.Y, 0, math.max(0, area.Y - size.Y))
        )
    end

    local function cancel()
        pointer = nil
    end

    title.InputBegan:Connect(function(i)
        if pointer then return end
        local kind = i.UserInputType

        if kind == Enum.UserInputType.MouseButton1
            or kind == Enum.UserInputType.Touch then
            pointer = i
            origin = i.Position
            start = main.AbsolutePosition - gui.AbsolutePosition
        end
    end)

    links[1] = UIS.InputChanged:Connect(function(i)
        if not pointer or not gui.Parent then return end

        local mouse = pointer.UserInputType == Enum.UserInputType.MouseButton1

        if i == pointer or (mouse and i.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = i.Position - origin
            limit(start + Vector2.new(delta.X, delta.Y))
        end
    end)

    links[2] = UIS.InputEnded:Connect(function(i)
        if not pointer then return end

        local mouse = Enum.UserInputType.MouseButton1

        if i == pointer or (pointer.UserInputType == mouse and i.UserInputType == mouse) then
            cancel()
        end
    end)

    links[3] = UIS.WindowFocusReleased:Connect(cancel)

    local function resize()
        cancel()
        limit(main.AbsolutePosition - gui.AbsolutePosition)
    end

    main:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)

    gui.Destroying:Connect(function()
        cancel()

        for _, link in ipairs(links) do
            link:Disconnect()
        end
    end)
end

--========================================================
-- ⭐ RESPAWN RESTORE
--========================================================

listenHub(player.CharacterAdded, function(character)

	local humanoid =
		character:WaitForChild(
			"Humanoid",
			10
		)

	local root =
		character:WaitForChild(
			"HumanoidRootPart",
			10
		)

	if not humanoid or not root then
		return
	end

	task.wait(0.5)

	-- Restore Fly
	if flying then

		humanoid.PlatformStand = true

		flyButton.Text =
			"FLY ON"

		if not flyConnection then
			startFly()
		end
	end

	-- Restore Follow
	if following then

		followButton.Text =
			"RAGE ON"

		if not followConnection then
			startFollowing()
		end
	end

	-- Restore Infinite Jump
	if infiniteJump then

		jumpButton.Text =
			"INF JUMP ON"
	end

	-- Restore ESP
	if espEnabled then

		espButton.Text =
			"ESP ON"

		task.wait(0.2)

		updateESP()
	end

	-- Restore Aimbot
	if aimbotEnabled then

		aimbotButton.Text =
			"AIMBOT ON"

		if not aimbotConnection then
			startAimbot()
		end
	end

	status.Text =
		"● SETTINGS RESTORED"

	task.delay(1.5, function()

		if status.Parent and status.Text == "● SETTINGS RESTORED" then

			if aimbotEnabled then
				status.Text = "● AIMBOT READY"

			elseif following then
				status.Text = "● FOLLOW READY"

			elseif flying then
				status.Text = "● FLY READY"

			else
				status.Text = "● IBISHUB V5.9.1 READY"
			end
		end
	end)
end)

--========================================================
-- INITIAL READY
--========================================================

status.Text =
	"● IBISHUB V5.9.1"

--========================================================
-- FINAL CLEANUP
--========================================================

gui.Destroying:Connect(function()
    local wasFlying = flying

    flying, following, aimbotEnabled = false, false, false
    infiniteJump, espEnabled = false, false
    upHeld, downHeld = false, false

    if flyConnection then
        flyConnection:Disconnect()
    end

    if followConnection then
        followConnection:Disconnect()
    end

    if aimbotConnection then
        aimbotConnection:Disconnect()
    end

    flyConnection = nil
    followConnection = nil
    aimbotConnection = nil

    removeESP()

    if wasFlying then
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")

        if humanoid then
            humanoid.PlatformStand = false
        end
    end
end)
