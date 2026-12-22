--// Setup \\--

local LobbyWorld = require(script.Parent:WaitForChild("LobbyWorld"))
local LobbyService = require(script.Parent:WaitForChild("LobbyService"))

LobbyWorld.Build()
LobbyService.Start()
