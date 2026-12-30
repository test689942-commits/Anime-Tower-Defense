--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cmdr = require(ReplicatedStorage:WaitForChild("Utils"):WaitForChild("Cmdr"))

--// Registration \\--

Cmdr:RegisterHooksIn(script.Parent:WaitForChild("Hooks"))
local commands = script.Parent:FindFirstChild("Commands")
local admin = ReplicatedStorage:WaitForChild("Utils"):WaitForChild("Cmdr"):WaitForChild("Server commands"):WaitForChild("Admin")
local handlers = script.Parent:WaitForChild("MatchHandlers")
Cmdr:RegisterCommand(admin:WaitForChild("gameSpawnEnemy"), handlers:WaitForChild("gameSpawnEnemyServer"))
Cmdr:RegisterCommand(admin:WaitForChild("gameSpawnUnit"), handlers:WaitForChild("gameSpawnUnitServer"))
Cmdr:RegisterDefaultCommands(function(command)
	return command.Name ~= "spawnEnemy" and command.Name ~= "spawnUnit"
end)
if commands then
	Cmdr:RegisterCommandsIn(commands)
end
Cmdr.ReplicatedRoot:SetAttribute("ProjectCommandsReady", true)
