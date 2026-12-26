--// Services \\--

local Debris = game:GetService("Debris")

--// Modules \\--

local animate = require(script.Parent:WaitForChild("Effects")).animate

--// Variables \\--

local sky = workspace:WaitForChild("Clouds"):WaitForChild("DragonDrop sky")
local skyFrame, skySize = sky:GetBoundingBox()
local cloudBase = skyFrame.Position - Vector3.yAxis * (skySize.Y / 2)
local cloudPart = Instance.new("Attachment")
cloudPart.Name = "CloudAnchor"
cloudPart.Position = cloudBase
cloudPart.Parent = workspace.Terrain

local CLOUD_START_SCALE = 0.05
local CLOUD_GROW_DURATION = 1.8

local SKY_FLASH_RISE_TIME = 0.15
local SKY_FLASH_FALL_TIME = 0.7
local SKY_FLASH_BRIGHTNESS = 6

local clouds = {}
local cloudGrowth = Instance.new("NumberValue")

for _, item in cloudPart:GetDescendants() do
	if item:IsA("ParticleEmitter") then
		table.insert(clouds, {
			emitter = item,
			size = item.Size,
			speed = item.Speed,
			color = item.Color,
		})
	end
end

--// Functions \\--

local function scaleSequence(sequence, factor)
	local keypoints = {}

	for _, keypoint in sequence.Keypoints do
		table.insert(
			keypoints,
			NumberSequenceKeypoint.new(keypoint.Time, keypoint.Value * factor, keypoint.Envelope * factor)
		)
	end

	return NumberSequence.new(keypoints)
end

local function scaleClouds(factor)
	for _, cloud in clouds do
		cloud.emitter.Size = scaleSequence(cloud.size, factor)
		cloud.emitter.Speed = NumberRange.new(cloud.speed.Min * factor, cloud.speed.Max * factor)
	end
end

local function clearClouds()
	for _, cloud in clouds do
		cloud.emitter.Enabled = false
		cloud.emitter:Clear()
		cloud.emitter.Color = cloud.color
	end

	scaleClouds(1)
end

local function formClouds()
	cloudGrowth.Value = CLOUD_START_SCALE
	scaleClouds(CLOUD_START_SCALE)

	for _, cloud in clouds do
		if cloud.emitter.Name == "initial clouds" then
			cloud.emitter.Enabled = true
		end
	end

	animate(cloudGrowth, CLOUD_GROW_DURATION, { Value = 1 }, Enum.EasingStyle.Back)
end

local function burstClouds()
	for _, cloud in clouds do
		if cloud.emitter.Name ~= "initial clouds" then
			cloud.emitter.Enabled = true
			cloud.emitter:Emit(cloud.emitter:GetAttribute("EmitCount") or 1)
		end
	end
end

-- Bright sky flash for the moment a star slams into the cloud layer.
local function skyImpactFlash()
	local flashLight = Instance.new("PointLight")
	flashLight.Color = Color3.new(1, 1, 1)
	flashLight.Range = 500
	flashLight.Brightness = 0
	flashLight.Shadows = false
	flashLight.Parent = cloudPart

	animate(flashLight, SKY_FLASH_RISE_TIME, { Brightness = SKY_FLASH_BRIGHTNESS }, Enum.EasingStyle.Quad)

	task.delay(SKY_FLASH_RISE_TIME, function()
		if flashLight.Parent then
			animate(flashLight, SKY_FLASH_FALL_TIME, { Brightness = 0 }, Enum.EasingStyle.Sine)
		end
	end)

	Debris:AddItem(flashLight, SKY_FLASH_RISE_TIME + SKY_FLASH_FALL_TIME + 0.2)
end

local cloudColor = Instance.new("Color3Value")

cloudColor.Changed:Connect(function(color)
	for _, cloud in clouds do
		cloud.emitter.Color = ColorSequence.new(color)
	end
end)

-- Steps the clouds through each color in turn, ending on the last one.
local function chargeClouds(colors, duration, onStep)
	cloudColor.Value = Color3.new(1, 1, 1)

	local light = Instance.new("PointLight")
	light.Range = 500
	light.Brightness = 0
	light.Shadows = false
	light.Parent = cloudPart

	local core = Instance.new("Part")
	core.Anchored = true
	core.CanCollide = false
	core.CanQuery = false
	core.CanTouch = false
	core.Transparency = 1
	core.Size = Vector3.one * 160
	core.Position = cloudPart.Position - Vector3.yAxis * 20
	core.Parent = workspace.CurrentCamera

	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Shape = Enum.ParticleEmitterShape.Sphere
	sparks.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	sparks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	sparks.Speed = NumberRange.new(80)
	sparks.Lifetime = NumberRange.new(0.9)
	sparks.Size = NumberSequence.new(5, 0)
	sparks.LightEmission = 1
	sparks.Parent = core

	local stepDuration = (duration - 0.6) / #colors

	for index, color in colors do
		local strength = index / #colors

		animate(cloudColor, stepDuration * 0.6, { Value = color })
		light.Color = color
		light.Brightness = 3 + 7 * strength
		animate(light, stepDuration, { Brightness = 1 })
		sparks.Color = ColorSequence.new(color)
		sparks.Rate = 40 + 200 * strength

		if onStep then
			onStep(index)
		end

		task.wait(stepDuration)
	end

	sparks.Enabled = false
	light.Brightness = 12
	animate(light, 2, { Brightness = 0 })
	Debris:AddItem(light, 2.2)
	Debris:AddItem(core, 1.2)
	task.wait(0.6)
end

cloudGrowth.Changed:Connect(scaleClouds)
clearClouds()

return {
	form = formClouds,
	burst = burstClouds,
	clear = clearClouds,
	skyImpact = skyImpactFlash,
	charge = chargeClouds,
}
