--// Services \\--

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local StarterPlayer = game:GetService("StarterPlayer")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

--// Validation \\--

assert(not RunService:IsRunning(), "Stop Play before updating game paths")
assert(game.PlaceId == 0 or game.PlaceId == 87309381238658, "Open the game place, not the lobby")
local function child(parent, name, class)
	local found = assert(parent:FindFirstChild(name), "Missing " .. parent:GetFullName() .. "." .. name)
	assert(found:IsA(class), found:GetFullName() .. " must be a " .. class)
	return found
end
local map = child(Workspace, "Map", "Instance")
local paths = child(map, "Paths", "Instance")
child(paths, "1", "Instance")
child(paths, "2", "Instance")
child(map, "Path", "Instance")
local spawner = child(ServerScriptService, "EnemySpawner", "Script")
local playerScripts = child(StarterPlayer, "StarterPlayerScripts", "StarterPlayerScripts")
local effects = child(playerScripts, "SpawnEffects", "LocalScript")

--// Sources \\--

local spawnerSource = [==[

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
]==]

local effectsSource = [==[
--// Variables \\--

local activeEnemies = workspace:WaitForChild("ActiveEnemies")

local path = workspace:WaitForChild("Map"):WaitForChild("Path")
local mainEffect = path:WaitForChild("Entrance"):WaitForChild("SpawnEffect")
local branchEffect = path:WaitForChild("SecondPath"):WaitForChild("Entrance"):WaitForChild("SpawnEffect")

--// Functions \\--

local function getEffect(model)
	if (model:GetAttribute("Path") or 1) == 1 then
		return mainEffect
	end

	return branchEffect
end

local function playEffect(model)
	for _, emitter in ipairs(getEffect(model):GetDescendants()) do
		if emitter:IsA("ParticleEmitter") then
			emitter:Emit(emitter:GetAttribute("EmitCount") or 1)
		end
	end
end

--// Events \\--

activeEnemies.ChildAdded:Connect(playEffect)
]==]

--// Installation \\--

ChangeHistoryService:SetWaypoint("Before game map path update")
spawner.Source = spawnerSource
effects.Source = effectsSource
ChangeHistoryService:SetWaypoint("After game map path update")

--// Diagnostics \\--

if not ReplicatedStorage:FindFirstChild("PathVisualizer") and not Workspace:FindFirstChild("PathVisualizer") then
	warn("PathVisualizer was not found in Workspace or ReplicatedStorage. Path preview and StartWaves may still wait; locate it before testing.")
end
local properties = {
	{ "Sound", { "SoundId" } },
	{ "Animation", { "AnimationId" } },
	{ "ImageLabel", { "Image" } },
	{ "ImageButton", { "Image" } },
	{ "Decal", { "Texture" } },
	{ "Texture", { "Texture" } },
	{ "MeshPart", { "MeshId", "TextureID" } },
	{ "SpecialMesh", { "MeshId", "TextureId" } },
	{ "ParticleEmitter", { "Texture" } },
	{ "Trail", { "Texture" } },
	{ "Beam", { "Texture" } },
	{ "SurfaceAppearance", { "ColorMap", "NormalMap", "MetalnessMap", "RoughnessMap" } },
	{ "StringValue", { "Value" } },
	{ "LuaSourceContainer", { "Source" } },
}
local count = 0
for _, object in ipairs(game:GetDescendants()) do
	for _, entry in ipairs(properties) do
		if object:IsA(entry[1]) then
			for _, property in ipairs(entry[2]) do
				local ok, value = pcall(function()
					return object[property]
				end)
				if ok and type(value) == "string" and string.find(value, "203785492", 1, true) then
					count += 1
					if count <= 30 then
						warn("Asset 203785492 reference: " .. object:GetFullName() .. "." .. property)
					end
				end
			end
		end
	end
end
if count == 0 then
	warn("Asset 203785492 was not found in editable properties or script sources; it may be inserted during Play.")
elseif count > 30 then
	warn("Asset 203785492 has " .. count .. " references; only the first 30 were listed.")
end
