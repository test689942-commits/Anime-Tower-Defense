--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

--// Configuration \\--

local TraitsRarityPreview = {}
local fallbackColors = {
	Common = { Color3.fromRGB(166, 166, 166), Color3.fromRGB(224, 224, 224) },
	Uncommon = { Color3.fromRGB(22, 139, 54), Color3.fromRGB(124, 252, 0) },
	Rare = { Color3.fromRGB(0, 91, 219), Color3.fromRGB(0, 191, 255) },
	Epic = { Color3.fromRGB(112, 32, 181), Color3.fromRGB(213, 128, 255) },
	Legendary = { Color3.fromRGB(214, 138, 0), Color3.fromRGB(255, 224, 102) },
	Mythic = { Color3.fromRGB(196, 0, 32), Color3.fromRGB(255, 69, 69) },
	Omega = { Color3.fromRGB(0, 166, 166), Color3.fromRGB(0, 255, 255) },
}

--// Functions \\--

local function findGradient(target)
	for _, child in ipairs(target:GetChildren()) do
		if
			child:IsA("UIGradient")
			and child.Name ~= "SellSelectionGradient"
			and child.Name ~= "Sell"
		then
			return child
		end
	end
end

local function captureGradient(gradient)
	return {
		Color = gradient.Color,
		Transparency = gradient.Transparency,
		Offset = gradient.Offset,
		Rotation = gradient.Rotation,
		Enabled = gradient.Enabled,
	}
end

local function restoreGradient(gradient, original)
	gradient.Color = original.Color
	gradient.Transparency = original.Transparency
	gradient.Offset = original.Offset
	gradient.Rotation = original.Rotation
	gradient.Enabled = original.Enabled
end

local function sourceGradient(rarity, category)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("UIGradient")
	local source = folder and folder:FindFirstChild(rarity)
	if source and source:IsA("UIGradient") then
		return source
	end
end

local function applyGradient(gradient, rarity, category)
	local source = sourceGradient(rarity, category)
	if source then
		gradient.Color = source.Color
		gradient.Transparency = source.Transparency
		gradient.Offset = source.Offset
		gradient.Rotation = source.Rotation
	else
		local colors = fallbackColors[rarity] or fallbackColors.Common
		gradient.Color = ColorSequence.new(colors[1], colors[2])
		gradient.Transparency = NumberSequence.new(0)
		gradient.Offset = Vector2.new(0, 0)
		gradient.Rotation = 35
	end

	gradient.Enabled = true
end

function TraitsRarityPreview.new(frame, card)
	local stroke = card:FindFirstChildOfClass("UIStroke")
	local glow = card:WaitForChild("Glow")
	local name = card:WaitForChild("Name")
	local scale = card:WaitForChild("TraitsPreviewScale")
	local strokeGradient = stroke and findGradient(stroke)
	local glowGradient = findGradient(glow)
	local nameGradient = findGradient(name)
	if not strokeGradient or not glowGradient or not nameGradient then
		warn("Missing prepared Traits rarity gradients; apply the Traits visual update")
		return { Apply = function() end, Clear = function() end }
	end

	local otherGradients = {}
	for _, target in ipairs({ stroke, glow, name }) do
		for _, child in ipairs(target:GetChildren()) do
			if
				child:IsA("UIGradient")
				and child ~= strokeGradient
				and child ~= glowGradient
				and child ~= nameGradient
			then
				otherGradients[child] = child.Enabled
			end
		end
	end

	local originalStroke = captureGradient(strokeGradient)
	local originalGlow = captureGradient(glowGradient)
	local originalName = captureGradient(nameGradient)
	local originalStrokeColor = stroke.Color
	local originalGlowColor = glow.ImageColor3
	local originalTextColor = name.TextColor3
	local selected = false
	local animation

	local configs = script.Parent.Parent:FindFirstChild("Frames")
	local config = configs and configs:FindFirstChild("Traits")
	local sharedAnimation = config and config:IsA("ModuleScript")
	if not sharedAnimation then
		local connection = RunService.RenderStepped:Connect(function(deltaTime)
			if not selected or not frame.Visible or not frame.Parent then
				return
			end

			for _, gradient in ipairs({ strokeGradient, glowGradient }) do
				if gradient.Parent and gradient.Enabled then
					gradient.Rotation = (gradient.Rotation + 55 * math.min(deltaTime, 0.1)) % 360
				end
			end
		end)
		frame.Destroying:Once(function()
			connection:Disconnect()
		end)
	end

	return {
		Apply = function(rarity)
			selected = true
			for gradient in pairs(otherGradients) do
				gradient.Enabled = false
			end
			stroke.Color = Color3.new(1, 1, 1)
			glow.ImageColor3 = Color3.new(1, 1, 1)
			name.TextColor3 = Color3.new(1, 1, 1)
			applyGradient(strokeGradient, rarity, "Stroke")
			applyGradient(glowGradient, rarity, "Glow")
			applyGradient(nameGradient, rarity, "Stroke")

			if animation then
				animation:Cancel()
			end
			scale.Scale = 0.86
			animation = TweenService:Create(
				scale,
				TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			)
			animation:Play()
		end,
		Clear = function()
			if not selected then
				return
			end
			selected = false
			if animation then
				animation:Cancel()
			end
			scale.Scale = 1
			stroke.Color = originalStrokeColor
			glow.ImageColor3 = originalGlowColor
			name.TextColor3 = originalTextColor
			restoreGradient(strokeGradient, originalStroke)
			restoreGradient(glowGradient, originalGlow)
			restoreGradient(nameGradient, originalName)
			for gradient, enabled in pairs(otherGradients) do
				gradient.Enabled = enabled
			end
		end,
	}
end

return TraitsRarityPreview
