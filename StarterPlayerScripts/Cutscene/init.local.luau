--// Services \\--

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

--// Modules \\--

local fxFolder = game:GetService("ReplicatedStorage"):WaitForChild("StarFX")
local Star = require(fxFolder:WaitForChild("Scripts"):WaitForChild("Star"))
local Effects = require(script:WaitForChild("Effects"))
local Audio = require(script:WaitForChild("Audio"))
local Clouds = require(script:WaitForChild("Clouds"))
local Camera = require(script:WaitForChild("Camera"))
local Paths = require(script:WaitForChild("Paths"))
local Rarity = require(script:WaitForChild("Rarity"))
local Reveal = require(script:WaitForChild("Reveal"))
local Gui = require(script:WaitForChild("Gui"))
local Rays = require(script:WaitForChild("Rays"))

local animate = Effects.animate
local screenFlash = Effects.screenFlash
local playSound = Audio.play

local formClouds = Clouds.form
local burstClouds = Clouds.burst
local clearClouds = Clouds.clear
local skyImpact = Clouds.skyImpact

local smooth = Camera.smooth
local updateCamera = Camera.update
local setShot = Camera.setShot

local MERGE_AT = Paths.MERGE_AT
local PASS_AT = Paths.PASS_AT
local OPENING_DURATION = Paths.OPENING_DURATION
local DIVE_DURATION = 6
local CLOUD_HOLD_DURATION = 1.5
local IMPACT_FLASH_LEAD_TIME = 0.25

local openingPath = Paths.opening
local weave = Paths.weave
local divePath = Paths.dive
local formation = Paths.formation
local diveSpread = Paths.diveSpread
local diveCurve = Paths.diveCurve

local rankStars = Rarity.rankStars
local revealUnit = Reveal.play

local createBars = Gui.createBars
local hideInterface = Gui.hide
local showInterface = Gui.show
local setControlsLocked = Gui.setControlsLocked

--// Variables \\--

local RENDER_NAME = "Cutscene"

local sky = workspace:WaitForChild("Clouds"):WaitForChild("DragonDrop sky")
local skyFrame, skySize = sky:GetBoundingBox()
local cloudBase = skyFrame.Position - Vector3.yAxis * (skySize.Y / 2)
local random = Random.new()
local isPlaying = false

--// Timeline \\--

-- Times are seconds from the start of the cutscene. Sound keys match children of StarFX.Sounds.
local TIMELINE = {
	CloudsForm = 0,
	SummonStart = 0,
	Clouds = 0,
	StarLaunch = 1.2,
	StarWhoosh = 4.1,
	StarDescend = 6.7 + CLOUD_HOLD_DURATION,
	StarImpact = 12.45 + CLOUD_HOLD_DURATION,
	CloudsBurst = 12.45 + CLOUD_HOLD_DURATION,
}

local timelineActions = {
	CloudsForm = formClouds,
	CloudsBurst = burstClouds,
	StarImpact = function(name)
		playSound(name)
		skyImpact()
	end,
}

local function playTimeline()
	local scheduledTasks = {}

	for name, startTime in TIMELINE do
		scheduledTasks[name] = task.delay(startTime, timelineActions[name] or playSound, name)
	end

	return scheduledTasks
end

--// Cutscene \\--

local function playCutscene(results)
	if isPlaying then
		return false
	end

	local pullCount = #results

	isPlaying = true
	fxFolder:SetAttribute("CutscenePlaying", true)
	local hiddenInterfaces = hideInterface()
	local hiddenBlurs = {}

	for _, item in Lighting:GetChildren() do
		if item:IsA("BlurEffect") and item.Enabled then
			item.Enabled = false
			table.insert(hiddenBlurs, item)
		end
	end

	local wipeGui = Instance.new("ScreenGui")
	wipeGui.Name = "Wipe"
	wipeGui.IgnoreGuiInset = true
	wipeGui.ResetOnSpawn = false
	wipeGui.DisplayOrder = 200
	wipeGui.Parent = game:GetService("Players").LocalPlayer.PlayerGui

	task.spawn(function()
		Effects.transition(wipeGui, 0.6)
		wipeGui:Destroy()
	end)
	task.wait(0.3)

	local scheduledTasks = playTimeline()
	local pullRarities = {}

	for i, unit in results do
		pullRarities[i] = unit.Rarity
	end

	local function getRarityForPull(index)
		return pullRarities[index]
	end

	local camera = workspace.CurrentCamera
	local impactCenter = cloudBase - Vector3.yAxis * 20
	local character = game:GetService("Players").LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local groundHeight = if root then root.Position.Y - 3 else 3
	local groundPosition = Vector3.new(impactCenter.X, groundHeight, impactCenter.Z)
	local originalFieldOfView = camera.FieldOfView

	local bloomEffect = Instance.new("BloomEffect")
	bloomEffect.Intensity = 0.5
	bloomEffect.Size = 32
	bloomEffect.Threshold = 1.2
	bloomEffect.Parent = Lighting

	local colorGrade = Instance.new("ColorCorrectionEffect")
	colorGrade.Contrast = 0.15
	colorGrade.Saturation = 0.2
	colorGrade.Parent = Lighting

	local flashEffect = Instance.new("ColorCorrectionEffect")
	flashEffect.Parent = Lighting

	local cinematicBars = createBars()
	setControlsLocked(true)

	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 70

	local cameraOrigin = groundPosition + Vector3.new(0, 6, 0)
	local startFacing = CFrame.Angles(math.rad(4), 0, 0)

	setShot(function()
		return CFrame.new(cameraOrigin) * startFacing
	end)
	RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, updateCamera)

	task.wait(1.2)

	local openingTrajectory = openingPath(cameraOrigin, impactCenter)
	local rankedRarities = rankStars(pullCount, getRarityForPull)
	local leadStar
	local cameraHoldPosition = cameraOrigin
	local lookTarget = openingTrajectory(0)
	local cameraRotation = startFacing

	setShot(function(time, deltaTime)
		local alpha = math.min(time / OPENING_DURATION, 1)

		if leadStar and leadStar.Parent then
			lookTarget = leadStar.Position
		end

		local followPosition = openingTrajectory(alpha) + Vector3.new(22, -34, 8)
		followPosition = Vector3.new(
			followPosition.X,
			math.clamp(followPosition.Y, cameraOrigin.Y, math.max(cameraOrigin.Y, impactCenter.Y - 230)),
			followPosition.Z
		)

		local followBlend = smooth((time - OPENING_DURATION * PASS_AT - 0.2) / 1.5)
		cameraHoldPosition = cameraOrigin:Lerp(followPosition, followBlend)

		if alpha < MERGE_AT then
			local yaw = -math.rad(90) * smooth(time / 1.1)
			cameraRotation = CFrame.Angles(0, yaw, 0) * startFacing
		else
			local targetRotation = CFrame.lookAt(cameraHoldPosition, lookTarget).Rotation
			cameraRotation =
				cameraRotation:Lerp(targetRotation, 1 - math.exp(-(4 + 6 * followBlend) * deltaTime))
		end

		camera.FieldOfView = 70
			+ 18 * math.sin(math.clamp((alpha - MERGE_AT) / (1 - MERGE_AT), 0, 1) * math.pi)

		return CFrame.new(cameraHoldPosition) * cameraRotation
	end)

	task.delay(
		OPENING_DURATION,
		Effects.skyRipple,
		impactCenter - Vector3.yAxis * 8,
		Color3.new(1, 1, 1)
	)

	local removeRays

	task.delay(OPENING_DURATION, function()
		removeRays = Rays.show(impactCenter)
	end)

	for i = 1, pullCount do
		local star = Star.PlayPath(
			weave(openingTrajectory, i == 1),
			OPENING_DURATION,
			if i == 1 then 7 else 4,
			"White"
		)
		leadStar = leadStar or star
	end

	task.wait(OPENING_DURATION + CLOUD_HOLD_DURATION)

	local diveTrajectory = divePath(impactCenter)
	local leadDiver

	for i = 1, pullCount do
		local star = Star.PlayPath(
			Star.Curve(
				formation(diveTrajectory, i, pullCount, diveSpread),
				random:NextNumber(10, 22),
				diveCurve
			),
			DIVE_DURATION,
			if i == 1 then 7 else 4,
			rankedRarities[i]
		)
		leadDiver = leadDiver or star
	end

	local currentTarget = impactCenter

	setShot(function(time)
		if leadDiver.Parent then
			currentTarget = diveTrajectory(math.min(time / DIVE_DURATION, 1)):Lerp(leadDiver.Position, 0.3)
		end

		local alpha = time / DIVE_DURATION
		local tilt = smooth((alpha - 0.55) / 0.4)
		local distance = 46 - 42 * smooth((alpha - 0.74) / 0.22)
		local angle = tilt * math.pi / 2
		local offset =
			Vector3.new(math.cos(angle) * distance, 5 * (1 - tilt), -math.sin(angle) * distance)
		local position = cameraHoldPosition:Lerp(currentTarget + offset, smooth(time / 0.7))

		camera.FieldOfView = 70

		return CFrame.lookAt(position, currentTarget)
	end)
	task.wait(DIVE_DURATION - IMPACT_FLASH_LEAD_TIME)

	screenFlash(flashEffect, 1, 0.8, IMPACT_FLASH_LEAD_TIME)
	for name in timelineActions do
		if scheduledTasks[name] then
			task.cancel(scheduledTasks[name])
		end
	end

	Star.Clear()

	if removeRays then
		removeRays()
	end

	clearClouds()
	cinematicBars:Destroy()
	revealUnit(results, getRarityForPull)

	RunService:UnbindFromRenderStep(RENDER_NAME)
	camera.FieldOfView = originalFieldOfView
	camera.CameraType = Enum.CameraType.Custom

	bloomEffect:Destroy()
	colorGrade:Destroy()
	flashEffect:Destroy()
	showInterface(hiddenInterfaces)

	for _, item in hiddenBlurs do
		item.Enabled = true
	end

	setControlsLocked(false)

	for _, thread in scheduledTasks do
		task.cancel(thread)
	end

	fxFolder:SetAttribute("CutscenePlaying", false)
	isPlaying = false

	return true
end

--// Setup \\--

local playRequest = Instance.new("BindableFunction")
playRequest.Name = "PlaySummon"
playRequest.OnInvoke = playCutscene
playRequest.Parent = fxFolder
