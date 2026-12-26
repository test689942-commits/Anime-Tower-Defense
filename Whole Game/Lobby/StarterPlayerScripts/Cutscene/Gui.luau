--// Services \\--

local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local ContextActionService = game:GetService("ContextActionService")

--// Variables \\--

local CONTROL_LOCK_NAME = "Cutscene"

local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

--// Cutscene Screen \\--

local function createBars()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Bars"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100

	for _, side in { 0, 1 } do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0, side)
		bar.Position = UDim2.fromScale(0, side)
		bar.Size = UDim2.fromScale(1, 0)
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BorderSizePixel = 0
		bar.Parent = gui

		TweenService:Create(bar, TweenInfo.new(0.6), { Size = UDim2.fromScale(1, 0.11) }):Play()
	end

	gui.Parent = playerGui

	return gui
end

local function hideInterface()
	local hidden = {}

	for _, gui in playerGui:GetChildren() do
		if gui:IsA("ScreenGui") and gui.Enabled then
			gui.Enabled = false
			table.insert(hidden, gui)
		end
	end

	local coreStates = {}

	for _, coreType in Enum.CoreGuiType:GetEnumItems() do
		if coreType ~= Enum.CoreGuiType.All then
			local ok, enabled = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, coreType)

			if ok then
				coreStates[coreType] = enabled
			end
		end
	end

	hidden.coreStates = coreStates
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)

	return hidden
end

local function showInterface(hidden)
	for _, gui in ipairs(hidden) do
		gui.Enabled = true
	end

	for coreType, enabled in hidden.coreStates do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, coreType, enabled)
	end
end

local function setControlsLocked(locked)
	if locked then
		ContextActionService:BindActionAtPriority(CONTROL_LOCK_NAME, function()
			return Enum.ContextActionResult.Sink
		end, false, 3000, unpack(Enum.PlayerActions:GetEnumItems()))
	else
		ContextActionService:UnbindAction(CONTROL_LOCK_NAME)
	end
end

return {
	createBars = createBars,
	hide = hideInterface,
	show = showInterface,
	setControlsLocked = setControlsLocked,
}
