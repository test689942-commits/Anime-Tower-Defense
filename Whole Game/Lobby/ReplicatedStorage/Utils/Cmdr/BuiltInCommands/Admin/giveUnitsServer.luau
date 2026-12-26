--// Services \\--

local ServerScriptService = game:GetService("ServerScriptService")

--// Command \\--

return function(context, target, value, amount, rarity)
	local server = ServerScriptService:FindFirstChild("LobbyUnitServer")
	local module = server and server:FindFirstChild("LobbyAdmin")
	if not module or not module:IsA("ModuleScript") then
		return "Lobby admin service is unavailable."
	end
	if rarity then
		value = value .. "_" .. rarity
	end
	return require(module).Execute(context.Executor, target, "Units", value, amount)
end
