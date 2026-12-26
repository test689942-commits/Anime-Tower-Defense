--// Services \\--

local ServerScriptService = game:GetService("ServerScriptService")

--// Command \\--

return function(context, target, unitId, copy, amount)
	local server = ServerScriptService:FindFirstChild("LobbyUnitServer")
	local module = server and server:FindFirstChild("LobbyAdmin")
	if not module or not module:IsA("ModuleScript") then
		return "Lobby admin service is unavailable."
	end
	return require(module).Execute(context.Executor, target, "CopyUnit", {
		UnitId = unitId,
		Copy = copy,
		Amount = amount,
	})
end
