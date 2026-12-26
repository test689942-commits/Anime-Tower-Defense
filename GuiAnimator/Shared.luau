--// Setup \\--

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = {}

local function visible(node, root)
	while node and node ~= root do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end

		if node:IsA("LayerCollector") and not node.Enabled then
			return false
		end
		node = node.Parent
	end

	if node ~= root then
		return false
	end

	if root:IsA("GuiObject") and not root.Visible then
		return false
	end

	local screen = root:IsA("ScreenGui") and root or root:FindFirstAncestorOfClass("ScreenGui")
	return screen and screen.Enabled
end

function Shared.Attach(root, config)
	local gradients, effects, connections = {}, {}, {}

	local function add(instance)
		if instance:IsA("UIGradient") then
			gradients[instance] = true
			return
		end

		local unitCard = root.Name == "Units"
			and instance:IsA("Frame")
			and (instance.Name == "Unit" or instance:GetAttribute("LobbyUnitSlot") ~= nil)
			and instance.Parent
			and instance.Parent:IsA("ScrollingFrame")
		if not instance:IsA("GuiButton") and not unitCard then
			return
		end

		if effects[instance] then
			return
		end

		if unitCard then
			instance.Active = true
		end

		local scale = instance:FindFirstChild("GuiAnimatorEffectScale")
		if not scale or not scale:IsA("UIScale") then
			return
		end

		local baseRotation = instance.Rotation
		local noTilt = config.NoTiltButtons and config.NoTiltButtons[instance.Name]
		local pressScale = (config.ButtonPressScales and config.ButtonPressScales[instance.Name])
			or config.PressScale
		local scaleTween, rotationTween
		local hovering = false

		local function animate(amount, tilt)
			if scaleTween then
				scaleTween:Cancel()
			end

			if rotationTween then
				rotationTween:Cancel()
			end

			local info = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			scaleTween = TweenService:Create(scale, info, { Scale = amount })
			if not noTilt then
				rotationTween =
					TweenService:Create(instance, info, { Rotation = baseRotation + tilt })
				rotationTween:Play()
			end
			scaleTween:Play()
		end

		local enter = instance.MouseEnter:Connect(function()
			hovering = true
			animate(config.HoverScale, config.Tilt)
		end)
		local leave = instance.MouseLeave:Connect(function()
			hovering = false
			animate(1, 0)
		end)
		local down = instance.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				animate(pressScale, -config.Tilt)
			end
		end)
		local up = instance.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				animate(hovering and config.HoverScale or 1, hovering and config.Tilt or 0)
			end
		end)
		effects[instance] = { enter, leave, down, up }
	end

	local function remove(instance)
		gradients[instance] = nil
		if effects[instance] then
			for _, connection in ipairs(effects[instance]) do
				connection:Disconnect()
			end
			effects[instance] = nil
		end
	end

	table.insert(connections, root.DescendantAdded:Connect(add))
	table.insert(connections, root.DescendantRemoving:Connect(remove))
	for _, instance in ipairs(root:GetDescendants()) do
		add(instance)
	end

	local header = root:FindFirstChild("Header")
	local headerScale
	if header and header:IsA("GuiObject") then
		headerScale = header:FindFirstChild("GuiAnimatorHeaderScale")
	end

	if root:IsA("GuiObject") then
		table.insert(
			connections,
			root:GetPropertyChangedSignal("Visible"):Connect(function()
				if root.Visible and headerScale then
					headerScale.Scale = config.HeaderStartScale
					TweenService:Create(
						headerScale,
						TweenInfo.new(
							config.HeaderDuration,
							Enum.EasingStyle.Back,
							Enum.EasingDirection.Out
						),
						{ Scale = 1 }
					):Play()
				end
			end)
		)
	end

	table.insert(
		connections,
		RunService.RenderStepped:Connect(function(dt)
			if not visible(root, root) then
				return
			end

			for gradient in pairs(gradients) do
				if not gradient:GetAttribute("LobbySellAnimated") and visible(gradient, root) then
					local parent, eligible = gradient.Parent, false
					while parent and parent ~= root do
						if parent:IsA("UIStroke") or parent.Name == "Glow" then
							eligible = true
							break
						end
						parent = parent.Parent
					end

					if eligible then
						gradient.Rotation = (
							gradient.Rotation + config.GradientSpeed * math.min(dt, 0.1)
						) % 360
					end
				end
			end
		end)
	)
	table.insert(
		connections,
		root.Destroying:Connect(function()
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end

			for instance in pairs(effects) do
				remove(instance)
			end
		end)
	)
end

return Shared
