--// Services \\--

local RunService = game:GetService("RunService")
local isServer = RunService:IsServer()
local MatchAdmin
if isServer then
	local ServerScriptService = game:GetService("ServerScriptService")
	MatchAdmin = require(ServerScriptService:WaitForChild("Cmdr"):WaitForChild("MatchAdmin"))
end

--// Authorization \\--

local OWNER_USER_ID = 346434781
local matchCommands = {
	clearEnemies = "ClearEnemies",
	clearTowers = "ClearTowers",
	clearUnits = "ClearTowers",
	setBase = "SetBase",
	tower_limit_off = "TowerLimitOff",
}

return function(registry)
	registry:RegisterHook("BeforeRun", function(context)
		if not context.Executor or context.Executor.UserId ~= OWNER_USER_ID then
			return "You do not have permission to use Cmdr."
		end
		local action = matchCommands[context.Name]
		if action and isServer then
			local values, count = context:GatherArgumentValues()
			return MatchAdmin.Execute(context.Executor, action, unpack(values, 1, count))
		end
	end)
end
