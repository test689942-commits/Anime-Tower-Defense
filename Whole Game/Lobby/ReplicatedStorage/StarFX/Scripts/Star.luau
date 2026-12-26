--// Services \\--

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

--// Variables \\--

local HEAD_COLOR = Color3.fromRGB(150, 130, 215)
local STAR_COLOR = Color3.fromRGB(150, 135, 205)
local TAIL_COLOR = Color3.fromRGB(70, 100, 190)

local starTrail = require(script.Parent:WaitForChild("Trail"))
local fxFolder = script.Parent.Parent
local assets = fxFolder:WaitForChild("Assets")
local random = Random.new()

local DEFAULT_COLORS = { head = HEAD_COLOR, start = STAR_COLOR, tail = TAIL_COLOR }

local RARITY_COLORS = {
	White = {
		head = Color3.new(1, 1, 1),
		start = Color3.new(1, 1, 1),
		tail = Color3.new(1, 1, 1),
	},
	Common = {
		head = Color3.fromRGB(240, 242, 248),
		start = Color3.fromRGB(245, 247, 255),
		tail = Color3.fromRGB(150, 155, 170),
	},
	Uncommon = {
		head = Color3.fromRGB(70, 180, 80),
		start = Color3.fromRGB(100, 200, 100),
		tail = Color3.fromRGB(20, 90, 45),
	},
	Rare = {
		head = Color3.fromRGB(0, 0, 255),
		start = Color3.fromRGB(0, 0, 255),
		tail = Color3.fromRGB(0, 255, 255),
	},
	Epic = {
		head = Color3.fromRGB(150, 70, 215),
		start = Color3.fromRGB(175, 100, 230),
		tail = Color3.fromRGB(75, 20, 130),
	},
	Omega = {
		head = Color3.fromRGB(230, 70, 160),
		start = Color3.fromRGB(245, 130, 200),
		tail = Color3.fromRGB(45, 15, 130),
	},
	Legendary = {
		head = Color3.fromRGB(215, 135, 40),
		start = Color3.fromRGB(230, 180, 80),
		tail = Color3.fromRGB(165, 70, 0),
	},
	Mythic = {
		head = Color3.fromRGB(215, 30, 35),
		start = Color3.fromRGB(240, 45, 45),
		tail = Color3.fromRGB(100, 0, 10),
	},
	Secret = {
		head = Color3.fromRGB(70, 200, 195),
		start = Color3.fromRGB(90, 220, 205),
		tail = Color3.fromRGB(170, 40, 140),
	},
}

local Star = {}
local activeStars = {}

--// Flare \\--

-- Names of particle emitters on the star asset that act as a camera-facing flare/glare.
-- They start hidden and fade in as the star approaches the camera, instead of being
-- visible at every distance.
local FLARE_NAMES = {
	["Aurora Light Lens"] = true,
}

local FLARE_MAX_DISTANCE = 500
local FLARE_MIN_DISTANCE = 15

local function collectFlares(star)
	local flares = {}

	for _, item in star:GetDescendants() do
		if item:IsA("ParticleEmitter") and FLARE_NAMES[item.Name] then
			item.Enabled = false
			table.insert(flares, item)
		end
	end

	return flares
end

local function updateFlares(flares, star, camera)
	if #flares == 0 then
		return
	end

	local distance = (star.CFrame.Position - camera.CFrame.Position).Magnitude
	local proximity = 1
		- math.clamp(
			(distance - FLARE_MIN_DISTANCE) / (FLARE_MAX_DISTANCE - FLARE_MIN_DISTANCE),
			0,
			1
		)

	for _, flare in flares do
		flare.Enabled = proximity > 0.02
		flare.Transparency = NumberSequence.new(1 - proximity)
	end
end

local function disableFlares(flares)
	for _, flare in flares do
		flare.Enabled = false
	end
end

local function createFarFlare(star, color)
	local flare = Instance.new("BillboardGui")
	flare.Size = UDim2.fromOffset(240, 240)
	flare.LightInfluence = 0
	flare.Parent = star

	for _, size in { UDim2.new(1, 0, 0, 4), UDim2.new(0, 3, 0.55, 0) } do
		local streak = Instance.new("Frame")
		streak.AnchorPoint = Vector2.new(0.5, 0.5)
		streak.Position = UDim2.fromScale(0.5, 0.5)
		streak.Size = size
		streak.BackgroundColor3 = color
		streak.BorderSizePixel = 0
		streak.Parent = flare

		local fade = Instance.new("UIGradient")
		fade.Rotation = if size.X.Scale > 0 then 0 else 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = streak
	end

	return flare
end

--// Functions \\--

local KEEPS_OWN_COLOR = {
	None = true,
	Epic = true,
}

local function recolor(sequence, colors)
	local keypoints = {}

	for _, keypoint in sequence.Keypoints do
		local _, saturation, value = keypoint.Value:ToHSV()
		local hue, targetSaturation, targetValue = colors.start:Lerp(colors.tail, keypoint.Time):ToHSV()
		local color = Color3.fromHSV(
			hue,
			saturation * math.clamp(targetSaturation * 1.4, 0, 1),
			value * (0.5 + targetValue * 0.5)
		)

		table.insert(keypoints, ColorSequenceKeypoint.new(keypoint.Time, color))
	end

	return ColorSequence.new(keypoints)
end

local function createStar(position, size, rarity)
	local star = assets:WaitForChild("Star"):Clone()
	star.Anchored = true
	star.CanCollide = false
	star.CanQuery = false
	star.CanTouch = false

	local wrapper = Instance.new("Model")
	star.Parent = wrapper
	wrapper.PrimaryPart = star
	wrapper:ScaleTo(size / 12)
	star.Parent = nil
	wrapper:Destroy()

	local colors = RARITY_COLORS[rarity]

	for _, item in star:GetDescendants() do
		if item:IsA("ParticleEmitter") then
			item.LockedToPart = true
		end

		if
			colors
			and not KEEPS_OWN_COLOR[rarity]
			and (item:IsA("ParticleEmitter") or item:IsA("Beam"))
		then
			item.Color = recolor(item.Color, colors)
		end
	end

	if rarity == "White" then
		for _, item in star:GetDescendants() do
			if item:IsA("ParticleEmitter") or item:IsA("Beam") then
				item.Color = ColorSequence.new(Color3.new(1, 1, 1))
			end

			if item.Name == "Rainbow4" then
				item.Enabled = false
			end
		end
	end

	star.CFrame = CFrame.new(position)

	return star
end

function Star.GetColor(rarity)
	return (RARITY_COLORS[rarity] or DEFAULT_COLORS).start
end

local function launch(path, duration, size, rarity)
	rarity = rarity or "None"

	local colors = RARITY_COLORS[rarity] or DEFAULT_COLORS
	local start = path(0)
	local facing = (path(0.01) - start).Unit
	local star = createStar(start, size, rarity)

	star.CFrame = CFrame.lookAlong(start, facing)
	star.Parent = workspace.CurrentCamera

	local flares = collectFlares(star)
	local farFlare = if size >= 7 then createFarFlare(star, colors.start) else nil
	local stopTrail

	if fxFolder:GetAttribute("UseStarTrail") ~= false then
		stopTrail = starTrail(
			star,
			size * 0.12,
			size * 0.1,
			ColorSequence.new(colors.start, colors.tail),
			{ Minimum = size * 0.15, Maximum = math.max(3, size * 0.6) },
			0.8,
			0.025
		)
	end

	local elapsed = 0
	local previous = start
	local connection

	connection = RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime

		local alpha = math.min(elapsed / duration, 1)
		local position = path(alpha)

		if (position - previous).Magnitude > 0.01 then
			facing = (position - previous).Unit
		end

		previous = position
		star.CFrame = CFrame.lookAlong(position, facing)
		updateFlares(flares, star, workspace.CurrentCamera)

		if farFlare then
			local distance = (position - workspace.CurrentCamera.CFrame.Position).Magnitude
			farFlare.Enabled = distance > 40
		end

		if alpha >= 1 then
			connection:Disconnect()
			if stopTrail then
				stopTrail()
			end

			disableFlares(flares)

			if farFlare then
				farFlare.Enabled = false
			end

			for _, item in star:GetDescendants() do
				if item:IsA("ParticleEmitter") or item:IsA("Beam") then
					item.Enabled = false
				end
			end

			Debris:AddItem(star, 1)
		end
	end)

	activeStars[star] = true

	star.Destroying:Connect(function()
		connection:Disconnect()

		if stopTrail then
			stopTrail()
		end

		activeStars[star] = nil
	end)

	return star
end

function Star.Clear()
	for activeStar in activeStars do
		activeStar:Destroy()
	end

	table.clear(activeStars)

	local trailParent = workspace:FindFirstChild("VFX") or workspace

	for _, item in trailParent:GetChildren() do
		if item.Name == "Constellation_Container" then
			item:Destroy()
		end
	end
end

--// Curves \\--

local function arcEnvelope(alpha)
	return math.sin(alpha * math.pi)
end

function Star.Curve(path, radius, envelope)
	local phase = random:NextNumber(0, math.pi * 2)
	local turns = random:NextNumber(1.2, 2.4)
	local direction = if random:NextNumber() < 0.5 then -1 else 1
	local overall = (path(1) - path(0)).Unit
	local reference = if math.abs(overall.X) < 0.5 then Vector3.xAxis else Vector3.zAxis

	return function(alpha)
		local position = path(alpha)
		local travel = path(math.min(alpha + 0.01, 1)) - path(math.max(alpha - 0.01, 0))

		if travel.Magnitude < 0.001 then
			return position
		end

		local forward = travel.Unit
		local side = forward:Cross(reference).Unit
		local lift = forward:Cross(side)
		local angle = phase + direction * alpha * turns * math.pi * 2
		local strength = radius * envelope(alpha)
		local weave = math.sin(alpha * math.pi * 3 + phase) * 0.5

		return position + side * (math.cos(angle) + weave) * strength + lift * math.sin(angle) * strength
	end
end

function Star.PlayPath(path, duration, size, rarity)
	return launch(path, duration, size, rarity)
end

function Star.Play(startPosition, endPosition, duration, size, easingStyle, easingDirection)
	local function path(alpha)
		local eased = TweenService:GetValue(
			alpha,
			easingStyle or Enum.EasingStyle.Linear,
			easingDirection or Enum.EasingDirection.In
		)

		return startPosition:Lerp(endPosition, eased)
	end

	local curved = Star.Curve(path, random:NextNumber(8, 20), arcEnvelope)

	return launch(curved, duration or 1.2, size or 3)
end

return Star
