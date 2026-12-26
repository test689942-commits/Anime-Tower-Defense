--// Services \\--

local ServerScriptService = game:GetService("ServerScriptService")

--// Command \\--

return function(context, target, unitId, stat, tier, copy)
	local server = ServerScriptService:FindFirstChild("LobbyUnitServer")
	local module = server and server:FindFirstChild("LobbyAdmin")
	if not module or not module:IsA("ModuleScript") then
		return "Lobby admin service is unavailable."
	end
	return require(module).Execute(context.Executor, target, "UnitStatTier", {
		UnitId = unitId,
		Stat = stat,
		Tier = tier,
		Copy = copy,
	})
end
