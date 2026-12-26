--// Setup \\--

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SellVisual = {}
local animated = {}
local animationConnection

local function startAnimation()
	if animationConnection then
		return
	end

	animationConnection = RunService.RenderStepped:Connect(function(deltaTime)
		for gradient, overlay in pairs(animated) do
			if gradient.Parent and gradient.Enabled and overlay.Parent and overlay.Visible then
				gradient.Rotation = (gradient.Rotation + 35 * math.min(deltaTime, 0.1)) % 360
			end
		end
	end)
end

local function stopAnimationIfEmpty()
	if not next(animated) and animationConnection then
		animationConnection:Disconnect()
		animationConnection = nil
	end
end

--// Functions \\--

function SellVisual.Finish(state)
	if not state then
		return
	end

	if state.iconTween then
		state.iconTween:Cancel()
		state.iconTween = nil
	end

	if state.iconScale and state.iconScale.Parent then
		state.iconScale.Scale = 1
	end
end

function SellVisual.Pop(state)
	if not state or not state.iconScale or not state.iconScale.Parent then
		return
	end

	if state.iconTween then
		state.iconTween:Cancel()
	end

	state.iconScale.Scale = 0.3
	state.iconTween = TweenService:Create(
		state.iconScale,
		TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	)
	state.iconTween:Play()
end

function SellVisual.Clear(styled, card)
	local state = styled[card]
	if not state then
		return
	end

	SellVisual.Finish(state)
	if state.overlay then
		state.overlay.Visible = false
	end

	for _, item in ipairs(state.originals) do
		local gradient = item.gradient
		if item.animated then
			animated[gradient] = nil
		end
		if gradient.Parent then
			if item.animated then
				gradient:SetAttribute("LobbySellAnimated", item.originalAnimationAttribute)
			end
			gradient.Color = item.color
			gradient.Transparency = item.transparency
			gradient.Offset = item.offset
			gradient.Rotation = item.rotation
			gradient.Enabled = item.enabled
		end
	end
	styled[card] = nil
	stopAnimationIfEmpty()
end

function SellVisual.Apply(styled, card, pop)
	if styled[card] then
		return styled[card]
	end

	local overlay = card:FindFirstChild("SellOverlay")
	local icon = overlay and overlay:FindFirstChild("SelectedIcon")
	local scale = icon and icon:FindFirstChild("SellIconScale")
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild("UIGradient")
	local sell = library and library:FindFirstChild("Sell")
	if
		not (
			overlay
			and overlay:IsA("GuiObject")
			and scale
			and scale:IsA("UIScale")
			and sell
			and sell:IsA("UIGradient")
		)
	then
		warn(
			"Missing SellOverlay, SellIconScale or Assets.UIGradient.Sell on " .. card:GetFullName()
		)
		return nil
	end

	local state = { overlay = overlay, iconScale = scale, originals = {} }
	styled[card] = state
	local targets = {}
	local stroke, glow = card:FindFirstChildOfClass("UIStroke"), card:FindFirstChild("Glow")
	if stroke then
		table.insert(targets, stroke)
	end
	if glow then
		table.insert(targets, glow)
	end

	for _, target in ipairs(targets) do
		local applied = false
		for _, gradient in ipairs(target:GetChildren()) do
			if gradient:IsA("UIGradient") then
				local original = {
					gradient = gradient,
					color = gradient.Color,
					transparency = gradient.Transparency,
					offset = gradient.Offset,
					rotation = gradient.Rotation,
					enabled = gradient.Enabled,
				}
				table.insert(state.originals, original)
				if not applied and gradient.Enabled then
					gradient.Color = sell.Color
					gradient.Transparency = sell.Transparency
					gradient.Offset = sell.Offset
					gradient.Rotation = sell.Rotation
					original.animated = true
					original.originalAnimationAttribute = gradient:GetAttribute("LobbySellAnimated")
					gradient:SetAttribute("LobbySellAnimated", true)
					animated[gradient] = overlay
					applied = true
				else
					gradient.Enabled = false
				end
			end
		end
	end

	overlay.Visible = true
	if next(animated) then
		startAnimation()
	end
	if pop then
		SellVisual.Pop(state)
	end

	return state
end

return SellVisual
