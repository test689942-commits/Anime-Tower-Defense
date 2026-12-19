-- Place in StarterGui.PlayerList. Adds balance labels to the existing real-player rows.
local Players = game:GetService("Players")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("PlayerList")
local scroll = gui:WaitForChild("TopRightContainer"):WaitForChild("MainPanel"):WaitForChild("PlayerListScroll")

local function attach(row)
    if not row:IsA("Frame") then return end
    local userId = tonumber(string.match(row.Name, "^Row_(%d+)$") or "")
    if not userId then return end
    local player = Players:GetPlayerByUserId(userId)
    if not player then return end
    local content = row:WaitForChild("RowCanvas"):WaitForChild("RowButton"):WaitForChild("Content")
    if content:FindFirstChild("LobbyCurrencyLabels") then return end
    local container = Instance.new("Frame")
    container.Name = "LobbyCurrencyLabels"
    container.BackgroundTransparency = 1
    container.AnchorPoint = Vector2.new(1, 1)
    container.Position = UDim2.new(1, -4, 1, -1)
    container.Size = UDim2.new(0, 135, 0, 14)
    container.ZIndex = 10
    container.Parent = content
    local labels = {}
    for index, name in ipairs({ "Gems", "Coins" }) do
        local label = Instance.new("TextLabel")
        label.Name = name
        label.BackgroundTransparency = 1
        label.Position = UDim2.fromScale((index - 1) * 0.5, 0)
        label.Size = UDim2.fromScale(0.5, 1)
        label.Font = Enum.Font.Gotham
        label.TextSize = 10
        label.TextColor3 = Color3.new(1, 1, 1)
        label.TextStrokeTransparency = 0.3
        label.ZIndex = 11
        label.Parent = container
        labels[name] = label
    end
    local connections = {}
    local statConnections = {}
    local function disconnect(list)
        for _, connection in ipairs(list) do connection:Disconnect() end
        table.clear(list)
    end
    local function update()
        local stats = player:FindFirstChild("leaderstats")
        for name, label in pairs(labels) do
            local value = stats and stats:FindFirstChild(name)
            label.Text = name .. ": " .. ((value and (value:IsA("IntValue") or value:IsA("NumberValue"))) and tostring(value.Value) or "—")
        end
    end
    local function watchStats()
        disconnect(statConnections)
        local stats = player:FindFirstChild("leaderstats")
        if stats then
            table.insert(statConnections, stats.ChildAdded:Connect(watchStats))
            table.insert(statConnections, stats.ChildRemoved:Connect(watchStats))
            for _, name in ipairs({ "Gems", "Coins" }) do
                local value = stats:FindFirstChild(name)
                if value and (value:IsA("IntValue") or value:IsA("NumberValue")) then
                    table.insert(statConnections, value.Changed:Connect(update))
                end
            end
        end
        update()
    end
    table.insert(connections, player.ChildAdded:Connect(function(child) if child.Name == "leaderstats" then watchStats() end end))
    table.insert(connections, player.ChildRemoved:Connect(function(child) if child.Name == "leaderstats" then watchStats() end end))
    table.insert(connections, row.Destroying:Connect(function()
        disconnect(connections)
        disconnect(statConnections)
    end))
    watchStats()
end
scroll.ChildAdded:Connect(function(row) task.spawn(attach, row) end)
for _, row in ipairs(scroll:GetChildren()) do task.spawn(attach, row) end
