--// Setup \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local System = ReplicatedStorage:WaitForChild("PlayerListSystem")
local Config = require(System:WaitForChild("Config"))
local Controller = require(System:WaitForChild("Core"):WaitForChild("Controller"))
Controller.Start()
if Config.ToggleKey then
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not processed and input.KeyCode == Config.ToggleKey then
			Controller.Toggle()
		end
	end)
end
