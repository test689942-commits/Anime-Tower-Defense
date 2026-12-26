
--// Services \\--

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

--// Variables \\--

local EnemyRoute = require(ReplicatedStorage:WaitForChild("EnemyRoute"))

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

--// Functions \\--

local function getWalkAnimation(model)
	local animationId = model:GetAttribute("WalkAnimation")

	if typeof(animationId) == "string" and animationId ~= "" then
		return animationId, false
	end

	local saves = model:WaitForChild("AnimSaves")
	local walkAnimation = saves:WaitForChild("Walk")

	return KeyframeSequenceProvider:RegisterKeyframeSequence(walkAnimation), true
end

local function playWalk(model)
	local humanoid = model:WaitForChild("Humanoid")

	local animator = humanoid:WaitForChild("Animator", 5)

	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	for _, oldTrack in ipairs(animator:GetPlayingAnimationTracks()) do
		oldTrack:Stop(0)
	end

	local animationId, isCustomSave = getWalkAnimation(model)

	local animation = Instance.new("Animation")
	animation.AnimationId = animationId

	local track = animator:LoadAnimation(animation)

	track.Looped = true
	track:Play()

	if isCustomSave then
		track:AdjustSpeed(1)
	else
		local speed = model:GetAttribute("Speed") or humanoid.WalkSpeed

		if humanoid.WalkSpeed > 0 then
			track:AdjustSpeed(
				math.clamp(speed / humanoid.WalkSpeed, 0.5, 1)
			)
		end
	end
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
end

local function updateEnemies()
	local now = workspace:GetServerTimeNow()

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

activeEnemies.ChildAdded:Connect(addEnemy)
activeEnemies.ChildRemoved:Connect(removeEnemy)

RunService.PreSimulation:Connect(updateEnemies)

--// Setup \\--

for _, model in ipairs(activeEnemies:GetChildren()) do
	task.spawn(addEnemy, model)
end
