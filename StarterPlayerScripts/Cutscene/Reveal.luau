--// Services \\--

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")

--// Modules \\--

local fxFolder = game:GetService("ReplicatedStorage"):WaitForChild("StarFX")
local assets = fxFolder:WaitForChild("Assets")
local Star = require(fxFolder:WaitForChild("Scripts"):WaitForChild("Star"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local animate = Effects.animate
local playSound = require(script.Parent:WaitForChild("Audio")).play

--// Variables \\--

local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

local unitTemplate = game:GetService("ReplicatedStorage")
	:WaitForChild("Assets")
	:WaitForChild("UITemp")
	:WaitForChild("UnitTemp")

--// Backdrop Clouds \\--

local function createImage(parent, image, size, order)
	local label = Instance.new("ImageLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.45)
	label.Size = UDim2.fromScale(size, size)
	label.SizeConstraint = Enum.SizeConstraint.RelativeYY
	label.BackgroundTransparency = 1
	label.Image = image
	label.ZIndex = order
	label.Parent = parent

	return label
end

local CLOUD_FRAME_COUNT = 15
local REVEAL_CLOUD_FRAME_TIME = 0.04

-- Resolve the numbered frames explicitly so playback always follows image order.
local function getCloudFrames(container)
	local cloudFrame = container:FindFirstChild("CloudFrame", true)

	if not cloudFrame then
		return nil
	end

	local frames = table.create(CLOUD_FRAME_COUNT)

	for index = 1, CLOUD_FRAME_COUNT do
		local frame = cloudFrame:FindFirstChild("ImageLabel" .. index, true)
			or cloudFrame:FindFirstChild("Image" .. index, true)
			or cloudFrame:FindFirstChild("Image " .. index, true)

		if frame and (frame:IsA("ImageLabel") or frame:IsA("ImageButton")) then
			frames[index] = frame
		end
	end

	return frames
end

local function hideCloudFrames(frames)
	if not frames then
		return
	end

	for index = 1, CLOUD_FRAME_COUNT do
		local frame = frames[index]

		if frame then
			frame.Visible = false
		end
	end
end

local function playClouds(gui, color)
	local frames = getCloudFrames(unitTemplate)

	if not frames then
		return
	end

	local label = createImage(gui, "", 1.2, 0)
	label.ImageColor3 = color
	label.ImageTransparency = 0.6

	for index = 1, CLOUD_FRAME_COUNT do
		local frame = frames[index]

		if frame then
			label.Image = frame.Image
			task.wait(REVEAL_CLOUD_FRAME_TIME)
		end
	end

	label:Destroy()
end

local function waitForClick()
	while true do
		local input = UserInputService.InputBegan:Wait()

		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			return
		end
	end
end

--// Results Screen \\--

local CARD_CLOUD_FRAME_TIME = 0.03

local function playCardClouds(card)
	local frames = getCloudFrames(card)

	if not frames then
		return
	end

	hideCloudFrames(frames)

	for index = 1, CLOUD_FRAME_COUNT do
		local frame = frames[index]

		if frame then
			frame.Visible = true
			task.wait(CARD_CLOUD_FRAME_TIME)
			frame.Visible = false
		end
	end
end

local function applyRarity(card, rarity)
	local system = playerGui:FindFirstChild("UnitsSystem", true)
	local styles = system and system:FindFirstChild("RarityStyles")

	if not styles then
		return
	end

	local apply = require(styles).Apply
	apply(card:FindFirstChildOfClass("UIStroke"), rarity, "Stroke")
	apply(card:FindFirstChild("Glow"), rarity, "Glow")
end

local function createUnitCard(unitFrame, unit)
	local card = unitTemplate:Clone()
	card.Name = "Unit"

	for _, name in { "Equipped", "SellOverlay", "TraitIcon" } do
		local item = card:FindFirstChild(name)

		if item then
			item.Visible = false
		end
	end

	card:FindFirstChild("Name").Text = unit.Name
	card.Lvl.Text = if unit.AutoSold then "Sold" else "Lv. " .. (unit.Level or 1)
	applyRarity(card, unit.Rarity)

	local viewport = card.ViewportFrame
	local world = viewport:FindFirstChildOfClass("WorldModel")

	if not world then
		world = Instance.new("WorldModel")
		world.Parent = viewport
	end

	world:ClearAllChildren()

	local rig = game:GetService("ReplicatedStorage")
		:WaitForChild("Assets")
		:WaitForChild("Models")
		:WaitForChild("Temp Unit")
		:Clone()
	rig.Parent = world

	if rig then
		local bounds, size = rig:GetBoundingBox()
		local focus = bounds.Position + Vector3.yAxis * size.Y * 0.15

		local viewCamera = Instance.new("Camera")
		viewCamera.FieldOfView = 35
		viewCamera.CFrame = CFrame.lookAt(focus + rig:GetPivot().LookVector * size.Y * 1.5, focus)
		viewCamera.Parent = viewport
		viewport.CurrentCamera = viewCamera
	end

	hideCloudFrames(getCloudFrames(card))
	card.Visible = true
	card.Parent = unitFrame

	return card
end

local function showResults(resultsScreen, results)
	resultsScreen.Visible = true

	for index, unit in results do
		local card = createUnitCard(resultsScreen.Inner.UnitFrame, unit)
		card.LayoutOrder = index
		playSound("ResultPop")
		local finalSize = card.Size

		card.Size = UDim2.fromScale(0, 0)
		animate(card, 0.4, { Size = finalSize }, Enum.EasingStyle.Back)
		task.spawn(playCardClouds, card)
		task.wait(0.07)
	end
end

--// Unit Reveal \\--

local function revealExplosion(position, color, unitSize)
	local explosion = assets:WaitForChild("Explosion"):Clone()
	explosion.CFrame = CFrame.new(position)
	explosion.Anchored = true
	explosion.CanCollide = false
	explosion.CanQuery = false
	explosion.CanTouch = false

	local factor = unitSize.Y / 3
	local emitters = {}

	for _, item in explosion:GetDescendants() do
		if item:IsA("ParticleEmitter") then
			local keypoints = {}

			for _, keypoint in item.Size.Keypoints do
				table.insert(
					keypoints,
					NumberSequenceKeypoint.new(keypoint.Time, keypoint.Value * factor, keypoint.Envelope * factor)
				)
			end

			item.Size = NumberSequence.new(keypoints)
			item.Speed = NumberRange.new(item.Speed.Min * factor, item.Speed.Max * factor)
			item.Color = ColorSequence.new(color)
			item.ZOffset += unitSize.Z
			item.Enabled = false
			table.insert(emitters, item)
		end
	end

	explosion.Parent = workspace.CurrentCamera

	for _, emitter in emitters do
		task.delay((emitter:GetAttribute("EmitDelay") or 0) + 0.03, function()
			emitter:Emit(emitter:GetAttribute("EmitCount") or 1)
		end)
	end

	Debris:AddItem(explosion, 2)
end

local POP_DURATION = 0.6
local WINDUP_DURATION = 0.55

-- Three stars spiral into the spot where the unit is about to appear.
local function spiralIn(center, unitSize, rarity)
	for arm = 0, 2 do
		Star.PlayPath(function(alpha)
			local angle = arm * math.pi * 2 / 3 + alpha * math.pi * 3
			local radius = unitSize.Y * 0.9 * (1 - alpha)

			return (center * CFrame.new(math.cos(angle) * radius, math.sin(angle) * radius, 0)).Position
		end, WINDUP_DURATION, unitSize.Y * 0.25, rarity)
	end
end

local function revealUnit(results, getRarityForPull)
	local pullCount = #results
	local rewards = playerGui:WaitForChild("Rewards")
	local gui = Instance.new("ScreenGui")
	gui.Name = "Reveal"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50

	for _, name in { "ResultsScreen", "RevealInfo" } do
		rewards:WaitForChild(name):Clone().Parent = gui
	end

	gui.ResultsScreen.Visible = false

	local system = playerGui:FindFirstChild("UnitsSystem", true)
	local motion = system and system:FindFirstChild("RarityMotion")

	if motion then
		require(motion).StartHotbar(gui)
	end

	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 1
	shade.ZIndex = -2
	shade.Parent = gui

	local unit = game:GetService("ReplicatedStorage")
		:WaitForChild("Assets")
		:WaitForChild("Models")
		:WaitForChild("Temp Unit")
		:Clone()

	for _, item in unit:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
		end
	end

	local unitBounds, unitSize = unit:GetBoundingBox()
	local pivot = unit:GetPivot()
	local pivotOffset = (CFrame.new(unitBounds.Position) * pivot.Rotation):ToObjectSpace(pivot)
	local baseScale = unit:GetScale()

	local function unitCenter()
		local camera = workspace.CurrentCamera
		local viewHeight = math.tan(math.rad(camera.FieldOfView / 2)) * 2
		local distance = unitSize.Y / (viewHeight * 0.42)

		return camera.CFrame * CFrame.new(0, unitSize.Y * 0.1, -distance) * CFrame.Angles(0, math.pi, 0)
	end

	local function placeUnit(angle, popScale)
		unit:ScaleTo(baseScale * popScale)

		local offset = CFrame.new(pivotOffset.Position * popScale) * pivotOffset.Rotation
		unit:PivotTo(unitCenter() * CFrame.Angles(0, angle, 0) * offset)
	end

	local light = Instance.new("Part")
	light.Transparency = 1
	light.Anchored = true
	light.CanCollide = false
	light.CanQuery = false
	light.CanTouch = false

	local glowLight = Instance.new("PointLight")
	glowLight.Range = unitSize.Y * 4
	glowLight.Brightness = 2
	glowLight.Parent = light

	local spot = Instance.new("Part")
	spot.Transparency = 1
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanQuery = false
	spot.CanTouch = false

	local spotLight = Instance.new("SpotLight")
	spotLight.Face = Enum.NormalId.Bottom
	spotLight.Angle = 50
	spotLight.Range = unitSize.Y * 4
	spotLight.Brightness = 8
	spotLight.Parent = spot
	spot.Parent = workspace.CurrentCamera

	placeUnit(0, 0.05)
	unit.Parent = workspace.CurrentCamera
	light.Parent = workspace.CurrentCamera

	local depthOfField = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	local hadDepthOfField = depthOfField and depthOfField.Enabled

	if depthOfField then
		depthOfField.Enabled = false
	end

	local info = gui.RevealInfo
	info.ZIndex = 10
	info.Visible = false

	gui.Enabled = true
	gui.Parent = playerGui

	animate(shade, 0.3, { BackgroundTransparency = 0.75 })

	local infoLabels = {
		info.itemName,
		info.ItemRarity,
		info.StatsFrame.Damage,
		info.StatsFrame.Range,
		info.StatsFrame.AttackSpeed,
	}
	local textScales = {}

	for _, label in infoLabels do
		local textScale = Instance.new("UIScale")
		textScale.Parent = label
		table.insert(textScales, textScale)
	end

	for _, child in info.ItemRarity:GetChildren() do
		if child:IsA("UIGradient") then
			child.Enabled = false
		end
	end

	for index = 1, pullCount do
		local rarity = getRarityForPull(index)
		local color = Star.GetColor(rarity)

		local data = results[index]

		info.itemName.Text = data.Name
		info.StatsFrame.Damage.Text = "Damage: " .. data.Stats.Damage
		info.StatsFrame.Range.Text = "Range: " .. data.Stats.Range
		info.StatsFrame.AttackSpeed.Text = "SPA: " .. data.Stats.SPA
		info.ItemRarity.Text = rarity
		info.ItemRarity.TextColor3 = color
		info.Visible = false
		unit.Parent = nil
		spotLight.Color = Color3.new(1, 1, 1):Lerp(color, 0.6)

		local skipped = false
		local skipConnection = UserInputService.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				skipped = true
			end
		end)

		local function pause(duration)
			local started = os.clock()

			while not skipped and os.clock() - started < duration do
				task.wait()
			end
		end

		spiralIn(unitCenter(), unitSize, rarity)
		pause(WINDUP_DURATION)

		placeUnit(0, 0.05)
		unit.Parent = workspace.CurrentCamera
		revealExplosion(unitCenter().Position, color, unitSize)
		playSound("UnitSpin")

		for _, textScale in textScales do
			textScale.Scale = 0
		end

		info.Visible = true

		for i = 1, 2 do
			animate(textScales[i], POP_DURATION, { Scale = 1 }, Enum.EasingStyle.Back)
		end

		local elapsed = 0
		local spin = RunService.RenderStepped:Connect(function(deltaTime)
			elapsed += deltaTime

			if skipped then
				elapsed = math.max(elapsed, POP_DURATION)
			end

			local alpha = math.min(elapsed / POP_DURATION, 1)
			local angle = TweenService:GetValue(alpha, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
					* math.pi
					* 2
				+ math.max(elapsed - POP_DURATION, 0) * 0.6
			local popScale = TweenService:GetValue(alpha, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

			placeUnit(angle, math.max(popScale, 0.05))
			light.CFrame = unitCenter() * CFrame.new(0, 0, -unitSize.Y)
			spot.CFrame = CFrame.new(unitCenter().Position + Vector3.yAxis * unitSize.Y * 1.5)
		end)

		task.spawn(playClouds, gui, color)
		pause(POP_DURATION)

		for i = 3, #textScales do
			animate(textScales[i], if skipped then 0.1 else 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			pause(0.08)
		end

		skipConnection:Disconnect()

		waitForClick()
		spin:Disconnect()
	end

	Effects.transition(gui, 0.6, nil, function()
		info.Visible = false
		unit:Destroy()
		light:Destroy()
		spot:Destroy()

		if depthOfField then
			depthOfField.Enabled = hadDepthOfField
		end

		task.spawn(showResults, gui.ResultsScreen, results)
	end)
	task.wait(0.4)
	waitForClick()

	gui:Destroy()
end

--// Setup \\--

task.spawn(function()
	ContentProvider:PreloadAsync({ unitTemplate })
end)

return {
	play = revealUnit,
}
