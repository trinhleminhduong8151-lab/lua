--[[
    Roblox Fly Script (mobile / touch)
    ----------------------------------
    - Nút FLY: chạm để bật/tắt, giữ và kéo để di chuyển trên màn hình.
    - Di chuyển: dùng cần gạt cảm ứng (joystick) mặc định của game
      thông qua Humanoid.MoveDirection, hướng theo camera.
    - Nút UI: mở/đóng bảng cài đặt.
    - Trong bảng cài đặt:
        + Thanh điều chỉnh tốc độ bay (10 - 200).
        + Bật/tắt Noclip (xuyên tường).

    Cách dùng:
      - Executor: dán và chạy như LocalScript.
      - Game của bạn: đặt trong StarterPlayer > StarterPlayerScripts (LocalScript).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

-- Cấu hình
local MIN_SPEED = 10
local MAX_SPEED = 200
local FLY_SPEED = 60

local flying = false
local character = nil
local hrp = nil
local humanoid = nil
local bodyVelocity = nil
local bodyGyro = nil
local prevAutoRotate = true

local noclipEnabled = false
local noclipSaved = {}

------------------------------------------------------------------------
-- Giao diện cảm ứng
------------------------------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FlyGui"
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 10
screenGui.Parent = PlayerGui

local function addCorner(parent, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = radius
    corner.Parent = parent
    return corner
end

local function addStroke(parent, transparency)
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 2
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Transparency = transparency
    stroke.Parent = parent
    return stroke
end

local function applyCircleStyle(button)
    button.BackgroundTransparency = 0.15
    button.AutoButtonColor = false
    button.BorderSizePixel = 0
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.TextScaled = true
    button.Font = Enum.Font.GothamBold
    addCorner(button, UDim.new(1, 0))
    addStroke(button, 0.55)

    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0.22, 0)
    padding.PaddingBottom = UDim.new(0.22, 0)
    padding.PaddingLeft = UDim.new(0.22, 0)
    padding.PaddingRight = UDim.new(0.22, 0)
    padding.Parent = button
end

local function createCircleButton(parent, name, text, size, position, anchorPoint, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.fromOffset(size, size)
    button.Position = position
    button.AnchorPoint = anchorPoint
    button.BackgroundColor3 = color
    button.Text = text
    button.Parent = parent
    applyCircleStyle(button)
    return button
end

-- Nút bật/tắt Fly (kéo thả được)
local toggleButton = createCircleButton(
    screenGui,
    "ToggleFlyButton",
    "FLY",
    72,
    UDim2.new(0, 24, 0.45, 0),
    Vector2.new(0, 0),
    Color3.fromRGB(52, 73, 94)
)

-- Nút mở/đóng bảng cài đặt UI
local settingsButton = createCircleButton(
    screenGui,
    "ToggleSettingsButton",
    "UI",
    52,
    UDim2.new(0, 24, 0.45, -82),
    Vector2.new(0, 0),
    Color3.fromRGB(52, 73, 94)
)

------------------------------------------------------------------------
-- Bảng cài đặt (tốc độ + noclip)
------------------------------------------------------------------------
local panel = Instance.new("Frame")
panel.Name = "SettingsPanel"
panel.Size = UDim2.fromOffset(280, 212)
panel.Position = UDim2.new(0.5, -140, 0.5, -106)
panel.BackgroundColor3 = Color3.fromRGB(25, 30, 40)
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = screenGui
addCorner(panel, UDim.new(0, 14))
addStroke(panel, 0.7)

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.Size = UDim2.new(1, -64, 0, 36)
titleLabel.Position = UDim2.new(0, 16, 0, 8)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "CÀI ĐẶT"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Font = Enum.Font.SourceSansBold
titleLabel.TextSize = 20
titleLabel.Parent = panel

local closeButton = createCircleButton(
    panel,
    "CloseButton",
    "X",
    32,
    UDim2.new(1, -12, 0, 10),
    Vector2.new(1, 0),
    Color3.fromRGB(192, 57, 43)
)

-- Thanh điều chỉnh tốc độ
local speedLabel = Instance.new("TextLabel")
speedLabel.Name = "SpeedLabel"
speedLabel.Size = UDim2.new(1, -32, 0, 26)
speedLabel.Position = UDim2.new(0, 16, 0, 50)
speedLabel.BackgroundTransparency = 1
speedLabel.TextColor3 = Color3.fromRGB(230, 235, 245)
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.Font = Enum.Font.SourceSans
speedLabel.TextSize = 18
speedLabel.Text = "Tốc độ: " .. FLY_SPEED
speedLabel.Parent = panel

local sliderTrack = Instance.new("Frame")
sliderTrack.Name = "SpeedTrack"
sliderTrack.Size = UDim2.new(1, -40, 0, 12)
sliderTrack.Position = UDim2.new(0, 20, 0, 98)
sliderTrack.BackgroundColor3 = Color3.fromRGB(70, 80, 100)
sliderTrack.BorderSizePixel = 0
sliderTrack.Active = true
sliderTrack.Parent = panel
addCorner(sliderTrack, UDim.new(1, 0))

local sliderFill = Instance.new("Frame")
sliderFill.Name = "Fill"
sliderFill.Size = UDim2.new(0, 0, 1, 0)
sliderFill.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
sliderFill.BorderSizePixel = 0
sliderFill.Parent = sliderTrack
addCorner(sliderFill, UDim.new(1, 0))

local sliderKnob = Instance.new("Frame")
sliderKnob.Name = "Knob"
sliderKnob.Size = UDim2.fromOffset(28, 28)
sliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
sliderKnob.Position = UDim2.new(0, 0, 0.5, 0)
sliderKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
sliderKnob.BorderSizePixel = 0
sliderKnob.Active = true
sliderKnob.Parent = sliderTrack
addCorner(sliderKnob, UDim.new(1, 0))

-- Nút Noclip
local noclipButton = Instance.new("TextButton")
noclipButton.Name = "NoclipButton"
noclipButton.Size = UDim2.new(1, -32, 0, 46)
noclipButton.Position = UDim2.new(0, 16, 0, 142)
noclipButton.BackgroundColor3 = Color3.fromRGB(60, 70, 90)
noclipButton.AutoButtonColor = false
noclipButton.BorderSizePixel = 0
noclipButton.Text = "NOCLIP: TẮT"
noclipButton.TextColor3 = Color3.fromRGB(255, 255, 255)
noclipButton.Font = Enum.Font.SourceSansBold
noclipButton.TextSize = 18
noclipButton.Parent = panel
addCorner(noclipButton, UDim.new(0, 10))

local function setPanelVisible(visible)
    panel.Visible = visible
    if visible then
        settingsButton.BackgroundColor3 = Color3.fromRGB(41, 128, 185)
    else
        settingsButton.BackgroundColor3 = Color3.fromRGB(52, 73, 94)
    end
end

settingsButton.Activated:Connect(function()
    setPanelVisible(not panel.Visible)
end)
closeButton.Activated:Connect(function()
    setPanelVisible(false)
end)

-- Kéo thanh tốc độ
local activeSlider = nil -- InputObject (touch) hoặc true (mouse)

local function updateSliderVisual()
    local alpha = (FLY_SPEED - MIN_SPEED) / (MAX_SPEED - MIN_SPEED)
    sliderFill.Size = UDim2.new(alpha, 0, 1, 0)
    sliderKnob.Position = UDim2.new(alpha, 0, 0.5, 0)
    speedLabel.Text = string.format("Tốc độ: %d", FLY_SPEED)
end

local function setSpeedFromPointer(x)
    local trackX = sliderTrack.AbsolutePosition.X
    local trackWidth = sliderTrack.AbsoluteSize.X
    if trackWidth <= 0 then return end
    local alpha = math.clamp((x - trackX) / trackWidth, 0, 1)
    FLY_SPEED = math.floor(MIN_SPEED + alpha * (MAX_SPEED - MIN_SPEED) + 0.5)
    updateSliderVisual()
end

local function beginSlider(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        activeSlider = input
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
        activeSlider = true
    else
        return
    end
    setSpeedFromPointer(input.Position.X)
end

sliderTrack.InputBegan:Connect(beginSlider)
sliderKnob.InputBegan:Connect(beginSlider)
updateSliderVisual()

------------------------------------------------------------------------
-- Logic Noclip
------------------------------------------------------------------------
local function applyNoclipToCharacter(char)
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            if noclipSaved[part] == nil then
                noclipSaved[part] = part.CanCollide
            end
            part.CanCollide = false
        end
    end
end

local function restoreNoclip()
    for part, original in pairs(noclipSaved) do
        if part and part.Parent then
            part.CanCollide = original
        end
    end
    table.clear(noclipSaved)
end

local function refreshNoclipUI()
    if noclipEnabled then
        noclipButton.Text = "NOCLIP: BẬT"
        noclipButton.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
    else
        noclipButton.Text = "NOCLIP: TẮT"
        noclipButton.BackgroundColor3 = Color3.fromRGB(60, 70, 90)
    end
end

local function setNoclip(enabled)
    if noclipEnabled == enabled then return end
    noclipEnabled = enabled
    if noclipEnabled then
        applyNoclipToCharacter(character)
    else
        restoreNoclip()
    end
    refreshNoclipUI()
end

noclipButton.Activated:Connect(function()
    setNoclip(not noclipEnabled)
end)

------------------------------------------------------------------------
-- Logic Fly
------------------------------------------------------------------------
local function refreshUI()
    if flying then
        toggleButton.Text = "ON"
        toggleButton.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
    else
        toggleButton.Text = "FLY"
        toggleButton.BackgroundColor3 = Color3.fromRGB(52, 73, 94)
    end
end

local function cleanup()
    flying = false
    if bodyVelocity then
        bodyVelocity:Destroy()
        bodyVelocity = nil
    end
    if bodyGyro then
        bodyGyro:Destroy()
        bodyGyro = nil
    end
    if humanoid and humanoid.Parent then
        humanoid.PlatformStand = false
        humanoid.AutoRotate = prevAutoRotate
    end
    refreshUI()
end

local function setupCharacter(char)
    cleanup()
    character = char
    hrp = char:WaitForChild("HumanoidRootPart", 10)
    humanoid = char:WaitForChild("Humanoid", 10)

    if noclipEnabled then
        applyNoclipToCharacter(char)
    end

    if humanoid then
        humanoid.Died:Connect(function()
            if character == char then
                cleanup()
            end
        end)
    end
end

local function enableFly()
    if flying then return end
    if not character or not character.Parent then return end
    if not hrp or not hrp.Parent then return end
    if not humanoid or humanoid.Health <= 0 then return end

    flying = true
    prevAutoRotate = humanoid.AutoRotate
    humanoid.AutoRotate = false
    humanoid.PlatformStand = true

    bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.Name = "FlyVelocity"
    bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bodyVelocity.Velocity = Vector3.zero
    bodyVelocity.P = 1250
    bodyVelocity.Parent = hrp

    bodyGyro = Instance.new("BodyGyro")
    bodyGyro.Name = "FlyGyro"
    bodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    bodyGyro.P = 10000
    bodyGyro.D = 500
    bodyGyro.CFrame = hrp.CFrame
    bodyGyro.Parent = hrp

    refreshUI()
end

local function disableFly()
    if not flying then return end
    cleanup()
end

local function toggleFly()
    if flying then
        disableFly()
    else
        enableFly()
    end
end

------------------------------------------------------------------------
-- Kéo thả nút FLY + thả thanh tốc độ
------------------------------------------------------------------------
local activeDrag = nil       -- InputObject (touch) hoặc true (mouse)
local dragStartPointer = Vector2.zero
local dragStartPos = Vector2.zero
local dragMoved = false

toggleButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        activeDrag = input
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
        activeDrag = true
    else
        return
    end
    dragStartPointer = Vector2.new(input.Position.X, input.Position.Y)
    dragStartPos = toggleButton.AbsolutePosition
    dragMoved = false
end)

UserInputService.InputChanged:Connect(function(input)
    -- Kéo thanh tốc độ
    if activeSlider ~= nil then
        local sliderActive = false
        if activeSlider == true then
            sliderActive = input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.MouseButton1
        else
            sliderActive = input == activeSlider
        end
        if sliderActive then
            setSpeedFromPointer(input.Position.X)
        end
    end

    -- Kéo nút FLY
    if activeDrag == nil then return end

    if activeDrag == true then
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return
        end
    elseif input ~= activeDrag then
        return
    end

    local pointer = Vector2.new(input.Position.X, input.Position.Y)
    local delta = pointer - dragStartPointer
    if delta.Magnitude > 8 then
        dragMoved = true
    end

    local newPos = dragStartPos + delta
    local viewport = Camera.ViewportSize
    local size = toggleButton.AbsoluteSize
    newPos = Vector2.new(
        math.clamp(newPos.X, 0, math.max(0, viewport.X - size.X)),
        math.clamp(newPos.Y, 0, math.max(0, viewport.Y - size.Y))
    )
    toggleButton.Position = UDim2.fromOffset(newPos.X, newPos.Y)
end)

UserInputService.InputEnded:Connect(function(input)
    -- Kết thúc kéo thanh tốc độ
    if activeSlider ~= nil then
        local sliderEnded = false
        if activeSlider == true then
            sliderEnded = input.UserInputType == Enum.UserInputType.MouseButton1
        else
            sliderEnded = input == activeSlider
        end
        if sliderEnded then
            activeSlider = nil
        end
    end

    -- Kết thúc kéo nút FLY
    if activeDrag ~= nil then
        local dragEnded = false
        if activeDrag == true then
            dragEnded = input.UserInputType == Enum.UserInputType.MouseButton1
        else
            dragEnded = input == activeDrag
        end
        if dragEnded then
            local wasMoved = dragMoved
            activeDrag = nil
            if not wasMoved then
                toggleFly()
            end
        end
    end
end)

------------------------------------------------------------------------
-- Vòng lặp bay + noclip
------------------------------------------------------------------------
if LocalPlayer.Character then
    setupCharacter(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(setupCharacter)

RunService.Heartbeat:Connect(function()
    -- Giữ noclip luôn bật kể cả khi có bộ phận mới được thêm vào nhân vật
    if noclipEnabled and character and character.Parent then
        applyNoclipToCharacter(character)
    end

    if not flying then return end

    if not character or not character.Parent or not hrp or not hrp.Parent
        or not humanoid or humanoid.Health <= 0 then
        cleanup()
        return
    end

    if not bodyVelocity or not bodyGyro then
        cleanup()
        return
    end

    -- Di chuyển theo cần gạt cảm ứng (MoveDirection, đã tính theo hướng camera)
    local stickDir = humanoid.MoveDirection
    local move = Vector3.new(stickDir.X, 0, stickDir.Z)
    if move.Magnitude > 1 then
        move = move.Unit
    end
    bodyVelocity.Velocity = move * FLY_SPEED
    bodyGyro.CFrame = Camera.CFrame
end)

-- Dọn dẹp khi thoát
LocalPlayer.AncestryChanged:Connect(function(_, parent)
    if not parent then
        cleanup()
        restoreNoclip()
    end
end)
