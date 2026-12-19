-- Run in Studio's Command Bar in edit mode. Does not replace any GUI objects.
local RunService = game:GetService("RunService")
assert(not RunService:IsRunning(), "Stop Play before installing")
local system = game:GetService("ReplicatedStorage"):FindFirstChild("PlayerListSystem")
assert(system, "Missing ReplicatedStorage.PlayerListSystem")
local config = system:FindFirstChild("Config")
local core = system:FindFirstChild("Core")
local wave = core and core:FindFirstChild("WaveText")
local gui = game:GetService("StarterGui"):FindFirstChild("PlayerList")
assert(config and config:IsA("ModuleScript") and wave and wave:IsA("ModuleScript"), "Missing Config or Core.WaveText ModuleScript")
assert(gui and gui:IsA("ScreenGui"), "Missing StarterGui.PlayerList ScreenGui")
local server = game:GetService("ServerScriptService")
assert(not server:FindFirstChild("LobbyCurrencyStats"), "LobbyCurrencyStats already exists; installation cancelled")
assert(not gui:FindFirstChild("LobbyCurrencyRows"), "LobbyCurrencyRows already exists; installation cancelled")

-- Require exact original snippets so another version is never modified accidentally.
local function replaceOnce(source, old, new, description)
    local first, last = string.find(source, old, 1, true)
    assert(first and not string.find(source, old, last + 1, true), description .. " not found exactly once; installation cancelled")
    return string.sub(source, 1, first - 1) .. new .. string.sub(source, last + 1)
end
local configSource = replaceOnce(config.Source, [=[Config.PreviewDummies = {
	Enabled = true,]=], [=[Config.PreviewDummies = {
	Enabled = false,]=], "Preview dummy setting")
local waveSource = replaceOnce(wave.Source, [=[	Jitter = function(t, i, _, amp, spd)
		local k = t * (spd * 3.2) + i * 13.37
		return math.sin(k * 2.1) * (amp * 0.42), math.cos(k * 2.7 + i) * (amp * 0.55), math.sin(k * 1.9) * 4.0
	end,]=], [=[	Jitter = function(t, i, _, amp, spd)
		-- Smooth, continuous noise instead of rapid high-frequency oscillation.
		local k = t * spd * 0.8
		return math.noise(i * 13.37, k) * amp * 0.42, math.noise(i * 7.1, k) * amp * 0.55, math.noise(i * 3.9, k) * 3
	end,]=], "WaveText Jitter")
waveSource = replaceOnce(waveSource, [=[return 0, -math.sin(u * math.pi) * (amp * 1.65), math.sin(u * math.pi * 2) * 4.5]=], [=[local envelope = math.sin(u * math.pi) ^ 2
			return 0, -envelope * (amp * 1.65), envelope * math.sin(u * math.pi * 2) * 4.5]=], "WaveText Ripple")
local statsSource = [==[-- Temporary session-only balances. Replace with the server profile system later.
local Players = game:GetService("Players")

local function setup(player)
    local stats = player:FindFirstChild("leaderstats")
    if not stats then
        stats = Instance.new("Folder")
        stats.Name = "leaderstats"
        stats.Parent = player
    end
    for _, name in ipairs({ "Gems", "Coins" }) do
        if not stats:FindFirstChild(name) then
            local value = Instance.new("IntValue")
            value.Name = name
            value.Value = 0
            value.Parent = stats
        end
    end
end

Players.PlayerAdded:Connect(setup)
for _, player in ipairs(Players:GetPlayers()) do
    setup(player)
end
]==]
local rowsSource = [==[-- Place in StarterGui.PlayerList. Adds balance labels to the existing real-player rows.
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
]==]
local history = game:GetService("ChangeHistoryService")
history:SetWaypoint("Before player list update")
config.Source = configSource
wave.Source = waveSource
local stats = Instance.new("Script")
stats.Name = "LobbyCurrencyStats"
stats.Source = statsSource
stats.Parent = server
local rows = Instance.new("LocalScript")
rows.Name = "LobbyCurrencyRows"
rows.Source = rowsSource
rows.Parent = gui
history:SetWaypoint("Player list update installed")
print("Installed player list update. Press Play to test real players and session-only currencies.")
