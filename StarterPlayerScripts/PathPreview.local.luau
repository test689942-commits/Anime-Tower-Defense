--// Services \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

--// Variables \\--

local EnemyRoute = require(ReplicatedStorage:WaitForChild("EnemyRoute"))

local sharedCorners = ReplicatedStorage:WaitForChild("EnemyCorners")
local template = ReplicatedStorage:WaitForChild("PathVisualizer")

local HEIGHT_OFFSET = 0.08
local PREVIEW_SPEED = 75
local PREVIEW_GAP = 0.5

local START_COLOR = Color3.fromRGB(0, 255, 60)
local MIDDLE_COLOR = Color3.fromRGB(255, 140, 0)
local END_COLOR = Color3.fromRGB(255, 0, 0)

local RED_FADE_START = 0.85

local corners = {}

for index = 1, #sharedCorners:GetChildren() do
	corners[index] = sharedCorners:WaitForChild(tostring(index)).Value
end

local route = EnemyRoute.Build(corners)

local branchRoutes = {}

for pathIndex = 2, 3 do
	local folder = ReplicatedStorage:WaitForChild("EnemyCorners" .. pathIndex)
	local points = {}

	for index = 1, #folder:GetChildren() do
		points[index] = folder:WaitForChild(tostring(index)).Value
	end

	table.insert(branchRoutes, EnemyRoute.Build(points))
end

local startWaves = ReplicatedStorage:WaitForChild("StartWaves")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local startGui = playerGui:WaitForChild("StartGui")
local startButton = startGui:WaitForChild("StartButton")

--// Functions \\--

local function hasStarted()
	return ReplicatedStorage:GetAttribute("WavesStarted") == true
end

local function updateButton()
	startGui.Enabled = not hasStarted()
end

local function getTrailColor(progress)
	if progress < RED_FADE_START then
		return START_COLOR:Lerp(MIDDLE_COLOR, progress / RED_FADE_START)
	end

	local alpha = math.clamp((progress - RED_FADE_START) / (1 - RED_FADE_START), 0, 1)

	return MIDDLE_COLOR:Lerp(END_COLOR, alpha)
end

local function sendPreview(previewRoute)
	local visualizer = template:Clone()
	local head = visualizer:WaitForChild("Beam")
	local trail = head:WaitForChild("Trail")
	local distance = 0

	head.CFrame = EnemyRoute.GetCFrame(previewRoute, distance, HEIGHT_OFFSET)
	trail.Color = ColorSequence.new(START_COLOR)
	visualizer.Parent = workspace

	while distance < previewRoute.Length and not hasStarted() do
		local deltaTime = RunService.PreSimulation:Wait()

		distance += deltaTime * PREVIEW_SPEED
		head.CFrame = EnemyRoute.GetCFrame(previewRoute, distance, HEIGHT_OFFSET)
		trail.Color = ColorSequence.new(getTrailColor(distance / previewRoute.Length))
	end

	if hasStarted() then
		visualizer:Destroy()
	else
		task.delay(trail.Lifetime, visualizer.Destroy, visualizer)
	end
end

--// Events \\--

startButton.Activated:Connect(function()
	startWaves:FireServer()
end)

ReplicatedStorage:GetAttributeChangedSignal("WavesStarted"):Connect(updateButton)

--// Setup \\--

updateButton()

local branchIndex = 1

while not hasStarted() do
	sendPreview(route)
	task.wait(PREVIEW_GAP)

	if not hasStarted() then
		sendPreview(branchRoutes[branchIndex])
		branchIndex = branchIndex % #branchRoutes + 1
		task.wait(PREVIEW_GAP)
	end
end
