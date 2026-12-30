--// Services \\--

local MatchAdmin = require(script.Parent.Parent:WaitForChild("MatchAdmin"))

--// Command \\--

return function(context, name, amount)
	return MatchAdmin.Execute(context.Executor, "SpawnEnemy", name, amount)
end
