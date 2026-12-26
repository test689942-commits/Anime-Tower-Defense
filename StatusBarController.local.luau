--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")

--// Variables \\--

local activeEnemies = workspace:WaitForChild("ActiveEnemies")
local bar = script.Parent:WaitForChild("Bar")

local healthLabel = bar:WaitForChild("Health"):WaitForChild("Health"):WaitForChild("Value")
local waveLabel = bar:WaitForChild("Wave"):WaitForChild("Wave"):WaitForChild("Value")
local enemiesLabel = bar:WaitForChild("Enemies"):WaitForChild("Enemies"):WaitForChild("Value")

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
