
--// Services \\--

local ContentProvider = game:GetService("ContentProvider")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

--// Variables \\--

local EnemyRoute = require(ReplicatedStorage:WaitForChild("EnemyRoute"))
local MatchClock = require(ReplicatedStorage:WaitForChild("GameTowers"):WaitForChild("MatchClock"))

local activeEnemies = workspace:WaitForChild("ActiveEnemies")
local sharedCorners = ReplicatedStorage:WaitForChild("EnemyCorners")

local corners = {}

for index = 1, #sharedCorners:GetChildren() do
	corners[index] = sharedCorners:WaitForChild(tostring(index)).Value
end

local routes = { EnemyRoute.Build(corners) }

for pathIndex = 2, 3 do
	local folder = ReplicatedStorage:WaitForChild("EnemyCorners" .. pathIndex)
	local points = {}

	for index = 1, #folder:GetChildren() do
		points[index] = folder:WaitForChild(tostring(index)).Value
	end

	routes[pathIndex] = EnemyRoute.Build(points)
end

local moving = {}
local walkTracks = {}
local sequenceIds = setmetatable({}, { __mode = "k" })

--// Functions \\--

local function animationFrom(object)
	if not object then
		return nil, false
	end
	if object:IsA("Animation") and object.AnimationId ~= "" then
		return object.AnimationId, true
	end
	if object:IsA("KeyframeSequence") then
		if sequenceIds[object] then
			return sequenceIds[object], true
		end
		local ok, asset = pcall(KeyframeSequenceProvider.RegisterKeyframeSequence, KeyframeSequenceProvider, object)
		if ok and type(asset) == "string" and asset ~= "" then
			sequenceIds[object] = asset
			return asset, true
		end
		warn("Enemy keyframe sequence could not be registered: " .. tostring(asset))
	end
	return nil, false
end

local function getWalkAnimation(model)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local animations = assets and assets:FindFirstChild("Animations")
	local enemyAnimations = animations and animations:FindFirstChild("Enemies")
	local groupName = model:GetAttribute("EnemyAnimationGroup")
	local group = type(groupName) == "string" and enemyAnimations and enemyAnimations:FindFirstChild(groupName)
	return animationFrom(group and group:FindFirstChild(model.Name))
end

local function preloadEnemyAnimations()
	local assets = ReplicatedStorage:WaitForChild("Assets", 15)
	local animations = assets and assets:WaitForChild("Animations", 15)
	local enemies = animations and animations:WaitForChild("Enemies", 15)
	if not enemies then
		return
	end
	local seen = setmetatable({}, { __mode = "k" })
	local requestedIds = {}
	local function preload(animation)
		if seen[animation] then
			return
		end
		seen[animation] = true
		task.spawn(function()
			local animationId = animationFrom(animation)
			if animationId and not requestedIds[animationId] then
				requestedIds[animationId] = true
				local ok, problem = pcall(ContentProvider.PreloadAsync, ContentProvider, { animationId })
				if not ok then
					warn("Enemy animation preload failed: " .. tostring(problem))
				end
			end
		end)
	end
	for _, name in ipairs({ "Air", "Normal", "Boss", "Mini Bosses" }) do
		task.spawn(function()
			local group = enemies:WaitForChild(name, 15)
			if not group then
				return
			end
			group.ChildAdded:Connect(preload)
			for _, animation in ipairs(group:GetChildren()) do
				preload(animation)
			end
		end)
	end
end

task.spawn(preloadEnemyAnimations)

local function playWalk(model)
	if not model:IsDescendantOf(activeEnemies) then
		return
	end
	local animationId, isCustomSave = getWalkAnimation(model)
	if not animationId then
		return
	end
	local humanoid = model:WaitForChild("Humanoid", 5)
	if not humanoid then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		humanoid:WaitForChild("Animator", 2)
		animator = humanoid:FindFirstChildOfClass("Animator")
	end
	if not animator then
		if model:IsDescendantOf(activeEnemies) then
			task.delay(1, playWalk, model)
		end
		return
	end
	if not model:IsDescendantOf(activeEnemies) then
		return
	end

	local animation = Instance.new("Animation")
	animation.AnimationId = animationId
	local ok, track = pcall(animator.LoadAnimation, animator, animation)
	animation:Destroy()
	if not ok then
		warn("Enemy animation could not be loaded: " .. tostring(track))
		return
	end
	for _, oldTrack in ipairs(animator:GetPlayingAnimationTracks()) do
		oldTrack:Stop(0)
	end
	track.Looped = true
	track:Play()

	local baseSpeed = 1
	if not isCustomSave and humanoid.WalkSpeed > 0 then
		local speed = model:GetAttribute("Speed") or humanoid.WalkSpeed
		baseSpeed = math.clamp(speed / humanoid.WalkSpeed, 0.5, 1)
	end
	track:AdjustSpeed(math.clamp(baseSpeed * MatchClock.Rate(), 0, 1000))
	walkTracks[model] = { Track = track, BaseSpeed = baseSpeed }
end

local function addEnemy(model)
	if moving[model] then
		return
	end

	local root = model:WaitForChild("HumanoidRootPart")

	if not model:IsDescendantOf(activeEnemies) then
		return
	end

	moving[model] = root

	playWalk(model)
end

local function removeEnemy(model)
	moving[model] = nil
	walkTracks[model] = nil
end

local function updateEnemies()
	local now = MatchClock.Now()

	for model, root in pairs(moving) do
		if not model.Parent or not root.Parent then
			moving[model] = nil
			continue
		end

		local speed = model:GetAttribute("Speed")
		local rootHeight = model:GetAttribute("RootHeight")
		local startTime = model:GetAttribute("StartTime")

		if not speed or not rootHeight or not startTime then
			continue
		end

		local distanceOffset = model:GetAttribute("DistanceOffset") or 0
		local lateralOffset = model:GetAttribute("LateralOffset") or 0

		local distance =
			(now - startTime) * speed + distanceOffset

		root.CFrame = EnemyRoute.GetOffsetCFrame(
			routes[model:GetAttribute("Path") or 1],
			distance,
			rootHeight,
			lateralOffset
		)
	end
end

--// Events \\--

ReplicatedStorage:GetAttributeChangedSignal("MatchClock"):Connect(function()
	for _, state in pairs(walkTracks) do
		state.Track:AdjustSpeed(math.clamp(state.BaseSpeed * MatchClock.Rate(), 0, 1000))
	end
end)
activeEnemies.ChildAdded:Connect(addEnemy)
activeEnemies.ChildRemoved:Connect(removeEnemy)

RunService.PreSimulation:Connect(updateEnemies)

--// Setup \\--

for _, model in ipairs(activeEnemies:GetChildren()) do
	task.spawn(addEnemy, model)
end
