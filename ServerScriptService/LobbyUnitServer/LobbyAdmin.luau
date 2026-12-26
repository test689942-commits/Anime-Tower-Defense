--// Services \\--

local Players = game:GetService("Players")

--// Configuration \\--

local authorizedUserId = 346434781
local handler
local LobbyAdmin = {}

--// Functions \\--

function LobbyAdmin.Configure(callback)
	assert(handler == nil and type(callback) == "function", "LobbyAdmin is already configured")
	handler = callback
end

function LobbyAdmin.Execute(executor, target, action, argument, amount)
	if not executor or executor.Parent ~= Players or executor.UserId ~= authorizedUserId then
		return "You do not have permission to run this command."
	end
	if not target or not target:IsA("Player") or target.Parent ~= Players then
		return "Target player is not online."
	end
	if not handler then
		return "Lobby data service is not ready."
	end
	return handler(target, action, argument, amount)
end

return LobbyAdmin
