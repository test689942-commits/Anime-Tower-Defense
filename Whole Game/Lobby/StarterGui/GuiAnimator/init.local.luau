--// Setup \\--

local Players = game:GetService("Players")
local frames = script.Parent
local buttons = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Buttons")
local shared = require(script:WaitForChild("Shared"))
task.spawn(function()
	require(script:WaitForChild("UISounds")).Start()
end)
task.spawn(function()
	require(script:WaitForChild("PlayerListCurrency")).Start()
end)
task.spawn(function()
	require(script:WaitForChild("HudCurrency")).Start()
end)
task.spawn(function()
	require(script:WaitForChild("XPBars")).Start(frames)
end)
task.spawn(function()
	require(script:WaitForChild("UnitsSystem"):WaitForChild("Followers")).Start()
end)
task.spawn(function()
	require(script:WaitForChild("UnitsSystem"):WaitForChild("RarityMotion")).Start(frames)
end)
local navigation = require(script:WaitForChild("MenuNavigation")).Start(frames, buttons)
task.spawn(function()
	require(script:WaitForChild("CodesController")).Start(frames)
end)
local padProximity = require(script:WaitForChild("Teleport"):WaitForChild("SummonProximity"))
padProximity.Start(frames, navigation, "Summon")
padProximity.Start(frames, navigation, "Traits")
padProximity.Start(frames, navigation, "Play", "Party")
task.spawn(function()
	require(script:WaitForChild("PartyController")).Start(frames, navigation)
end)
require(script:WaitForChild("Teleport"):WaitForChild("TeleportController")).Start(
	frames,
	navigation
)
task.spawn(function()
	require(script:WaitForChild("UnitsSystem"):WaitForChild("InventoryController")).Start(
		frames,
		navigation
	)
end)
shared.Attach(buttons, {
	GradientSpeed = 25,
	HoverScale = 1.10,
	PressScale = 0.91,
	Tilt = 6,
	HeaderStartScale = 1,
	HeaderDuration = 0.3,
})
for _, module in ipairs(script:WaitForChild("Frames"):GetChildren()) do
	if module:IsA("ModuleScript") then
		local frame = frames:FindFirstChild(module.Name)
		if frame and frame:IsA("GuiObject") then
			shared.Attach(frame, require(module))
		end
	end
end
