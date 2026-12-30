--// Services \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local OWNER_USER_ID = 346434781

--// Activation \\--

if Players.LocalPlayer.UserId ~= OWNER_USER_ID then
	return
end
local cmdrClient = ReplicatedStorage:WaitForChild("CmdrClient")
while cmdrClient:GetAttribute("ProjectCommandsReady") ~= true do
	cmdrClient:GetAttributeChangedSignal("ProjectCommandsReady"):Wait()
end
local commands = cmdrClient:WaitForChild("Commands")
commands:WaitForChild("gameSpeed")
commands:WaitForChild("gameSpawnEnemy")
commands:WaitForChild("gameSpawnUnit")
local cmdr = require(cmdrClient)
cmdr:SetActivationKeys({ Enum.KeyCode.Comma })
