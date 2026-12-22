--// Setup \\--

local RunService = game:GetService("RunService")
local frames = script.Parent
local DEGREES_PER_SECOND = 35
local gradients = {}

local function isEligible(gradient)
	local ancestor = gradient.Parent
	while ancestor and ancestor ~= frames do
		if ancestor:IsA("UIStroke") or ancestor.Name == "Glow" then
			return true
		end
		ancestor = ancestor.Parent
	end

	return false
end

local function isDisplayed(gradient)
	local ancestor = gradient.Parent
	while ancestor and ancestor ~= frames do
		if ancestor:IsA("GuiObject") and not ancestor.Visible then
			return false
		end

		if ancestor:IsA("LayerCollector") and not ancestor.Enabled then
			return false
		end
		ancestor = ancestor.Parent
	end

	return ancestor == frames and frames.Enabled
end

local function register(instance)
	if instance:IsA("UIGradient") then
		gradients[instance] = true
	end
end

frames.DescendantAdded:Connect(register)
frames.DescendantRemoving:Connect(function(instance)
	gradients[instance] = nil
end)
for _, descendant in ipairs(frames:GetDescendants()) do
	register(descendant)
end

RunService.RenderStepped:Connect(function(dt)
	for gradient in pairs(gradients) do
		if gradient.Parent and isEligible(gradient) and isDisplayed(gradient) then
			gradient.Rotation = (gradient.Rotation + DEGREES_PER_SECOND * math.min(dt, 0.1)) % 360
		end
	end
end)
