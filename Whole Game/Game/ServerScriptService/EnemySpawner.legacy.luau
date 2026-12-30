
--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local MatchResult = require(ServerScriptService:WaitForChild("MatchResult"))
local MatchAdmin = require(ServerScriptService:WaitForChild("Cmdr"):WaitForChild("MatchAdmin"))

--// Variables \\--

local EnemyRoute = require(ReplicatedStorage:WaitForChild("EnemyRoute"))
local MatchClock = require(ReplicatedStorage:WaitForChild("GameTowers"):WaitForChild("MatchClock"))

local rng = Random.new()

local enemies = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("Enemies")
local enemyBarTemplate = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("UI"):WaitForChild("enemyBar")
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
	WalkAnimation = "",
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
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid and not humanoid:FindFirstChildOfClass("Animator") then
		local animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local head = model:FindFirstChild("Head")
	if not head and model.Name == "Island Whale" then
		head = model:FindFirstChild("HumanoidRootPart")
	end
	if head and head:IsA("BasePart") then
		local old = head:FindFirstChild("enemyBar")
		if old then
			old:Destroy()
		end
		local bar = enemyBarTemplate:Clone()
		if bar and bar:IsA("BillboardGui") then
			bar.Adornee = head
			bar.Parent = head
		end
	end
end

--// Boss Spawning \\--

local activeBoss = nil

local function spawnBoss(health)
	local boss = bossTemplate:Clone()
	local root = boss:WaitForChild("HumanoidRootPart")
	local rootHeight = getRootHeight(boss, root)

	prepareEnemy(boss)
	local humanoid = boss:FindFirstChildOfClass("Humanoid")
	humanoid.MaxHealth = health
	humanoid.Health = health
	boss:SetAttribute("MatchEnemyHealth", health)

	boss:SetAttribute("Speed", BOSS.Speed)
	boss:SetAttribute("RootHeight", rootHeight)
	boss:SetAttribute("WalkAnimation", BOSS.WalkAnimation)
	boss:SetAttribute("EnemyType", "Ground")
	boss:SetAttribute("EnemyAnimationGroup", "Boss")
	boss:SetAttribute("LateralOffset", 0)
	boss:SetAttribute("DistanceOffset", 0)
	boss:SetAttribute("StartTime", MatchClock.Now())

	root.Anchored = true
	root.CFrame = EnemyRoute.GetOffsetCFrame(route, 0, rootHeight, 0)

	boss.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	boss.Parent = activeEnemies

	activeBoss = boss
	return boss
end

local function despawnBoss()
	if activeBoss then
		activeBoss:Destroy()
		activeBoss = nil
	end
end

--// Swarm Spawning \\--

local swarmTemplate = enemies:WaitForChild(SWARM.Name)
local angelTemplate = enemies:WaitForChild("Angel Fly")
local whaleTemplate = enemies:WaitForChild("Island Whale")
local AIR_HEIGHT = 2

local function spawnSwarmEnemy(pathIndex, lateral, distanceOffset, variant, health)
	local pathRoute = routes[pathIndex]
	local template = variant.Name == "Island Whale" and whaleTemplate or (variant.IsAir and angelTemplate or swarmTemplate)
	local model = template:Clone()
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root and variant.Name == "Island Whale" then
		root = model:FindFirstChild("RootPart")
		if root and root:IsA("BasePart") then
			root.Name = "HumanoidRootPart"
		end
	end
	root = root or model:WaitForChild("HumanoidRootPart")
	local rootHeight = getRootHeight(model, root) + (variant.IsAir and AIR_HEIGHT or 0)

	prepareEnemy(model)
	model.Name = variant.Name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	humanoid.MaxHealth = health
	humanoid.Health = health
	model:SetAttribute("MatchEnemyHealth", health)

	model:SetAttribute("Speed", variant.Speed)
	model:SetAttribute("RootHeight", rootHeight)
	model:SetAttribute("WalkAnimation", SWARM.WalkAnimation)
	model:SetAttribute("EnemyType", variant.IsAir and "Air" or "Ground")
	model:SetAttribute("EnemyAnimationGroup", variant.AnimationGroup or (variant.IsAir and "Air" or "Normal"))
	model:SetAttribute("Path", pathIndex)
	model:SetAttribute("LateralOffset", lateral)
	model:SetAttribute("DistanceOffset", distanceOffset)
	model:SetAttribute("StartTime", MatchClock.Now())

	root.Anchored = true
	root.CFrame = EnemyRoute.GetOffsetCFrame(pathRoute, distanceOffset, rootHeight, lateral)

	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = activeEnemies

	return model
end

--// Match Waves \\--

local MAX_WAVES = 15
local BASE_HEALTH = 3
local NEXT_WAVE_DELAY = 30
local SPAWN_DELAY = 0.23
local BRANCH_DELAY = 60
local HEALTH_GROWTH = 0.12
local DIFFICULTIES = {
	Normal = { Health = 1, Count = 1 },
	Hard = { Health = 1.5, Count = 1.25 },
	Extreme = { Health = 2, Count = 1.5 },
}
local difficulty = DIFFICULTIES.Normal
local MINI_BOSS_WAVE = 8
local MINI_BOSS = { Name = "Island Whale", Speed = 3, Health = 1200, IsAir = true, AnimationGroup = "Mini Bosses" }
local VARIANTS = {
	{ Name = "Grunt", Speed = 4, Health = 100 },
	{ Name = "Runner", Speed = 5.5, Health = 60 },
	{ Name = "Brute", Speed = 3, Health = 400 },
	{ Name = "Angel Fly", Speed = 4.5, Health = 150, IsAir = true },
}
local state = "Waiting"
local roundSerial = 1
local baseHealth = BASE_HEALTH
local pending = 0
local living = {}
local matchStartTime
local openingPlayer
local portalReadyAt = 0
local changed = Instance.new("BindableEvent")

ReplicatedStorage:SetAttribute("MatchRound", roundSerial)
ReplicatedStorage:SetAttribute("MatchResultReady", false)
ReplicatedStorage:SetAttribute("WavesStarted", false)
ReplicatedStorage:SetAttribute("BaseHealth", baseHealth)
ReplicatedStorage:SetAttribute("Wave", 0)
ReplicatedStorage:SetAttribute("MaxWave", MAX_WAVES)
ReplicatedStorage:SetAttribute("MatchState", state)

local function finish(result)
	if state == "Victory" or state == "Defeat" then
		return
	end
	state = result
	openingPlayer = nil
	ReplicatedStorage:SetAttribute("MatchState", state)
	local remaining = {}
	for model in pairs(living) do
		table.insert(remaining, model)
	end
	for _, model in ipairs(remaining) do
		if model.Parent then
			model:Destroy()
		end
	end
	changed:Fire()
	task.spawn(MatchResult.Finish, result)
end

local function track(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if model.Parent ~= activeEnemies or not humanoid or humanoid.Health <= 0 then
		return
	end
	living[model] = true
	model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			living[model] = nil
			changed:Fire()
		end
	end)
end

local function scaledHealth(base, wave, multiplier)
	return math.max(1, math.floor(base * (1 + (wave - 1) * HEALTH_GROWTH) * multiplier + 0.5))
end

local function variantFor(wave, index)
	if wave >= 8 and index % 5 == 0 then
		return VARIANTS[4]
	end
	if wave >= 8 and index % 7 == 0 then
		return VARIANTS[3]
	end
	if wave >= 4 and index % 3 == 0 then
		return VARIANTS[2]
	end
	return VARIANTS[1]
end

local function spawnOne(wave, index, pathIndex)
	local variant = variantFor(wave, index)
	local lateral = rng:NextNumber(-SWARM_WIDTH / 2, SWARM_WIDTH / 2)
	local offset = rng:NextNumber(0, DISTANCE_VARIATION)
	local health = scaledHealth(variant.Health, wave, difficulty.Health)
	track(spawnSwarmEnemy(pathIndex, lateral, offset, variant, health))
end

--// Match Admin \\--

MatchAdmin.Register("ClearEnemies", function()
	local removed = 0
	for _, model in ipairs(activeEnemies:GetChildren()) do
		if living[model] then
			removed += 1
			model:Destroy()
		end
	end
	return "Cleared " .. removed .. " active enemies. Current waves may keep spawning."
end)

MatchAdmin.Register("SetBase", function(_, health)
	if type(health) ~= "number" or health ~= health or health % 1 ~= 0 or health < 0 or health > 1000000 then
		return "Base health must be a whole number from 0 to 1000000."
	end
	if state ~= "Playing" then
		return "Start a match before setting base health."
	end
	baseHealth = health
	ReplicatedStorage:SetAttribute("BaseHealth", health)
	if health == 0 then
		finish("Defeat")
	end
	return "Base health set to " .. health .. "."
end)

MatchAdmin.Register("SpawnEnemy", function(_, name, amount)
	if state ~= "Playing" then
		return "Start a match before spawning enemies."
	end
	amount = amount or 1
	if type(name) ~= "string" or type(amount) ~= "number" or amount % 1 ~= 0 or amount < 1 or amount > 25 then
		return "Choose an enemy and an amount from 1 to 25."
	end
	local lower = string.lower(name)
	local wave = math.max(1, ReplicatedStorage:GetAttribute("Wave") or 1)
	if lower == "queen ghoul" or lower == "queen" then
		if amount ~= 1 or (activeBoss and activeBoss.Parent) then
			return "Only one Queen Ghoul can be active at a time."
		end
		track(spawnBoss(scaledHealth(2000, wave, difficulty.Health)))
		return "Spawned Queen Ghoul."
	end
	local variant = lower == "island whale" and MINI_BOSS or nil
	for _, candidate in ipairs(VARIANTS) do
		if string.lower(candidate.Name) == lower then variant = candidate break end
	end
	if not variant then
		return "Choose Grunt, Runner, Brute, Angel Fly, Island Whale, or Queen Ghoul."
	end
	for _ = 1, amount do
		local lateral = rng:NextNumber(-SWARM_WIDTH / 2, SWARM_WIDTH / 2)
		local offset = rng:NextNumber(0, DISTANCE_VARIATION)
		local health = scaledHealth(variant.Health, wave, difficulty.Health)
		track(spawnSwarmEnemy(1, lateral, offset, variant, health))
	end
	return "Spawned " .. amount .. " " .. variant.Name .. "."
end)

local function spawnWave(wave, round)
	if wave == MINI_BOSS_WAVE and state == "Playing" and round == roundSerial then
		local health = scaledHealth(MINI_BOSS.Health, wave, difficulty.Health)
		track(spawnSwarmEnemy(1, 0, 0, MINI_BOSS, health))
	end
	local count = math.ceil((24 + (wave - 1) * 8) * difficulty.Count)
	local index = 1
	while index <= count and state == "Playing" and round == roundSerial do
		spawnOne(wave, index, 1)
		index += 1
		if index <= count and MatchClock.Now() - matchStartTime >= BRANCH_DELAY then
			spawnOne(wave, index, rng:NextInteger(2, 3))
			index += 1
		end
		if index <= count then
			MatchClock.Wait(SPAWN_DELAY)
		end
	end
	if round ~= roundSerial then
		return
	end
	if wave == MAX_WAVES and state == "Playing" then
		track(spawnBoss(scaledHealth(2000, wave, difficulty.Health)))
	end
	pending = 0
	changed:Fire()
end

local function runWaves(round)
	for wave = 1, MAX_WAVES do
		if state ~= "Playing" or round ~= roundSerial then
			return
		end
		ReplicatedStorage:SetAttribute("Wave", wave)
		pending = 1
		task.spawn(spawnWave, wave, round)
		while state == "Playing" and round == roundSerial and pending > 0 do
			changed.Event:Wait()
		end
		if state ~= "Playing" or round ~= roundSerial then
			return
		end
		local timedOut = false
		if wave < MAX_WAVES and next(living) then
			MatchClock.Delay(NEXT_WAVE_DELAY, function()
				if state == "Playing" and round == roundSerial and ReplicatedStorage:GetAttribute("Wave") == wave then
					timedOut = true
					changed:Fire()
				end
			end)
		end
		while state == "Playing" and round == roundSerial and next(living) and not timedOut do
			changed.Event:Wait()
		end
		if state ~= "Playing" or round ~= roundSerial then
			return
		end
	end
	if state == "Playing" and round == roundSerial then
		finish("Victory")
	end
end

RunService.Heartbeat:Connect(function()
	if state ~= "Playing" then
		return
	end
	local now = MatchClock.Now()
	for model in pairs(living) do
		local speed = model:GetAttribute("Speed")
		local startTime = model:GetAttribute("StartTime")
		local routeIndex = model:GetAttribute("Path") or 1
		local pathRoute = routes[routeIndex]
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if model.Parent ~= activeEnemies or not humanoid or humanoid.Health <= 0 then
			living[model] = nil
			changed:Fire()
		elseif pathRoute and type(speed) == "number" and type(startTime) == "number" then
			local distance = (now - startTime) * speed + (model:GetAttribute("DistanceOffset") or 0)
			if distance >= pathRoute.Length then
				living[model] = nil
				baseHealth = math.max(0, baseHealth - 1)
				ReplicatedStorage:SetAttribute("BaseHealth", baseHealth)
				if baseHealth == 0 then
					finish("Defeat")
					model:Destroy()
					return
				end
				model:Destroy()
				changed:Fire()
			elseif model.Name == "Queen Ghoul" then
				local root = model:FindFirstChild("HumanoidRootPart")
				if root then
					root.CFrame = EnemyRoute.GetOffsetCFrame(pathRoute, distance, model:GetAttribute("RootHeight"), 0)
				end
			end
		end
	end
end)

--// Start \\--

local pathVisualizer = ReplicatedStorage:FindFirstChild("PathVisualizer")
	or workspace:WaitForChild("PathVisualizer")
pathVisualizer.Parent = ReplicatedStorage

local portalReady = ReplicatedStorage:FindFirstChild("PortalOpeningReady")
if not portalReady then
	portalReady = Instance.new("RemoteEvent")
	portalReady.Name = "PortalOpeningReady"
	portalReady:SetAttribute("PortalOpeningOwned", true)
	portalReady.Parent = ReplicatedStorage
end
assert(portalReady:IsA("RemoteEvent") and portalReady:GetAttribute("PortalOpeningOwned") == true,
	"Unexpected PortalOpeningReady")
portalReady.OnServerEvent:Connect(function(player, round)
	if player ~= openingPlayer or player.Parent ~= Players or state ~= "Playing" or round ~= roundSerial
		or workspace:GetServerTimeNow() < portalReadyAt
	then
		return
	end
	openingPlayer = nil
	matchStartTime = MatchClock.Now()
	task.spawn(runWaves, roundSerial)
end)

local startWaves = Instance.new("RemoteEvent")
startWaves.Name = "StartWaves"
startWaves.Parent = ReplicatedStorage
startWaves.OnServerEvent:Connect(function(player)
	if state ~= "Waiting" or player.Parent ~= Players then
		return
	end
	if not RunService:IsStudio() and player:GetAttribute("MatchLoadoutStatus") ~= "Ready" then
		return
	end
	local selectedDifficulty = player:GetAttribute("MatchDifficulty")
	if RunService:IsStudio() then
		local studioDifficulty = ReplicatedStorage:GetAttribute("StudioMatchDifficulty")
		selectedDifficulty = DIFFICULTIES[studioDifficulty] and studioDifficulty
			or (DIFFICULTIES[selectedDifficulty] and selectedDifficulty) or "Normal"
	end
	if not DIFFICULTIES[selectedDifficulty] then
		return
	end
	difficulty = DIFFICULTIES[selectedDifficulty]
	ReplicatedStorage:SetAttribute("MatchDifficulty", selectedDifficulty)
	state = "Playing"
	openingPlayer = player
	portalReadyAt = workspace:GetServerTimeNow() + 2.08
	ReplicatedStorage:SetAttribute("MatchStartedAt", workspace:GetServerTimeNow())
	matchStartTime = MatchClock.Now()
	ReplicatedStorage:SetAttribute("MatchState", state)
	ReplicatedStorage:SetAttribute("WavesStarted", true)
end)

--// Retry \\--

MatchResult.RegisterRetry(function(player)
	if player.Parent ~= Players or #Players:GetPlayers() ~= 1 or (state ~= "Victory" and state ~= "Defeat") then
		return false
	end
	local towers = ServerScriptService:FindFirstChild("GameTowers")
	local reset = towers and towers:FindFirstChild("ResetMatch")
	if not reset or not reset:IsA("BindableFunction") or reset:GetAttribute("GameTowersOwned") ~= true then
		return false
	end
	local ok, success = pcall(reset.Invoke, reset)
	if not ok or success ~= true or player.Parent ~= Players or (state ~= "Victory" and state ~= "Defeat") then
		return false
	end
	roundSerial += 1
	state = "Restarting"
	changed:Fire()
	activeBoss = nil
	living = {}
	pending = 0
	baseHealth = BASE_HEALTH
	player:SetAttribute("MatchDamageDealt", 0)
	player:SetAttribute("MatchEnemiesKilled", 0)
	player:SetAttribute("MatchRewardQueued", false)
	player:SetAttribute("MatchReturnAt", nil)
	player:SetAttribute("MatchReturnStatus", nil)
	ReplicatedStorage:SetAttribute("MatchResultReady", false)
	ReplicatedStorage:SetAttribute("WavesStarted", false)
	ReplicatedStorage:SetAttribute("MatchResultRound", nil)
	ReplicatedStorage:SetAttribute("BaseHealth", baseHealth)
	ReplicatedStorage:SetAttribute("Wave", 0)
	MatchClock.SetRate(1)
	matchStartTime = MatchClock.Now()
	ReplicatedStorage:SetAttribute("MatchStartedAt", workspace:GetServerTimeNow())
	state = "Playing"
	openingPlayer = player
	portalReadyAt = workspace:GetServerTimeNow() + 2.08
	ReplicatedStorage:SetAttribute("MatchRound", roundSerial)
	ReplicatedStorage:SetAttribute("MatchState", state)
	ReplicatedStorage:SetAttribute("WavesStarted", true)
	return true
end)

--// Match Speed \\--

MatchClock.SetRate(1)
local speedRequest = ReplicatedStorage:FindFirstChild("MatchSpeedRequest")
if not speedRequest then
	speedRequest = Instance.new("RemoteEvent")
	speedRequest.Name = "MatchSpeedRequest"
	speedRequest:SetAttribute("GameTowersOwned", true)
	speedRequest.Parent = ReplicatedStorage
end
assert(speedRequest:IsA("RemoteEvent") and speedRequest:GetAttribute("GameTowersOwned") == true,
	"Unexpected MatchSpeedRequest")
local lastSpeedRequest = {}
speedRequest.OnServerEvent:Connect(function(player, speed)
	if player.Parent ~= Players or (not RunService:IsStudio() and player:GetAttribute("MatchLoadoutStatus") ~= "Ready")
		or (state ~= "Waiting" and state ~= "Playing") or (speed ~= 1 and speed ~= 2 and speed ~= 3)
	then
		return
	end
	local now = workspace:GetServerTimeNow()
	if now - (lastSpeedRequest[player] or 0) < 0.1 then
		return
	end
	lastSpeedRequest[player] = now
	MatchClock.SetRate(speed)
end)
Players.PlayerRemoving:Connect(function(player)
	lastSpeedRequest[player] = nil
end)
