--[[
    Roblox Fly Script (mobile / touch)
    ----------------------------------
    - Nút FLY: chạm để bật/tắt, giữ và kéo để di chuyển trên màn hình.
    - Bay: dùng cần gạt cảm ứng mặc định của game (PlayerModule controls).
      + Gạt tới/lui: bay theo hướng camera (ngước lên thì bay lên, cúi xuống thì bay xuống).
      + Gạt trái/phải: bay ngang theo hướng camera.
      + Có dự phòng dùng Humanoid.MoveDirection nếu game không có PlayerModule.
    - Nút UI: mở/đóng bảng cài đặt.
    - Trong bảng cài đặt:
      + Thanh điều chỉnh tốc độ bay (10 - 200).
      + Nút bật/tắt Noclip (xuyên tường).
      + Nút bật/tắt hiển thị nút FLY.

    Cách dùng:
      - Executor: dán và chạy như LocalScript.
      - Game của bạn: đặt trong StarterPlayer > StarterPlayerScripts (LocalScript).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Luôn dùng camera hiện tại (game có thể thay workspace.CurrentCamera)
local Camera = workspace.CurrentCamera
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = workspace.CurrentCamera
end)

local function getCamera()
    local cam = workspace.CurrentCamera
    if cam then
        Camera = cam
    end
    return Camera
end

-- Lấy PlayerModule controls của game (đọc cần gạt ngay cả khi PlatformStand)
local cachedControls = nil

local function getControls()
    if cachedControls then
        return cachedControls
    end

    local playerScripts = LocalPlayer:FindFirstChild("PlayerScripts")
    if not playerScripts then return nil end

    local playerModule = playerScripts:FindFirstChild("PlayerModule")
    if not playerModule then return nil end

    local ok, result = pcall(require, playerModule)
    if not ok or not result then return nil end

    local ok2, controls = pcall(function()
        return result:GetControls()
    end)
    if ok2 and controls then
        cachedControls = controls
        return controls
    end
    return nil
end

local function readJoystickVector()
    local controls = getControls()
    if not controls then return nil end

    local ok, v = pcall(function()
        return controls:GetMoveVector()
    end)
    if ok and typeof(v) == "Vector3" then
        return v
    end
    return nil
end

-- Cấu hình
local MIN_SPEED = 10
local MAX_SPEED = 200
local FLY_SPEED = 60

-- Trạng thái Fly
local flying = false
local character = nil
local hrp = nil
local humanoid = nil
local bodyVelocity = nil
local bodyGyro = nil
local prevAutoRotate = true

-- Trạng thái Noclip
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

local function createBoxButton(parent, name, text, position, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.new(1, -32, 0, 44)
    button.Position = position
    button.BackgroundColor3 = color
    button.AutoButtonColor = false
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.Font = Enum.Font.SourceSansBold
    button.TextSize = 18
    button.Parent = parent
    addCorner(button, UDim.new(0, 10))
    return button
end

-- Xử lý chạm/nhấn cho nút (cảm ứng + chuột, không phụ thuộc Activated)
local activeTaps = {}

local function bindTap(button, callback)
    button.InputBegan:Connect(function(input)
        local key
        if input.UserInputType == Enum.UserInputType.Touch then
            key = input
        elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
            key = "Mouse"
        else
            return
        end
        activeTaps[key] = {
            callback = callback,
            startPos = Vector2.new(input.Position.X, input.Position.Y),
            moved = false,
        }
    end)
end

UserInputService.InputChanged:Connect(function(input)
    local key
    if input.UserInputType == Enum.UserInputType.Touch then
        key = input
    elseif input.UserInputType == Enum.UserInputType.MouseMovement then
        key = "Mouse"
    else
        return
    end
    local tap = activeTaps[key]
    if not tap then return end
    local pos = Vector2.new(input.Position.X, input.Position.Y)
    if (pos - tap.startPos).Magnitude > 10 then
        tap.moved = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    local key
    if input.UserInputType == Enum.UserInputType.Touch then
        key = input
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
        key = "Mouse"
    else
        return
    end
    local tap = activeTaps[key]
    if not tap then return end
    activeTaps[key] = nil
    if not tap.moved then
        tap.callback()
    end
end)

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

-- Nút mở/đóng UI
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
-- Bảng cài đặt UI
------------------------------------------------------------------------
local panel = Instance.new("Frame")
panel.Name = "SettingsPanel"
panel.Size = UDim2.fromOffset(280, 248)
panel.Position = UDim2.new(0.5, -140, 0.5, -124)
panel.BackgroundColor3 = Color3.fromRGB(25, 30, 40)
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Active = true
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

-- Nút bật/tắt Noclip
local noclipButton = createBoxButton(
    panel,
    "NoclipButton",
    "NOCLIP: TẮT",
    UDim2.new(0, 16, 0, 126),
    Color3.fromRGB(60, 70, 90)
)

-- Nút bật/tắt hiển thị nút FLY
local flyVisibleButton = createBoxButton(
    panel,
    "FlyVisibleButton",
    "HIỆN NÚT FLY: BẬT",
    UDim2.new(0, 16, 0, 180),
    Color3.fromRGB(46, 204, 113)
)

local activeSlider = nil -- InputObject (touch) hoặc "Mouse"

local function setPanelVisible(visible)
    panel.Visible = visible
    if not visible then
        activeSlider = nil
    end
    if visible then
        settingsButton.BackgroundColor3 = Color3.fromRGB(41, 128, 185)
    else
        settingsButton.BackgroundColor3 = Color3.fromRGB(52, 73, 94)
    end
end

bindTap(settingsButton, function()
    setPanelVisible(not panel.Visible)
end)
bindTap(closeButton, function()
    setPanelVisible(false)
end)

------------------------------------------------------------------------
-- Thanh điều chỉnh tốc độ
------------------------------------------------------------------------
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
        activeSlider = "Mouse"
    else
        return
    end
    setSpeedFromPointer(input.Position.X)
end

sliderTrack.InputBegan:Connect(beginSlider)
sliderKnob.InputBegan:Connect(beginSlider)
updateSliderVisual()

UserInputService.InputChanged:Connect(function(input)
    if activeSlider == nil then return end
    if activeSlider == "Mouse" then
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return
        end
    elseif input ~= activeSlider then
        return
    end
    setSpeedFromPointer(input.Position.X)
end)

UserInputService.InputEnded:Connect(function(input)
    if activeSlider == nil then return end
    if activeSlider == "Mouse" then
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            activeSlider = nil
        end
    elseif input == activeSlider then
        activeSlider = nil
    end
end)

------------------------------------------------------------------------
-- Noclip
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

bindTap(noclipButton, function()
    setNoclip(not noclipEnabled)
end)

-- Ép noclip ngay trước bước vật lý để không bị va chạm
RunService.Stepped:Connect(function()
    if noclipEnabled and character and character.Parent then
        applyNoclipToCharacter(character)
    end
end)

------------------------------------------------------------------------
-- Bật/tắt hiển thị nút FLY
------------------------------------------------------------------------
local flyButtonVisible = true

local function refreshFlyVisibleUI()
    if flyButtonVisible then
        flyVisibleButton.Text = "HIỆN NÚT FLY: BẬT"
        flyVisibleButton.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
    else
        flyVisibleButton.Text = "HIỆN NÚT FLY: TẮT"
        flyVisibleButton.BackgroundColor3 = Color3.fromRGB(60, 70, 90)
    end
end

bindTap(flyVisibleButton, function()
    flyButtonVisible = not flyButtonVisible
    toggleButton.Visible = flyButtonVisible
    refreshFlyVisibleUI()
end)
refreshFlyVisibleUI()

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
    if character ~= char then
        restoreNoclip()
    end
    character = char

    local newHrp = char:WaitForChild("HumanoidRootPart", 10)
    if character ~= char then return end
    local newHumanoid = char:WaitForChild("Humanoid", 10)
    if character ~= char then return end
    hrp = newHrp
    humanoid = newHumanoid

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
-- Kéo thả nút FLY
------------------------------------------------------------------------
local activeDrag = nil -- InputObject (touch) hoặc "Mouse"
local dragStartPointer = Vector2.zero
local dragStartPos = Vector2.zero
local dragMoved = false

toggleButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        activeDrag = input
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
        activeDrag = "Mouse"
    else
        return
    end
    dragStartPointer = Vector2.new(input.Position.X, input.Position.Y)
    dragStartPos = toggleButton.AbsolutePosition
    dragMoved = false
end)

UserInputService.InputChanged:Connect(function(input)
    if activeDrag == nil then return end

    if activeDrag == "Mouse" then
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
    local cam = getCamera()
    local viewport = cam and cam.ViewportSize or Vector2.new(1920, 1080)
    local size = toggleButton.AbsoluteSize
    newPos = Vector2.new(
        math.clamp(newPos.X, 0, math.max(0, viewport.X - size.X)),
        math.clamp(newPos.Y, 0, math.max(0, viewport.Y - size.Y))
    )
    toggleButton.Position = UDim2.fromOffset(newPos.X, newPos.Y)
end)

UserInputService.InputEnded:Connect(function(input)
    if activeDrag == nil then return end

    local dragEnded = false
    if activeDrag == "Mouse" then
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
end)

------------------------------------------------------------------------
-- Lấy hướng di chuyển từ cần gạt (ưu tiên PlayerModule controls)
------------------------------------------------------------------------
local function getMoveAmounts(cam, camRight)
    -- PlayerModule trả Vector3: X = trái/phải, -Z = tiến, +Z = lùi
    local v = readJoystickVector()
    if v then
        local rightAmount = math.clamp(v.X, -1, 1)
        local forwardAmount = math.clamp(-v.Z, -1, 1)
        return rightAmount, forwardAmount
    end

    -- Dự phòng: Humanoid.MoveDirection (hướng ngang trong không gian thế giới)
    if humanoid then
        local stickDir = humanoid.MoveDirection
        if stickDir.Magnitude > 0.001 then
            local camCFrame = cam.CFrame
            local flatForward = Vector3.new(camCFrame.LookVector.X, 0, camCFrame.LookVector.Z)
            if flatForward.Magnitude > 0.001 then
                flatForward = flatForward.Unit
            else
                -- Camera gần như nhìn thẳng đứng: lấy hướng từ UpVector
                local camUp = camCFrame.UpVector
                flatForward = Vector3.new(camUp.X, 0, camUp.Z)
                if flatForward.Magnitude > 0.001 then
                    flatForward = flatForward.Unit
                else
                    return 0, 0
                end
            end

            local rightAmount = stickDir:Dot(camRight)
            local forwardAmount = stickDir:Dot(flatForward)
            return rightAmount, forwardAmount
        end
    end

    return 0, 0
end

------------------------------------------------------------------------
-- Khởi tạo nhân vật + vòng lặp bay
------------------------------------------------------------------------
if LocalPlayer.Character then
    setupCharacter(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(setupCharacter)

RunService.Heartbeat:Connect(function()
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

    local cam = getCamera()
    if not cam then return end

    local camCFrame = cam.CFrame
    local camLook = camCFrame.LookVector

    -- Vector phải của camera trên mặt phẳng ngang
    local camRight = Vector3.new(camCFrame.RightVector.X, 0, camCFrame.RightVector.Z)
    if camRight.Magnitude > 0.001 then
        camRight = camRight.Unit
    end

    local rightAmount, forwardAmount = getMoveAmounts(cam, camRight)

    -- Tiến/lùi bay theo đúng LookVector của camera (gồm cả lên/xuống)
    -- Trái/phải bay ngang theo camRight
    local move = camRight * rightAmount + camLook * forwardAmount
    if move.Magnitude > 1 then
        move = move.Unit
    end

    bodyVelocity.Velocity = move * FLY_SPEED
    bodyGyro.CFrame = camCFrame
end)

-- Dọn dẹp khi thoát
LocalPlayer.AncestryChanged:Connect(function(_, parent)
    if not parent then
        cleanup()
        restoreNoclip()
    end
end)
