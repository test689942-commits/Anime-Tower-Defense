--// Services \\--

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local RangeVisuals = {}

--// Range Cylinder \\--

local ANIMATION_TIME = 0.25
local MIN_SIZE = 0.01

function RangeVisuals.new()
	local visual
	local growing
	local growthStarted = false
	local controller = {}

	function controller.Hide()
		if not visual then
			return
		end
		local closing = visual
		visual = nil
		if growing then
			growing:Cancel()
			growing = nil
		end
		if not closing.Parent then
			closing:Destroy()
			return
		end
		local tween = TweenService:Create(closing, TweenInfo.new(ANIMATION_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = Vector3.new(0.08, MIN_SIZE, MIN_SIZE),
		})
		tween.Completed:Connect(function()
			closing:Destroy()
		end)
		tween:Play()
	end

	function controller.Show(current)
		controller.Hide()
		if type(current) ~= "number" or current <= 0 then
			return
		end
		local part = Instance.new("Part")
		part.Name = "TemporaryRange"
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(0.08, MIN_SIZE, MIN_SIZE)
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromRGB(210, 225, 255)
		part.Transparency = 0.85
		visual = part
		growthStarted = false
		growing = TweenService:Create(part, TweenInfo.new(ANIMATION_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.08, current * 2, current * 2),
		})
	end

	function controller.Update(position)
		if not visual then
			return
		end
		if typeof(position) ~= "Vector3" or not Workspace.CurrentCamera then
			visual.Parent = nil
			return
		end
		visual.CFrame = CFrame.new(position + Vector3.yAxis * 0.05) * CFrame.Angles(0, 0, math.pi / 2)
		if visual.Parent ~= Workspace.CurrentCamera then
			visual.Parent = Workspace.CurrentCamera
		end
		if growing and not growthStarted then
			growthStarted = true
			growing:Play()
		end
	end

	return controller
end

return RangeVisuals
