-- The user's existing menu controller, stored for reference; UI remains in Studio.
local TweenService = game:GetService("TweenService")
local player = game.Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local framesGui = playerGui:WaitForChild("Frames")
local mainGui = script.Parent
local mainFrame = mainGui:WaitForChild("Main")
local layout = mainFrame:WaitForChild("Layout")
local settingsUIBtn = mainGui:WaitForChild("SettingsUI")
local MENU_MAP = { Codes = "Codes", Inventory = "Units", Items = "Items", Quest = "Quests", TP = "Teleport", Profile = "Profile" }
local currentOpen = nil
local function getScale(frame) return frame:FindFirstChildOfClass("UIScale") end
local function closeFrame(frame, instant)
    local scale = getScale(frame)
    if instant then
        if scale then scale.Scale = 0 end
        frame.Visible = false
        return
    end
    local tween = TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0})
    tween.Completed:Connect(function() frame.Visible = false end)
    tween:Play()
end
local function openFrame(frameName)
    local frame = framesGui:FindFirstChild(frameName)
    if not frame then return end
    if currentOpen and currentOpen ~= frame then closeFrame(currentOpen, true) end
    currentOpen = frame
    local scale = getScale(frame)
    frame.Visible = true
    if scale then
        scale.Scale = 0.7
        TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
    end
    local xBtn = frame:FindFirstChild("X")
    if xBtn and not xBtn:GetAttribute("Wired") then
        xBtn:SetAttribute("Wired", true)
        xBtn.MouseButton1Click:Connect(function()
            if currentOpen == frame then currentOpen = nil end
            closeFrame(frame, false)
        end)
    end
end
for _, btn in ipairs(layout:GetChildren()) do
    if btn:IsA("TextButton") and MENU_MAP[btn.Name] then
        btn.MouseButton1Click:Connect(function() openFrame(MENU_MAP[btn.Name]) end)
    end
end
settingsUIBtn.MouseButton1Click:Connect(function() openFrame("Settings") end)
