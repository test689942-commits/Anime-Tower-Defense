
--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

--// Variables \\--

local EnemyRoute = require(ReplicatedStorage:WaitForChild("EnemyRoute"))

local rng = Random.new()

local enemies = ReplicatedStorage:WaitForChild("Enemies")
local map = workspace:WaitForChild("Map")
local paths = map:WaitForChild("Paths")
local waypoints = paths:WaitForChild("1")

local corners = EnemyRoute.GetCorners(waypoints)
local route = EnemyRoute.Build(corners)

local branchCorners = {
	EnemyRoute.GetCorners(paths:WaitForChild("2"), false, waypoints),
	EnemyRoute.GetCorners(paths:WaitForChild("2"), true, waypoints),
}

local routes = {
	route,
	EnemyRoute.Build(branchCorners[1]),
	EnemyRoute.Build(branchCorners[2]),
}

local SECOND_PATH_DELAY = 60

--// Configuration \\--

local START_DELAY = 0

local SPAWN_INTERVAL = 0.23

local SWARM_WIDTH = 1.2

local DISTANCE_VARIATION = 0.8

local SWARM = {
	Name = "Enemie",
	Speed = 4,
	WalkAnimation = "rbxassetid://180426354",
}

local BOSS_MIN_INTERVAL = 25
local BOSS_MAX_INTERVAL = 45

local BOSS = {
	Name = "Queen Ghoul",
	Speed = 2.75,
	WalkAnimation = "",
}

local ENEMY_COLLISION_GROUP = "Enemies"

local groupRegistered = pcall(function()
	PhysicsService:RegisterCollisionGroup(ENEMY_COLLISION_GROUP)
end)

if not groupRegistered then
	warn("Enemies collision group already existed, continuing")
end

PhysicsService:CollisionGroupSetCollidable(ENEMY_COLLISION_GROUP, "Default", false)

--// Boss Asset Preloading \\--

local bossTemplate = enemies:WaitForChild(BOSS.Name)

local function collectAssetIds(model)
	local assetIds = {}

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("MeshPart") then
			if descendant.MeshId ~= "" then
				table.insert(assetIds, descendant.MeshId)
			end

			if descendant.TextureID ~= "" then
				table.insert(assetIds, descendant.TextureID)
			end

		elseif descendant:IsA("SpecialMesh") then
			if descendant.MeshId ~= "" then
				table.insert(assetIds, descendant.MeshId)
			end

			if descendant.TextureId ~= "" then
				table.insert(assetIds, descendant.TextureId)
			end

		elseif descendant:IsA("Decal") or descendant:IsA("Texture") then
			if descendant.Texture ~= "" then
				table.insert(assetIds, descendant.Texture)
			end
		end
	end

	return assetIds
end

local bossAssetIds = collectAssetIds(bossTemplate)

local preloadBossAssets = Instance.new("RemoteEvent")
preloadBossAssets.Name = "PreloadBossAssets"
preloadBossAssets.Parent = ReplicatedStorage

local function sendBossPreloadList(player)
	preloadBossAssets:FireClient(player, bossAssetIds)
end

Players.PlayerAdded:Connect(sendBossPreloadList)

for _, player in ipairs(Players:GetPlayers()) do
	sendBossPreloadList(player)
end

--// Shared Route Corners \\--

local sharedCorners = Instance.new("Folder")
sharedCorners.Name = "EnemyCorners"

for index, corner in ipairs(corners) do
	local value = Instance.new("Vector3Value")

	value.Name = tostring(index)
	value.Value = corner
	value.Parent = sharedCorners
end

sharedCorners.Parent = ReplicatedStorage

for branch, points in ipairs(branchCorners) do
	local folder = Instance.new("Folder")
	folder.Name = "EnemyCorners" .. (branch + 1)

	for index, corner in ipairs(points) do
		local value = Instance.new("Vector3Value")

		value.Name = tostring(index)
		value.Value = corner
		value.Parent = folder
	end

	folder.Parent = ReplicatedStorage
end

--// Active Enemies \\--

local activeEnemies = Instance.new("Folder")
activeEnemies.Name = "ActiveEnemies"
activeEnemies.Parent = workspace

--// Functions \\--

local function getRootHeight(model, root)
	local lowest = math.huge

	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local cframe = part.CFrame

			local halfHeight = (
				math.abs(cframe.RightVector.Y) * part.Size.X
					+ math.abs(cframe.UpVector.Y) * part.Size.Y
					+ math.abs(cframe.LookVector.Y) * part.Size.Z
			) / 2

			lowest = math.min(
				lowest,
				part.Position.Y - halfHeight
			)
		end
	end

	return root.Position.Y - lowest
end

local function prepareEnemy(model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BaseScript") then
			descendant:Destroy()

		elseif descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanQuery = true
			descendant.CollisionGroup = ENEMY_COLLISION_GROUP
		end
	end
end

--// Boss Spawning \\--

local activeBoss = nil

local function spawnBoss()
	local boss = bossTemplate:Clone()
	local root = boss:WaitForChild("HumanoidRootPart")
	local rootHeight = getRootHeight(boss, root)

	prepareEnemy(boss)

	boss:SetAttribute("Speed", BOSS.Speed)
	boss:SetAttribute("RootHeight", rootHeight)
	boss:SetAttribute("WalkAnimation", BOSS.WalkAnimation)
	boss:SetAttribute("LateralOffset", 0)
	boss:SetAttribute("DistanceOffset", 0)
	boss:SetAttribute("StartTime", workspace:GetServerTimeNow())

	root.Anchored = true
	root.CFrame = EnemyRoute.GetOffsetCFrame(route, 0, rootHeight, 0)

	boss.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	boss.Parent = activeEnemies

	activeBoss = boss
end

local function despawnBoss()
	if activeBoss then
		activeBoss:Destroy()
		activeBoss = nil
	end
end

--// Swarm Spawning \\--

local swarmTemplate = enemies:WaitForChild(SWARM.Name)

local function spawnSwarmEnemy(pathIndex, lateral, distanceOffset)
	local pathRoute = routes[pathIndex]
	local model = swarmTemplate:Clone()
	local root = model:WaitForChild("HumanoidRootPart")
	local rootHeight = getRootHeight(model, root)

	prepareEnemy(model)

	model:SetAttribute("Speed", SWARM.Speed)
	model:SetAttribute("RootHeight", rootHeight)
	model:SetAttribute("WalkAnimation", SWARM.WalkAnimation)
	model:SetAttribute("Path", pathIndex)
	model:SetAttribute("LateralOffset", lateral)
	model:SetAttribute("DistanceOffset", distanceOffset)
	model:SetAttribute("StartTime", workspace:GetServerTimeNow())

	root.Anchored = true
	root.CFrame = EnemyRoute.GetOffsetCFrame(pathRoute, distanceOffset, rootHeight, lateral)

	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = activeEnemies

	return model
end

--// Continuous Swarm Spawning \\--

local function runSwarm(pathChoices)
	while true do

		local lateral = rng:NextNumber(
			-SWARM_WIDTH / 2,
			SWARM_WIDTH / 2
		)

		local distanceOffset = rng:NextNumber(
			0,
			DISTANCE_VARIATION
		)

		local pathIndex = pathChoices[rng:NextInteger(1, #pathChoices)]
		local model = spawnSwarmEnemy(pathIndex, lateral, distanceOffset)
		local travelTime = (routes[pathIndex].Length - distanceOffset) / SWARM.Speed

		task.delay(travelTime, model.Destroy, model)

		task.wait(SPAWN_INTERVAL)
	end
end

--// Random Single Boss \\--

local function runBoss()
	while true do
		task.wait(rng:NextNumber(BOSS_MIN_INTERVAL, BOSS_MAX_INTERVAL))

		spawnBoss()

		local travelTime = route.Length / BOSS.Speed

		task.delay(travelTime, despawnBoss)

		task.wait(travelTime)
	end
end

--// Server-Side Positions \\--

local function updateBossPosition()
	if not activeBoss or activeBoss.Parent ~= activeEnemies then
		return
	end

	local root = activeBoss:FindFirstChild("HumanoidRootPart")

	if not root then
		return
	end

	local startTime = activeBoss:GetAttribute("StartTime")
	local rootHeight = activeBoss:GetAttribute("RootHeight")
	local distance = (workspace:GetServerTimeNow() - startTime) * BOSS.Speed

	root.CFrame = EnemyRoute.GetOffsetCFrame(route, distance, rootHeight, 0)
end

RunService.Heartbeat:Connect(updateBossPosition)

local function getSwarmEnemyCFrame(model)
	local speed = model:GetAttribute("Speed")
	local rootHeight = model:GetAttribute("RootHeight")
	local startTime = model:GetAttribute("StartTime")

	if not speed or not rootHeight or not startTime then
		return nil
	end

	local distanceOffset = model:GetAttribute("DistanceOffset") or 0
	local lateralOffset = model:GetAttribute("LateralOffset") or 0

	local now = workspace:GetServerTimeNow()
	local distance = (now - startTime) * speed + distanceOffset

	local pathRoute = routes[model:GetAttribute("Path") or 1]

	return EnemyRoute.GetOffsetCFrame(pathRoute, distance, rootHeight, lateralOffset)
end

--// Start Button \\--

local pathVisualizer = ReplicatedStorage:FindFirstChild("PathVisualizer")
	or workspace:WaitForChild("PathVisualizer")
pathVisualizer.Parent = ReplicatedStorage

local startWaves = Instance.new("RemoteEvent")
startWaves.Name = "StartWaves"
startWaves.Parent = ReplicatedStorage

--// Start \\--

startWaves.OnServerEvent:Wait()
ReplicatedStorage:SetAttribute("WavesStarted", true)

task.wait(START_DELAY)

task.spawn(runSwarm, { 1 })
task.delay(SECOND_PATH_DELAY, runSwarm, { 2, 3 })
task.spawn(runBoss)
