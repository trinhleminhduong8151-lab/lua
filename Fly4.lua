--[[
    NOCLIP CHO GAME CỦA BẠN (có phân quyền phía server)
    ===================================================
    Đây là tính năng noclip HỢP LỆ cho game do bạn sở hữu:
    chỉ người có quyền (UserId / chủ game / group / Studio) mới bật được.
    Không phải công cụ bypass anti-cheat của game khác.

    CÁCH CÀI ĐẶT
    -------------
    1) PHẦN 1 (SERVER):
       - Mở Roblox Studio > ServerScriptService.
       - Tạo Script mới, đặt tên "NoclipServer".
       - Copy toàn bộ phần 1 dán vào.

    2) PHẦN 2 (CLIENT):
       - Mở StarterPlayer > StarterPlayerScripts.
       - Tạo LocalScript mới, đặt tên "NoclipClient".
       - Copy toàn bộ phần 2 dán vào.

    3) PHÂN QUYỀN:
       - Sửa CONFIG.AllowedUserIds ở phần 1, ví dụ: [123456789] = true.
       - Chủ game (CreatorId) tự động được phép.
       - Trong Studio, AllowStudio = true giúp test ngay.

    4) CÁCH DÙNG:
       - Chạm nút NOCLIP trên màn hình (kéo được) hoặc bấm phím N trên PC.

    GHI CHÚ QUAN TRỌNG
    ------------------
    - Roblox luôn cho client quyền mô phỏng nhân vật của chính nó, nên
      không thể chặn 100% noclip phía client. Server chỉ có thể:
        + Giới hạn ai được bật qua RemoteEvent (code này làm việc đó).
        + Phát hiện và khôi phục CanCollide trái phép (bật EnableAntiNoclip).
    - Nếu game của bạn có hệ thống ragdoll / xuyên tường hợp lệ, hãy để
      EnableAntiNoclip = false hoặc bổ sung điều kiện trong vòng lặp kiểm tra.
]]

--======================================================================
-- PHẦN 1/2 — SERVER
-- Dán vào: ServerScriptService > Script (NoclipServer)
--======================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CONFIG = {
    -- Danh sách UserId được phép dùng noclip
    AllowedUserIds = {
        -- [123456789] = true,
    },

    AllowGameCreator = true,   -- chủ sở hữu game luôn được phép
    AllowStudio = true,        -- cho phép test trong Roblox Studio

    AllowedGroupId = 0,        -- > 0 nếu muốn cho phép theo group
    MinGroupRank = 250,        -- rank tối thiểu trong group đó

    ToggleCooldown = 0.4,      -- giây tối thiểu giữa 2 lần bật/tắt
    MaxTogglesPerMinute = 20,  -- chống spam remote

    EnableAntiNoclip = false,  -- bật kiểm tra noclip trái phép (xem ghi chú)
    RestoreUnauthorizedNoclip = true,

    LogPrefix = "[Noclip]",
}

local function ensureRemote(name, className)
    local existing = ReplicatedStorage:FindFirstChild(name)
    if existing and existing:IsA(className) then
        return existing
    end
    if existing then
        existing:Destroy()
    end
    local remote = Instance.new(className)
    remote.Name = name
    remote.Parent = ReplicatedStorage
    return remote
end

local toggleRemote = ensureRemote("NoclipToggle", "RemoteEvent")
local permissionRemote = ensureRemote("NoclipPermission", "RemoteFunction")

local function isAuthorized(player)
    if CONFIG.AllowedUserIds[player.UserId] then
        return true
    end

    if CONFIG.AllowStudio and RunService:IsStudio() then
        return true
    end

    if CONFIG.AllowGameCreator then
        if game.CreatorType == Enum.CreatorType.User then
            if player.UserId == game.CreatorId then
                return true
            end
        elseif game.CreatorType == Enum.CreatorType.Group then
            local ok, rank = pcall(function()
                return player:GetRankInGroup(game.CreatorId)
            end)
            if ok and rank >= 255 then
                return true
            end
        end
    end

    if CONFIG.AllowedGroupId > 0 then
        local ok, rank = pcall(function()
            return player:GetRankInGroup(CONFIG.AllowedGroupId)
        end)
        if ok and rank >= CONFIG.MinGroupRank then
            return true
        end
    end

    return false
end

-- Chống spam bật/tắt
local lastToggleAt = {}
local toggleHistory = {}

local function canToggle(player)
    local now = os.clock()

    local last = lastToggleAt[player]
    if last and now - last < CONFIG.ToggleCooldown then
        return false
    end

    local history = toggleHistory[player]
    if not history then
        history = {}
        toggleHistory[player] = history
    end

    while #history > 0 and now - history[1] > 60 do
        table.remove(history, 1)
    end

    if #history >= CONFIG.MaxTogglesPerMinute then
        return false
    end

    lastToggleAt[player] = now
    table.insert(history, now)
    return true
end

-- Trạng thái noclip phía server (chỉ để phân quyền + đồng bộ)
local noclipState = {}

local function getState(player)
    return noclipState[player] == true
end

local function broadcastState(player)
    toggleRemote:FireClient(player, getState(player))
end

-- Client hỏi quyền trước khi tạo UI
permissionRemote.OnServerInvoke = function(player)
    return isAuthorized(player)
end

-- Client yêu cầu bật/tắt
toggleRemote.OnServerEvent:Connect(function(player)
    if not isAuthorized(player) then
        warn(string.format(
            "%s Từ chối %s (%d): không có quyền",
            CONFIG.LogPrefix, player.Name, player.UserId
        ))
        broadcastState(player)
        return
    end

    if not canToggle(player) then
        broadcastState(player)
        return
    end

    noclipState[player] = not getState(player)

    print(string.format(
        "%s %s (%d) -> noclip %s",
        CONFIG.LogPrefix,
        player.Name,
        player.UserId,
        noclipState[player] and "BẬT" or "TẮT"
    ))

    broadcastState(player)
end)

-- Đồng bộ lại trạng thái mỗi khi hồi sinh
local function onCharacterAdded(player, character)
    task.defer(function()
        if player.Character ~= character then return end
        broadcastState(player)
    end)
end

local function onPlayerAdded(player)
    player.CharacterAdded:Connect(function(character)
        onCharacterAdded(player, character)
    end)
    if player.Character then
        onCharacterAdded(player, player.Character)
    end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
    onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player)
    noclipState[player] = nil
    lastToggleAt[player] = nil
    toggleHistory[player] = nil
end)

-- Tùy chọn: phát hiện noclip trái phép trên HumanoidRootPart
if CONFIG.EnableAntiNoclip then
    task.spawn(function()
        while true do
            task.wait(1)

            for _, player in ipairs(Players:GetPlayers()) do
                if not getState(player) then
                    local character = player.Character
                    if character and character.Parent then
                        local humanoid = character:FindFirstChildOfClass("Humanoid")
                        local hrp = character:FindFirstChild("HumanoidRootPart")

                        if humanoid and hrp and humanoid.Health > 0 then
                            local state = humanoid:GetState()

                            if state ~= Enum.HumanoidStateType.Dead
                                and state ~= Enum.HumanoidStateType.Physics
                                and hrp.CanCollide == false then

                                if CONFIG.RestoreUnauthorizedNoclip then
                                    hrp.CanCollide = true
                                end

                                warn(string.format(
                                    "%s Phát hiện noclip trái phép: %s (%d)",
                                    CONFIG.LogPrefix, player.Name, player.UserId
                                ))
                            end
                        end
                    end
                end
            end
        end
    end)
end

--======================================================================
-- PHẦN 2/2 — CLIENT
-- Dán vào: StarterPlayer > StarterPlayerScripts > LocalScript (NoclipClient)
--======================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local TOGGLE_KEY = Enum.KeyCode.N

local toggleRemote = ReplicatedStorage:WaitForChild("NoclipToggle", 15)
local permissionRemote = ReplicatedStorage:WaitForChild("NoclipPermission", 15)

if not toggleRemote or not permissionRemote then
    return
end

-- Chỉ tạo UI nếu server xác nhận có quyền
local ok, allowed = pcall(function()
    return permissionRemote:InvokeServer()
end)

if not ok or not allowed then
    return
end

------------------------------------------------------------------------
-- Giao diện
------------------------------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "NoclipGui"
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 10
screenGui.Parent = PlayerGui

local button = Instance.new("TextButton")
button.Name = "NoclipButton"
button.Size = UDim2.fromOffset(64, 64)
button.Position = UDim2.new(1, -88, 0.62, 0)
button.BackgroundColor3 = Color3.fromRGB(52, 73, 94)
button.BackgroundTransparency = 0.15
button.AutoButtonColor = false
button.BorderSizePixel = 0
button.Text = "NOCLIP"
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
padding.PaddingTop = UDim.new(0.24, 0)
padding.PaddingBottom = UDim.new(0.24, 0)
padding.PaddingLeft = UDim.new(0.24, 0)
padding.PaddingRight = UDim.new(0.24, 0)
padding.Parent = button

------------------------------------------------------------------------
-- Logic noclip
------------------------------------------------------------------------
local noclipOn = false
local saved = {}
local character = nil

local function applyNoclip(char)
    if not char then return end

    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            if saved[part] == nil then
                saved[part] = part.CanCollide
            end
            part.CanCollide = false
        end
    end
end

local function restoreNoclip()
    for part, original in pairs(saved) do
        if part and part.Parent then
            part.CanCollide = original
        end
    end
    table.clear(saved)
end

local function refreshButton()
    if noclipOn then
        button.Text = "ON"
        button.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
    else
        button.Text = "NOCLIP"
        button.BackgroundColor3 = Color3.fromRGB(52, 73, 94)
    end
end

local function setNoclipState(state)
    noclipOn = state == true

    if noclipOn then
        applyNoclip(character)
    else
        restoreNoclip()
    end

    refreshButton()
end

local function onCharacterAdded(char)
    restoreNoclip()
    character = char

    if noclipOn then
        applyNoclip(char)
    end
end

if LocalPlayer.Character then
    onCharacterAdded(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(onCharacterAdded)

-- Ép noclip liên tục để cả part mới thêm cũng xuyên được
RunService.Stepped:Connect(function()
    if noclipOn and character and character.Parent then
        applyNoclip(character)
    end
end)

-- Nhận trạng thái từ server (nguồn sự thật)
toggleRemote.OnClientEvent:Connect(function(state)
    setNoclipState(state)
end)

-- Phím tắt trên PC
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == TOGGLE_KEY then
        toggleRemote:FireServer()
    end
end)

------------------------------------------------------------------------
-- Kéo thả nút NOCLIP + chạm để bật/tắt
------------------------------------------------------------------------
local activeDrag = nil -- InputObject (touch) hoặc "Mouse"
local dragStartPointer = Vector2.zero
local dragStartPos = Vector2.zero
local dragMoved = false

button.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        activeDrag = input
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
        activeDrag = "Mouse"
    else
        return
    end

    dragStartPointer = Vector2.new(input.Position.X, input.Position.Y)
    dragStartPos = button.AbsolutePosition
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

    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1920, 1080)
    local size = button.AbsoluteSize
    local newPos = dragStartPos + delta

    newPos = Vector2.new(
        math.clamp(newPos.X, 0, math.max(0, viewport.X - size.X)),
        math.clamp(newPos.Y, 0, math.max(0, viewport.Y - size.Y))
    )

    button.Position = UDim2.fromOffset(newPos.X, newPos.Y)
end)

UserInputService.InputEnded:Connect(function(input)
    if activeDrag == nil then return end

    local dragEnded
    if activeDrag == "Mouse" then
        dragEnded = input.UserInputType == Enum.UserInputType.MouseButton1
    else
        dragEnded = input == activeDrag
    end

    if dragEnded then
        local wasMoved = dragMoved
        activeDrag = nil

        if not wasMoved then
            toggleRemote:FireServer()
        end
    end
end)
