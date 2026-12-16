--[[
    Roblox Fly Script (mobile / touch)
    ----------------------------------
    - Nút FLY: chạm để bật/tắt, giữ và kéo để di chuyển trên màn hình.
    - Nút ▲ / ▼: giữ để bay lên / hạ xuống (hiện khi đang bật Fly).
    - Di chuyển ngang: dùng cần gạt cảm ứng (joystick) mặc định của game
      thông qua Humanoid.MoveDirection, hướng theo camera.
    - Xoay camera: vuốt màn hình như bình thường.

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
local FLY_SPEED = 60

local flying = false
local character = nil
local hrp = nil
local humanoid = nil
local bodyVelocity = nil
local bodyGyro = nil
local prevAutoRotate = true
local upHeld = false
local downHeld = false

------------------------------------------------------------------------
-- Giao diện cảm ứng
------------------------------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FlyGui"
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 10
screenGui.Parent = PlayerGui

local function createButton(name, text, size, position, anchorPoint, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.fromOffset(size, size)
    button.Position = position
    button.AnchorPoint = anchorPoint
    button.BackgroundColor3 = color
    button.BackgroundTransparency = 0.15
    button.AutoButtonColor = false
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.TextScaled = true
    button.Font = Enum.Font.GothamBold
    button.Parent = screenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = button

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 2
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Transparency = 0.55
    stroke.Parent = button

    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0.22, 0)
    padding.PaddingBottom = UDim.new(0.22, 0)
    padding.PaddingLeft = UDim.new(0.22, 0)
    padding.PaddingRight = UDim.new(0.22, 0)
    padding.Parent = button

    return button
end

-- Nút bật/tắt Fly (kéo thả được)
local toggleButton = createButton(
    "ToggleFlyButton",
    "FLY",
    72,
    UDim2.new(0, 24, 0.45, 0),
    Vector2.new(0, 0),
    Color3.fromRGB(52, 73, 94)
)

-- Nút bay lên / hạ xuống
local upButton = createButton(
    "FlyUpButton",
    "▲",
    64,
    UDim2.new(1, -84, 0.58, 0),
    Vector2.new(0.5, 0.5),
    Color3.fromRGB(41, 128, 185)
)
local downButton = createButton(
    "FlyDownButton",
    "▼",
    64,
    UDim2.new(1, -84, 0.58, 78),
    Vector2.new(0.5, 0.5),
    Color3.fromRGB(41, 128, 185)
)

upButton.Visible = false
downButton.Visible = false

------------------------------------------------------------------------
-- Logic Fly
------------------------------------------------------------------------
local function refreshUI()
    if flying then
        toggleButton.Text = "ON"
        toggleButton.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
        upButton.Visible = true
        downButton.Visible = true
    else
        toggleButton.Text = "FLY"
        toggleButton.BackgroundColor3 = Color3.fromRGB(52, 73, 94)
        upButton.Visible = false
        downButton.Visible = false
    end
end

local function cleanup()
    flying = false
    upHeld = false
    downHeld = false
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
-- Kéo thả nút FLY + nhấn giữ nút lên/xuống
------------------------------------------------------------------------
local activeDrag = nil       -- InputObject (touch) hoặc true (mouse)
local dragStartPointer = Vector2.zero
local dragStartPos = Vector2.zero
local dragMoved = false

local upInput = nil
local downInput = nil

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

local function pressBegin(setHeld)
    return function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            setHeld(input)
        end
    end
end

upButton.InputBegan:Connect(pressBegin(function(input)
    if flying then
        upHeld = true
        upInput = input
    end
end))
downButton.InputBegan:Connect(pressBegin(function(input)
    if flying then
        downHeld = true
        downInput = input
    end
end))

UserInputService.InputChanged:Connect(function(input)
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

    if upInput ~= nil and input == upInput then
        upHeld = false
        upInput = nil
    end
    if downInput ~= nil and input == downInput then
        downHeld = false
        downInput = nil
    end
end)

------------------------------------------------------------------------
-- Vòng lặp bay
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

    -- Di chuyển ngang theo cần gạt cảm ứng (MoveDirection, đã tính theo hướng camera)
    local move = Vector3.zero
    local stickDir = humanoid.MoveDirection
    if stickDir.Magnitude > 0 then
        move = Vector3.new(stickDir.X, 0, stickDir.Z) * FLY_SPEED
    end

    -- Lên / xuống bằng nút cảm ứng
    if upHeld and not downHeld then
        move += Vector3.yAxis * FLY_SPEED
    elseif downHeld and not upHeld then
        move -= Vector3.yAxis * FLY_SPEED
    end

    local speed = FLY_SPEED
    if move.Magnitude > speed then
        move = move.Unit * speed
    end

    bodyVelocity.Velocity = move
    bodyGyro.CFrame = Camera.CFrame
end)

-- Dọn dẹp khi thoát
LocalPlayer.AncestryChanged:Connect(function(_, parent)
    if not parent then
        cleanup()
    end
end)
