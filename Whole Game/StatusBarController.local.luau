--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")

--// Variables \\--

local activeEnemies = workspace:WaitForChild("ActiveEnemies")
local bar = script.Parent:WaitForChild("Bar")

local healthLabel = bar:WaitForChild("Health"):WaitForChild("Value")
local waveLabel = bar:WaitForChild("Wave"):WaitForChild("Value")
local enemiesLabel = bar:WaitForChild("Enemies"):WaitForChild("Value")

--// Functions \\--

local function updateHealth()
	healthLabel.Text = tostring(ReplicatedStorage:GetAttribute("BaseHealth") or 3)
end

local function updateWave()
	local wave = ReplicatedStorage:GetAttribute("Wave") or 1
	local maxWave = ReplicatedStorage:GetAttribute("MaxWave") or 15

	waveLabel.Text = wave .. "/" .. maxWave
end

local function updateEnemies()
	enemiesLabel.Text = tostring(#activeEnemies:GetChildren())
end

--// Events \\--

ReplicatedStorage:GetAttributeChangedSignal("BaseHealth"):Connect(updateHealth)
ReplicatedStorage:GetAttributeChangedSignal("Wave"):Connect(updateWave)
ReplicatedStorage:GetAttributeChangedSignal("MaxWave"):Connect(updateWave)

activeEnemies.ChildAdded:Connect(updateEnemies)
activeEnemies.ChildRemoved:Connect(updateEnemies)

--// Setup \\--

updateHealth()
updateWave()
updateEnemies()

--// Match Speed \\--

local speedFrame = script.Parent:WaitForChild("Speed")
local speedRequest = ReplicatedStorage:WaitForChild("MatchSpeedRequest")
local clock = require(ReplicatedStorage:WaitForChild("GameTowers"):WaitForChild("MatchClock"))
local speedTags = {}
for rate = 1, 3 do
	local control = speedFrame:WaitForChild(rate .. "X")
	local tag = control:FindFirstChild("Tag")
	if tag and tag:IsA("TextLabel") then
		speedTags[rate] = tag
	end
	if control:IsA("GuiButton") then
		control.Activated:Connect(function()
			speedRequest:FireServer(rate)
		end)
	elseif control:IsA("GuiObject") then
		control.Active = true
		control.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				speedRequest:FireServer(rate)
			end
		end)
	end
end
local function updateSpeed()
	local selected = clock.Rate()
	for rate, tag in pairs(speedTags) do
		tag.Text = (rate == selected and "> " or "") .. rate .. "X"
	end
end
ReplicatedStorage:GetAttributeChangedSignal("MatchClock"):Connect(updateSpeed)
updateSpeed()
